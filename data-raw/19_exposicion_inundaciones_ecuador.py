"""Cruza MSP y MIT 2026 con MAG 2024, CONALI y las cuencas MAE.

Ejecutar desde geoecu. Requiere los bindings de Python de GDAL con GEOS
y los archivos locales descritos en el artículo de datos de geoecu.
"""

import argparse
import csv
from collections import Counter, defaultdict
from pathlib import Path
import sqlite3
from tempfile import TemporaryDirectory

from osgeo import ogr, osr


INSUMOS = Path("data-raw/insumos")
BUILD = Path("data-raw/build")
DPA = {
    "provincia": ("provincias", "dpa_provin", "provincia"),
    "canton": ("cantones", "dpa_canton", "canton"),
    "parroquia": ("parroquias", "dpa_parroq", "parroquia"),
}
CLASES = {"ALTA", "MEDIA", "BAJA", "SIN SUSCEPTIBILIDAD", "NO APLICABLE"}
TOLERANCIA_KM = 1e-6
PORTAL_IEDG = "https://www.iedg.gob.ec/servicios/descargas/"
PORTAL_MAG = "https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000"


def referencia(epsg):
    crs = osr.SpatialReference()
    crs.ImportFromEPSG(epsg)
    crs.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    return crs


def transformador(capa, destino):
    origen = capa.GetSpatialRef()
    origen.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    return None if origen.IsSame(destino) else osr.CoordinateTransformation(origen, destino)


def geometria(registro, transformacion=None):
    original = registro.GetGeometryRef()
    if original is None or original.IsEmpty():
        raise ValueError(f"Geometría ausente en el registro {registro.GetFID()}.")
    geo = original.Clone()
    geo.FlattenTo2D()
    if transformacion is not None:
        geo.Transform(transformacion)
    return geo


def extraer(geo, tipo):
    if geo.IsEmpty():
        return
    if geo.GetGeometryType() == tipo:
        yield geo
    elif geo.GetGeometryType() in (ogr.wkbGeometryCollection, ogr.wkbMultiLineString,
                                  ogr.wkbMultiPolygon):
        for i in range(geo.GetGeometryCount()):
            yield from extraer(geo.GetGeometryRef(i), tipo)


def poligonos_validos(geo):
    multi = ogr.Geometry(ogr.wkbMultiPolygon)
    for parte in extraer(geo.MakeValid(), ogr.wkbPolygon):
        multi.AddGeometry(parte)
    return multi


def solo_lineas(geo):
    multi = ogr.Geometry(ogr.wkbMultiLineString)
    for parte in extraer(geo, ogr.wkbLineString):
        if parte.Length() > 0:
            multi.AddGeometry(parte)
    return multi


class Indice:
    def __init__(self, registros):
        self.registros = list(registros)
        self.db = sqlite3.connect(":memory:")
        self.db.execute("CREATE VIRTUAL TABLE cajas USING rtree(id, xmin, xmax, ymin, ymax)")
        self.db.executemany("INSERT INTO cajas VALUES (?, ?, ?, ?, ?)", (
            (i, *g.GetEnvelope()) for i, (g, _) in enumerate(self.registros)
        ))

    def candidatos(self, geo):
        xmin, xmax, ymin, ymax = geo.GetEnvelope()
        ids = self.db.execute(
            "SELECT id FROM cajas WHERE xmax >= ? AND xmin <= ? AND ymax >= ? AND ymin <= ? ORDER BY id",
            (xmin, xmax, ymin, ymax),
        )
        return (self.registros[i] for (i,) in ids)

    def puntos(self, geo):
        return [a for g, a in self.candidatos(geo) if g.Intersects(geo)]


def leer_territorios(capa, crs, campos, clave):
    transformar = transformador(capa, crs)
    registros = sorted([
        (poligonos_validos(geometria(f, transformar)), {k: f[k] for k in campos})
        for f in capa
    ], key=lambda par: par[1][clave])
    if len({a[clave] for _, a in registros}) != len(registros):
        raise ValueError(f"Claves repetidas en {capa.GetName()}.")
    return Indice(registros)


def leer_csv(ruta, encoding="utf-8-sig", delimitador=","):
    with ruta.open(newline="", encoding=encoding) as archivo:
        return list(csv.DictReader(archivo, delimiter=delimitador))


def superficies_dpa(ruta):
    zonas = defaultdict(dict)
    for fila in leer_csv(ruta):
        niveles = zonas[(fila["nivel"], fila["codigo_dpa"])]
        if fila["clase"] in niveles:
            raise ValueError("Hay clases duplicadas en el resumen de superficies MAG.")
        niveles[fila["clase"]] = float(fila["superficie_km2"])
        niveles["total"] = float(fila["superficie_territorio_km2"])

    salida = {}
    for clave, clases in zonas.items():
        if set(clases) != CLASES | {"SIN COBERTURA", "total"}:
            raise ValueError(f"Resumen de superficies incompleto para {clave}.")
        total, sin_cobertura = clases["total"], clases["SIN COBERTURA"]
        salida[clave] = {
            "superficie_km2": total,
            "mag_km2_sin_cobertura": sin_cobertura,
            "mag_pct_cobertura": 100 * max(0, total - sin_cobertura) / total,
            "mag_km2_alta": clases["ALTA"] if total - sin_cobertura > 1e-6 else None,
        }
    return salida


def clasificar(punto, mapa):
    x, y = punto.GetX(), punto.GetY()
    margen = 1e-6
    mapa.SetSpatialFilterRect(x - margen, y - margen, x + margen, y + margen)
    clases = {f["sui"].strip().upper() for f in mapa
              if poligonos_validos(geometria(f)).Intersects(punto)}
    if not clases <= CLASES:
        raise ValueError(f"Clases de susceptibilidad inesperadas: {clases - CLASES}.")
    return clases


def establecimientos(capa, mapa, tabla, parroquias, cuencas, crs):
    transformar = transformador(capa, crs)
    campos_dpa = [columna for _, columna, _ in DPA.values()]
    filas = {f["UNI_CODIGO"].strip().zfill(6): f for f in tabla}
    if len(filas) != len(tabla):
        raise ValueError("Hay unicódigos MSP duplicados en el CSV.")
    codigos = set()
    salida = []
    for f in capa:
        codigo = f["UNI_CODIGO"].strip().zfill(6)
        if codigo in codigos:
            raise ValueError(f"Unicódigo repetido en el shapefile MSP: {codigo}.")
        codigos.add(codigo)
        punto = geometria(f, transformar)
        oficial = filas[codigo]
        publicado = oficial["DPA_PARROQ"].strip()
        publicado = publicado.zfill(6) if publicado.isdigit() else None
        lugares = parroquias.puntos(punto)
        conali = lugares[0] if len(lugares) == 1 else next(
            (a for a in lugares if a["dpa_parroq"] == publicado), {}
        )
        if not lugares:
            asignacion = "FUERA_DE_CONALI"
        elif not conali:
            asignacion = "MULTIPLE_SIN_ASIGNACION"
        elif len(lugares) > 1:
            asignacion = "LIMITE_RESUELTO_CON_MSP"
        elif publicado is None:
            asignacion = "SIN_CODIGO_MSP"
        else:
            asignacion = "COINCIDE" if publicado == conali["dpa_parroq"] else "DISCREPA"
        hidrografia = cuencas.puntos(punto)
        unidad = hidrografia[0] if len(hidrografia) == 1 else {}
        clases = clasificar(punto, mapa)
        tiene_clase = bool(clases - {"NO APLICABLE"})
        salida.append((punto, {
            "unicodigo": codigo,
            "establecimiento": f["NOMBRE_OFI"],
            "tipologia_msp": oficial["MFY"],
            "nivel_msp": oficial["NIV"],
            "distrito_msp": oficial["CODDISTRITO_UA"],
            "movil_msp": int(oficial["NIV"] == "ESTABLECIMIENTOS MOVILES DE ATENCION DE SALUD"),
            "dpa_parroquia_msp": publicado,
            **{k: conali.get(k) for k in campos_dpa},
            "asignacion_dpa": asignacion,
            "dpa_candidatos": "|".join(a["dpa_parroq"] for a in lugares) or None,
            "id_cuenca": unidad.get("id_cuenca"),
            "codigo_pfafstetter": unidad.get("codigo_pfafstetter"),
            "cuencas_candidatas": "|".join(str(a["id_cuenca"]) for a in hidrografia) or None,
            "clases_mag": "|".join(sorted(clases)) or "SIN COBERTURA",
            "en_clase_alta": int("ALTA" in clases) if tiene_clase else None,
        }))
    if codigos != filas.keys():
        raise ValueError("Los unicódigos del CSV y del shapefile MSP no son los mismos.")
    return sorted(salida, key=lambda r: r[1]["unicodigo"])


def poblados_alta(capa, alta, parroquias, cuencas, crs):
    transformar = transformador(capa, crs)
    salida = []
    for f in capa:
        punto = geometria(f, transformar)
        if not alta.puntos(punto):
            continue
        dpa = parroquias.puntos(punto)
        unidades = cuencas.puntos(punto)
        lugar = dpa[0] if len(dpa) == 1 else {}
        unidad = unidades[0] if len(unidades) == 1 else {}
        salida.append((punto, {
            "fid_igm": f.GetFID(),
            "nombre": f["nam"],
            "tipo_igm": f["ppt_desc"],
            **{columna: lugar.get(columna) for _, columna, _ in DPA.values()},
            "dpa_candidatos": "|".join(a["dpa_parroq"] for a in dpa) or None,
            "id_cuenca": unidad.get("id_cuenca"),
            "codigo_pfafstetter": unidad.get("codigo_pfafstetter"),
        }))
    return salida


def vias_alta(capa, alta, crs, clave, campos, campo_km):
    transformar = transformador(capa, crs)
    salida = []
    codigos = set()
    for f in capa:
        tramo_id = f[clave]
        if tramo_id is None or tramo_id == "" or tramo_id in codigos:
            raise ValueError(f"ID de tramo ausente o duplicado en {capa.GetName()}: {tramo_id}.")
        codigos.add(tramo_id)
        via = geometria(f, transformar)
        cortes = ogr.Geometry(ogr.wkbMultiLineString)
        for poligono, _ in alta.candidatos(via):
            if via.Intersects(poligono):
                for parte in extraer(via.Intersection(poligono), ogr.wkbLineString):
                    cortes.AddGeometry(parte)
        if not cortes.IsEmpty():
            # La unión por ID quita el doble cómputo si se superponen los polígonos.
            corte = solo_lineas(cortes.Union(ogr.Geometry(ogr.wkbMultiLineString)))
            if not corte.IsEmpty():
                attrs = {nombre: f[original] for nombre, original in campos.items()}
                salida.append((corte, {**attrs, campo_km: corte.Length() / 1000}))
    return salida


def repartir_vias(vias, zonas, campos, campo_km):
    salida = []
    for via, attrs in vias:
        pendiente = via
        largo = 0
        for zona, info in zonas.candidatos(via):
            if not pendiente.Intersects(zona):
                continue
            corte = solo_lineas(pendiente.Intersection(zona))
            if corte.IsEmpty():
                continue
            km = corte.Length() / 1000
            salida.append((corte, {**attrs, **{k: info[k] for k in campos}, campo_km: km}))
            largo += km
            # Cada porción se atribuye una vez, incluso si coincide con dos polígonos.
            pendiente = solo_lineas(pendiente.Difference(zona))
            if pendiente.IsEmpty():
                break
        resto = pendiente.Length() / 1000
        if resto > TOLERANCIA_KM:
            salida.append((pendiente, {**attrs, **dict.fromkeys(campos), campo_km: resto}))
        if abs(largo + resto - attrs[campo_km]) > TOLERANCIA_KM:
            raise ValueError(f"La longitud no se conserva para el tramo {attrs}.")
    return salida


def contar(salud, red, poblados_igm, vias_igm, clave=None):
    datos = defaultdict(Counter)
    for _, attrs in salud:
        res = datos[attrs.get(clave)]
        res["msp_total"] += 1
        tipo = "moviles" if attrs["movil_msp"] else "fijos"
        res[f"msp_{tipo}_total"] += 1
        if attrs["en_clase_alta"] is not None:
            res["msp_con_clase"] += 1
            res["msp_en_alta"] += attrs["en_clase_alta"]
            res[f"msp_{tipo}_en_alta"] += attrs["en_clase_alta"]
        elif attrs["clases_mag"] == "SIN COBERTURA":
            res["msp_sin_cobertura"] += 1
        else:
            res["msp_no_aplicable"] += 1
        if attrs["asignacion_dpa"] == "DISCREPA":
            res["msp_dpa_discrepa"] += 1
    for _, attrs in red:
        datos[attrs.get(clave)]["km_mit_alta"] += attrs["km_mit_alta"]
    for _, attrs in poblados_igm:
        datos[attrs.get(clave)]["poblados_igm_alta"] += 1
    for _, attrs in vias_igm:
        datos[attrs.get(clave)]["km_igm_alta"] += attrs["km_igm_alta"]
    return datos


def indicadores(datos, extras, area=None):
    campos = ("msp_total", "msp_fijos_total", "msp_moviles_total", "msp_con_clase",
              "msp_en_alta", "msp_fijos_en_alta", "msp_moviles_en_alta",
              "msp_sin_cobertura", "msp_no_aplicable", "msp_dpa_discrepa")
    cruce = ("km_mit_alta", *extras)
    sin_cobertura = area is not None and area["mag_km2_alta"] is None
    if sin_cobertura and (datos["msp_con_clase"] or any(datos[k] > TOLERANCIA_KM for k in cruce)):
        raise ValueError("Se detectaron cruces dentro de una unidad sin cobertura MAG.")
    return {
        **(area or {}), **{k: datos[k] for k in campos},
        **{k: None if sin_cobertura else datos[k] for k in cruce},
    }


def guardar_csv(ruta, registros):
    with ruta.open("w", encoding="utf-8-sig", newline="") as archivo:
        escritor = csv.DictWriter(archivo, fieldnames=list(registros[0]))
        escritor.writeheader()
        escritor.writerows(registros)


def guardar_capa(gpkg, nombre, filas, tipo, crs=None):
    if not filas:
        return
    capa = gpkg.CreateLayer(nombre, crs, tipo)
    for campo in filas[0][1]:
        muestra = next((a[campo] for _, a in filas if a[campo] is not None), None)
        tipo_campo = {int: ogr.OFTInteger64, float: ogr.OFTReal}.get(type(muestra), ogr.OFTString)
        capa.CreateField(ogr.FieldDefn(campo, tipo_campo))
    capa.StartTransaction()
    for geom, attrs in filas:
        f = ogr.Feature(capa.GetLayerDefn())
        for campo, valor in attrs.items():
            if valor is not None:
                f.SetField(campo, valor)
        if geom is not None:
            f.SetGeometry(geom)
        capa.CreateFeature(f)
    capa.CommitTransaction()


def preparar(args, salida):
    ogr.UseExceptions()
    crs = referencia(32717)
    wgs = referencia(4326)
    dpa_ds, mag_ds, mae_ds = [ogr.Open(str(ruta)) for ruta in (args.dpa, args.mag, args.mae)]
    msp_ds, mit_ds = [ogr.Open(str(ruta)) for ruta in (args.msp, args.mit)]
    mapa = mag_ds.GetLayer()
    if not mapa.GetSpatialRef().IsSame(crs):
        raise ValueError("Se espera el mapa original MAG en EPSG:32717.")
    territorios = dpa_ds.GetLayerByName("parroquias")
    campos = [col for _, col, _ in DPA.values()]
    parroquias = leer_territorios(territorios, crs, campos, "dpa_parroq")
    unidades = mae_ds.GetLayer()
    cuencas = leer_territorios(unidades, crs, ("FID", "cod_pfs", "nam", "dhnom"), "FID")
    for _, a in cuencas.registros:
        a["id_cuenca"] = a.pop("FID")
        a["codigo_pfafstetter"] = str(a.pop("cod_pfs"))
        a["cuenca"] = a.pop("nam")
        a["demarcacion"] = a.pop("dhnom")

    print("Clasificando establecimientos MSP.", flush=True)
    salud = establecimientos(msp_ds.GetLayer(), mapa, leer_csv(args.msp_csv, "cp1252", ";"),
                             parroquias, cuencas, crs)
    mapa.SetSpatialFilter(None)
    mapa.SetAttributeFilter("sui = 'ALTA'")
    alta = Indice((poligonos_validos(geometria(f)), {
        "id_mag": f["OBJECTID"], "clase_susceptibilidad": "ALTA"
    }) for f in mapa)
    print("Recortando vías estatales y distribuyendo longitudes.", flush=True)
    claves_cuenca = ("id_cuenca", "codigo_pfafstetter")
    vias = vias_alta(mit_ds.GetLayer(), alta, crs, "TRAMO_ID", {
        "tramo_id": "TRAMO_ID", "codigo_via": "CODIGO_DE_", "nombre_tramo": "NOMBRE_TRA",
    }, "km_mit_alta")
    por_dpa = repartir_vias(vias, parroquias, campos, "km_mit_alta")
    por_cuenca = repartir_vias(vias, cuencas, claves_cuenca, "km_mit_alta")

    extras = []
    poblados, vial_igm, igm_dpa, igm_cuenca = [], [], [], []
    if args.poblados_igm:
        print("Cruzando los poblados de referencia del IGM.", flush=True)
        fuente = ogr.Open(str(args.poblados_igm))
        poblados = poblados_alta(fuente.GetLayer(), alta, parroquias, cuencas, crs)
        extras.append("poblados_igm_alta")
    if args.vias_igm:
        print("Recortando la red vial de referencia del IGM.", flush=True)
        fuente = ogr.Open(str(args.vias_igm))
        vial_igm = vias_alta(fuente.GetLayer(), alta, crs, "OBJECTID", {
            "id_igm": "OBJECTID", "tipo_via": "typ_desc", "superficie": "rst_desc",
        }, "km_igm_alta")
        igm_dpa = repartir_vias(vial_igm, parroquias, campos, "km_igm_alta")
        igm_cuenca = repartir_vias(vial_igm, cuencas, claves_cuenca, "km_igm_alta")
        extras.append("km_igm_alta")

    fuente_area = superficies_dpa(args.superficies)
    area_ecu = fuente_area[("nacional", "ECU")]
    nacional = {
        "nivel": "nacional", "codigo_dpa": "ECU", "territorio": "Ecuador",
        **indicadores(contar(salud, vias, poblados, vial_igm)[None], extras, area_ecu)
    }
    resumen = [nacional]
    driver = ogr.GetDriverByName("GPKG")
    gpkg = driver.CreateDataSource(str(salida / "ecuador_exposicion_inundaciones.gpkg"))
    for nivel, (capa, clave, etiqueta) in DPA.items():
        conteo = contar(salud, por_dpa, poblados, igm_dpa, clave)
        registros = []
        origen = dpa_ds.GetLayerByName(capa)
        transformar = transformador(origen, wgs)
        claves = set()
        for f in origen:
            codigo = f[clave]
            claves.add(codigo)
            fila = {
                "nivel": nivel, "codigo_dpa": codigo, "territorio": f[etiqueta],
                **indicadores(conteo[codigo], extras, fuente_area[(nivel, codigo)]),
            }
            resumen.append(fila)
            registros.append((geometria(f, transformar), {**fila, **{
                k: f[k] for k in campos if k in f.keys()
            }, "tipo": f["tipo"]}))
        if claves != {codigo for n, codigo in fuente_area if n == nivel}:
            raise ValueError("El resumen MAG y los límites CONALI tienen códigos distintos.")
        if conteo[None]:
            resumen.append({
                "nivel": nivel, "codigo_dpa": "SIN DPA", "territorio": "Sin asignación espacial",
                **dict.fromkeys(area_ecu), **indicadores(conteo[None], extras),
            })
        guardar_capa(gpkg, capa, registros, ogr.wkbMultiPolygon, wgs)

    conteo_cuencas = contar(salud, por_cuenca, poblados, igm_cuenca, "id_cuenca")
    resumen_cuencas = [(g, {**a, **indicadores(conteo_cuencas[a["id_cuenca"]], extras)})
                       for g, a in cuencas.registros]
    tabla_cuencas = [a for _, a in resumen_cuencas]
    if conteo_cuencas[None]:
        tabla_cuencas.append({
            "id_cuenca": None, "codigo_pfafstetter": None, "cuenca": "Sin asignación hidrográfica",
            "demarcacion": None, **indicadores(conteo_cuencas[None], extras),
        })

    fuentes = [
        ("MAG", "Mapa de susceptibilidad a inundaciones 2024, 1:25 000", PORTAL_MAG),
        ("MSP", "Establecimientos de salud, julio de 2026", PORTAL_IEDG),
        ("MIT", "Red vial estatal, versión 2026", PORTAL_IEDG),
        ("CONALI", "Organización Territorial del Estado, 17 de julio de 2026",
         "https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial"),
        ("MAE", "Unidades hidrográficas Pfafstetter nivel 5, edición de noviembre de 2022",
         "https://www.arcgis.com/home/item.html?id=5c24bfc422e84d1aacc8c988a0a768b6"),
    ]
    if args.poblados_igm:
        fuentes.append(("IGM", f"Poblados de referencia, archivo local {args.poblados_igm.name}", None))
    if args.vias_igm:
        fuentes.append(("IGM", f"Vías 1:50 000 de referencia, archivo local {args.vias_igm.name}", None))
    tabla_fuentes = [dict(institucion=i, descripcion=d, url=url) for i, d, url in fuentes]
    for nombre, filas, tipo in (
        ("cuencas_mae_n5", resumen_cuencas, ogr.wkbMultiPolygon),
        ("mag_susceptibilidad_alta", alta.registros, ogr.wkbMultiPolygon),
        ("establecimientos_msp", salud, ogr.wkbPoint),
        ("mit_alta", vias, ogr.wkbMultiLineString),
        ("mit_alta_por_parroquia", por_dpa, ogr.wkbMultiLineString),
        ("mit_alta_por_cuenca", por_cuenca, ogr.wkbMultiLineString),
        ("resumen_dpa", [(None, f) for f in resumen], ogr.wkbNone),
        ("resumen_cuencas", [(None, f) for f in tabla_cuencas], ogr.wkbNone),
        ("poblados_igm_alta", poblados, ogr.wkbPoint),
        ("igm_vias_alta", vial_igm, ogr.wkbMultiLineString),
        ("igm_vias_alta_por_parroquia", igm_dpa, ogr.wkbMultiLineString),
        ("igm_vias_alta_por_cuenca", igm_cuenca, ogr.wkbMultiLineString),
        ("fuentes", [(None, f) for f in tabla_fuentes], ogr.wkbNone),
    ):
        guardar_capa(gpkg, nombre, filas, tipo, crs if tipo != ogr.wkbNone else None)
    gpkg = None

    guardar_csv(salida / "resumen_dpa.csv", resumen)
    guardar_csv(salida / "resumen_cuencas.csv", tabla_cuencas)
    guardar_csv(salida / "establecimientos_msp.csv", [a for _, a in salud])
    guardar_csv(salida / "tramos_mit_alta.csv", [a for _, a in vias])
    print(nacional, flush=True)


def main():
    mag = INSUMOS / "mag-inundaciones-2024" / "ma000_susceptibilidad_inundaciones_2024.shp"
    piloto = INSUMOS / "piloto-h0371"
    msp = piloto / "Establecimientos_salud"
    argumentos = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.ArgumentDefaultsHelpFormatter
    )
    for clave, ruta in {
        "mag": mag, "mae": INSUMOS / "cuencas_mae_n5.geojson",
        "dpa": Path("data-raw/release/geoecu_dpa_alta.gpkg"),
        "msp": msp / "Establecimientos_salud_MSP_julio2026.shp",
        "msp-csv": msp / "20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv",
        "mit": piloto / "Red_vial_estatal" / "Red_Vial_Estatal_mit_shp.shp",
        "superficies": BUILD / "mag_inundaciones_2024_resumen_dpa.csv",
        "salida": BUILD / "exposicion-inundaciones-ecuador",
    }.items():
        argumentos.add_argument(f"--{clave}", type=Path, default=ruta, help="Ruta local.")
    argumentos.add_argument("--poblados-igm", type=Path, help="Shapefile local poblado_p.shp.")
    argumentos.add_argument("--vias-igm", type=Path, help="Shapefile local vias_50k_IGM.shp.")
    args = argumentos.parse_args()
    args.salida.parent.mkdir(parents=True, exist_ok=True)
    if args.salida.exists():
        raise FileExistsError(f"Ya existe {args.salida}. Indica otra carpeta con --salida.")
    with TemporaryDirectory(dir=args.salida.parent, prefix=".exposicion-") as carpeta:
        parcial = Path(carpeta) / "resultado"
        parcial.mkdir()
        preparar(args, parcial)
        parcial.rename(args.salida)
    print(f"Archivos generados en {args.salida}.")


if __name__ == "__main__":
    main()
