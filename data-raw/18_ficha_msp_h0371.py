"""Genera la ficha MSP y sus capas para la cuenca preliminar H0371.

Desde geoecu: python3 data-raw/18_ficha_msp_h0371.py /ruta/vias_50k_IGM.shp
Requiere GDAL para Python, Matplotlib y ReportLab.
"""

import argparse
import csv
from datetime import date
from html import escape
from io import BytesIO
from pathlib import Path
from tempfile import TemporaryDirectory

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.collections import LineCollection, PatchCollection
from matplotlib.patches import PathPatch
from matplotlib.path import Path as PlotPath
from osgeo import ogr, osr
from reportlab.lib import colors
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen.canvas import Canvas
from reportlab.platypus import Paragraph, Table, TableStyle


PROYECTO = Path("data-raw/build/piloto-h0371")
INSUMOS = Path("data-raw/insumos/piloto-h0371")
PORTAL_IEDG = "https://www.iedg.gob.ec/servicios/descargas/"
FICHA_MAG = "https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000"
LISTADO_MSP = (
    "https://www.salud.gob.ec/wp-content/uploads/2026/12/"
    "PLAZAS-PARA-EL-PERIODO-ENERO-DICIEMBRE-2027.pdf#page=113"
)
ECU911 = "https://www.ecu911.gob.ec/consulta-de-vias/"
TINTA = "#143649"
MUTED = "#47626D"
ALTA = "#E6A48D"
ESTATAL = "#A83521"
IGM = "#9F6737"


def crs(epsg):
    srs = osr.SpatialReference()
    srs.ImportFromEPSG(epsg)
    srs.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    return srs


def transformar(geom, origen, destino):
    copia = geom.Clone()
    copia.FlattenTo2D()
    if not origen.IsSame(destino):
        copia.Transform(osr.CoordinateTransformation(origen, destino))
    return copia


def leer(ruta, destino, nombre=None, territorio=None):
    """Lee geometrías y atributos de una capa en el CRS de trabajo."""
    fuente = ogr.Open(str(ruta), 0)
    capa = fuente.GetLayerByName(nombre) if nombre else fuente.GetLayer(0)
    origen = capa.GetSpatialRef()
    origen.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    if territorio is not None:
        capa.SetSpatialFilter(transformar(territorio, destino, origen))
    for f in capa:
        geom = f.GetGeometryRef()
        if geom is None or geom.IsEmpty():
            continue
        geom = transformar(geom, origen, destino)
        if territorio is None or geom.Intersects(territorio):
            yield geom, f.items()


def lineas(geom):
    if geom.IsEmpty():
        return
    if geom.GetGeometryName() == "LINESTRING":
        yield geom
    elif geom.GetGeometryName() in {"GEOMETRYCOLLECTION", "MULTILINESTRING"}:
        for parte in geom:
            yield from lineas(parte)


def recortar_via(geom, mascara):
    multi = ogr.Geometry(ogr.wkbMultiLineString)
    if geom.Intersects(mascara):
        for parte in lineas(geom.Intersection(mascara)):
            if parte.Length() > 0:
                multi.AddGeometry(parte)
    return multi


def vial_alta(registros, mascara, campos, red):
    salida = []
    for geom, attrs in registros:
        corte = recortar_via(geom, mascara)
        if corte.IsEmpty():
            continue
        datos = {nuevo: attrs[original] for nuevo, original in campos.items()}
        salida.append((corte, {"red": red, **datos, "km_en_alta": corte.Length() / 1000}))
    return salida


def salud_2026(srs, cuenca, alta, archivo_contexto, altas_igm, altas_mit):
    carpeta = INSUMOS / "Establecimientos_salud"
    with (carpeta / "20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv").open(
        encoding="cp1252", newline=""
    ) as f:
        tabla = {r["UNI_CODIGO"].strip().zfill(6): r for r in csv.DictReader(f, delimiter=";")}
    antiguos = {
        str(a["UNI_CODIGO"]).zfill(6): g
        for g, a in leer(archivo_contexto, srs, "establecimientos_msp_2022")
    }
    registros = []
    for punto, attrs in leer(carpeta / "Establecimientos_salud_MSP_julio2026.shp",
                             srs, territorio=cuenca):
        codigo = str(attrs["UNI_CODIGO"]).zfill(6)
        fila = tabla[codigo]
        anterior = antiguos.get(codigo)
        longitude, latitude, _ = transformar(punto, srs, crs(4326)).GetPoint()
        registros.append((punto, {
            "unicodigo": codigo,
            "establecimiento": attrs["NOMBRE_OFI"],
            "provincia": fila["DPA_DESPRO"],
            "canton": fila["DPA_DESCAN"],
            "parroquia": fila["DPA_DESPAR"],
            "dpa_parroquia": fila["DPA_PARROQ"].zfill(6),
            "longitud": longitude,
            "latitud": latitude,
            "en_clase_alta": int(alta.Intersects(punto)),
            "en_alta_2022": int(alta.Intersects(anterior)) if anterior is not None else None,
            "diferencia_m_2022": punto.Distance(anterior) if anterior is not None else None,
            "m_via_igm_alta": min(punto.Distance(g) for g, _ in altas_igm),
            "m_via_estatal_alta": min(punto.Distance(g) for g, _ in altas_mit),
        }))
    codigos = [a["unicodigo"] for _, a in registros]
    if len(codigos) != len(set(codigos)):
        raise ValueError("El inventario contiene unicódigos repetidos en la cuenca.")
    return sorted(registros, key=lambda r: r[1]["unicodigo"])


def escribir_capa(gpkg, nombre, registros, srs, tipo):
    capa = gpkg.CreateLayer(nombre, srs=srs, geom_type=tipo)
    if not registros:
        return
    for k, v in registros[0][1].items():
        ejemplo = next((a[k] for _, a in registros if a[k] is not None), None)
        t = ogr.OFTInteger if isinstance(ejemplo, int) else (
            ogr.OFTReal if isinstance(ejemplo, float) else ogr.OFTString
        )
        capa.CreateField(ogr.FieldDefn(k, t))
    definicion = capa.GetLayerDefn()
    capa.StartTransaction()
    for geom, attrs in registros:
        f = ogr.Feature(definicion)
        for k, v in attrs.items():
            if v is not None:
                f.SetField(k, v)
        f.SetGeometry(geom)
        capa.CreateFeature(f)
    capa.CommitTransaction()


def guardar_tabla(ruta, filas):
    with ruta.open("w", newline="", encoding="utf-8-sig") as f:
        salida = csv.DictWriter(f, fieldnames=list(dict.fromkeys(k for r in filas for k in r)))
        salida.writeheader()
        salida.writerows(filas)


def graficar(cuenca, zonas, vias, estatal, salud, poblados, rio):
    def poligonos(geom):
        if geom.GetGeometryName() == "POLYGON":
            yield geom
        elif geom.GetGeometryName() == "MULTIPOLYGON":
            yield from geom

    def parche(g):
        segmentos = [
            PlotPath([(x, y) for x, y, *_ in anillo.GetPoints()], closed=True)
            for anillo in g
        ]
        return PathPatch(PlotPath.make_compound_path(*segmentos))

    def trazar(red, color, ancho, z):
        trazos = [[(x, y) for x, y, *_ in l.GetPoints()]
                  for g, _ in red for l in lineas(g)]
        ax.add_collection(LineCollection(trazos, colors=color, linewidths=ancho, zorder=z))

    fig, ax = plt.subplots(figsize=(8.6, 5.4), dpi=185)
    fig.subplots_adjust(left=0, right=1, bottom=0, top=1)
    fig.patch.set_facecolor("#F2F6F6")
    ax.set_facecolor("#F2F6F6")
    ax.add_collection(PatchCollection([parche(g) for g in poligonos(cuenca)],
                                      facecolor="#FAFBF8", edgecolor="#4F777A",
                                      linewidth=1.25, zorder=1))
    ax.add_collection(PatchCollection([parche(g) for x, _ in zonas for g in poligonos(x)],
                                      facecolor=ALTA, edgecolor="none", zorder=3))
    trazar(rio, "#8CB9C7", 0.26, 4)
    trazar(vias, IGM, 0.67, 5)
    trazar(estatal, ESTATAL, 1.8, 6)
    for g, _ in poblados:
        ax.scatter(g.GetX(), g.GetY(), s=9, color="#4D7177", zorder=7, linewidth=0)
    for g, a in salud:
        if a["en_clase_alta"]:
            ax.scatter(g.GetX(), g.GetY(), color=TINTA, edgecolor="white",
                       linewidth=.8, s=66, zorder=10)
            delta = (12, 12) if a["unicodigo"] == "001176" else (9, -18)
            ax.annotate(a["establecimiento"].title(), (g.GetX(), g.GetY()),
                        xytext=delta, textcoords="offset points",
                        color=TINTA, fontsize=9.6, fontweight="bold", zorder=11,
                        bbox=dict(facecolor="white", edgecolor="none", boxstyle="round,pad=.30"),
                        arrowprops=dict(arrowstyle="-", color=TINTA, lw=.75))
        else:
            ax.scatter(g.GetX(), g.GetY(), color="#5D8391", s=12, zorder=7, linewidth=0)
    x0, x1, y0, y1 = cuenca.GetEnvelope()
    dx, dy = x1 - x0, y1 - y0
    ax.set(xlim=(x0-.09*dx, x1+.09*dx), ylim=(y0-.085*dy, y1+.085*dy), aspect="equal")
    ax.set_axis_off()
    pos, y = x0+.03*dx, y0-.028*dy
    ax.plot([pos, pos+5000], [y, y], color=TINTA, lw=1.4)
    ax.text(pos+2500, y+400, "5 km", color=TINTA, ha="center", fontsize=9)
    pos, y = x1-.02*dx, y1-.025*dy
    ax.annotate("", (pos, y), (pos, y-2450), arrowprops=dict(arrowstyle="-|>", color=TINTA, lw=1.1))
    ax.text(pos, y+310, "N", color=TINTA, ha="center", fontsize=10, fontweight="bold")
    salida = BytesIO()
    fig.savefig(salida, format="png", facecolor=fig.get_facecolor())
    plt.close(fig)
    salida.seek(0)
    return salida


def formato(x, dec=1):
    return f"{x:,.{dec}f}".replace(",", "!").replace(".", ",").replace("!", ".")


def pdf_ficha(ruta, imagen, salud, iga, mit, poblados, fecha):
    fuentes = Path("/usr/share/fonts/truetype/lato")
    pdfmetrics.registerFont(TTFont("Lato", str(fuentes/"Lato-Regular.ttf")))
    pdfmetrics.registerFont(TTFont("LatoBold", str(fuentes/"Lato-Bold.ttf")))
    pdfmetrics.registerFontFamily("Lato", normal="Lato", bold="LatoBold")
    pagina = Canvas(str(ruta), pagesize=A4)
    pagina.setTitle("Ficha MSP | Exposición a inundaciones en la cuenca H0371")
    pagina.setSubject("Cruce territorial para preparación y continuidad de servicios de salud")
    W, H = A4
    izq = 38
    ancho = W - 2 * izq

    def par(texto, y, x=izq, w=ancho, size=10.4, leading=14.4, color=TINTA):
        estilo = ParagraphStyle("cuerpo", fontName="Lato", textColor=colors.HexColor(color),
                                fontSize=size, leading=leading, alignment=TA_LEFT)
        bloque = Paragraph(texto, estilo)
        _, h = bloque.wrap(w, H)
        bloque.drawOn(pagina, x, y-h)
        return y-h

    def rotulo(texto, y, size=12, color=TINTA):
        pagina.setFont("LatoBold", size)
        pagina.setFillColor(colors.HexColor(color))
        pagina.drawString(izq, y, texto)

    def cabecera(num, titulo):
        pagina.setFillColor(colors.HexColor(TINTA))
        pagina.rect(0, H-8, W, 8, fill=1, stroke=0)
        rotulo("FICHA TÉCNICA MSP  /  PILOTO H0371", H-39, 10, MUTED)
        rotulo(titulo, H-77, 25)
        par(f"San Pablo en Palmar · Bolívar y Los Ríos · {fecha:%d/%m/%Y}", H-91,
            size=10.6, color=MUTED)
        pagina.setStrokeColor(colors.HexColor("#C5D4D7"))
        pagina.line(izq, 46, W-izq, 46)
        par("geoecu · Preparación y continuidad de servicios de salud", 35, size=8.4, color=MUTED)
        pagina.setFont("LatoBold", 8.4)
        pagina.setFillColor(colors.HexColor(MUTED))
        pagina.drawRightString(W-izq, 26, f"{num} / 2")

    altos = [a for _, a in salud if a["en_clase_alta"]]
    k_igm = sum(a["km_en_alta"] for _, a in iga)
    k_mit = sum(a["km_en_alta"] for _, a in mit)
    cabecera(1, "Exposición a inundaciones")
    unidades = [
        (f"{len(altos)} de {len(salud)}", "establecimientos<br/>MSP · julio 2026"),
        (f"{len(poblados)}", "poblados del IGM<br/>en clase alta"),
        (f"{formato(k_igm)} km", "red local IGM<br/>en clase alta"),
        (f"{formato(k_mit)} km", "red estatal MIT<br/>en clase alta"),
    ]
    separa = 8
    cw = (ancho - 3 * separa) / 4
    for i, (valor, label) in enumerate(unidades):
        x = izq + i * (cw + separa)
        pagina.setFillColor(colors.HexColor("#EFF5F4"))
        pagina.roundRect(x, 637, cw, 68, 6, fill=1, stroke=0)
        par(f"<b>{valor}</b>", 691, x+9, cw-18, size=17, leading=19)
        par(label, 666, x+9, cw-18, size=9.1, leading=11.4, color=MUTED)
    pagina.drawImage(ImageReader(imagen), izq, 289, ancho, 331,
                     preserveAspectRatio=True, anchor="c")
    items = [(ALTA, "Susceptibilidad alta MAG", "área"), (IGM, "Vía IGM en clase alta", "línea"),
             (ESTATAL, "Vía estatal en clase alta", "línea"),
             (TINTA, "Establecimiento en clase alta", "punto"),
             ("#5D8391", "Otro establecimiento del inventario", "punto"),
             ("#4D7177", "Poblado en clase alta", "punto")]
    for i, (color, nombre, simbolo) in enumerate(items):
        x = izq + (i % 2) * 255
        y = 282 - (i // 2) * 15
        pagina.setFillColor(colors.HexColor(color))
        pagina.setStrokeColor(colors.HexColor(color))
        if simbolo == "línea":
            pagina.setLineWidth(1.8)
            pagina.line(x, y-1, x+11, y-1)
        elif simbolo == "punto":
            pagina.circle(x+5, y-1, 3.4, fill=1, stroke=0)
        else:
            pagina.rect(x, y-6, 9, 9, fill=1, stroke=0)
        par(nombre, y+4, x+15, 235, size=9.1, color=MUTED)

    rotulo("Prioridades de verificación", 222, 13)
    y = par("<b>Estero de la Plata.</b> Confirmar con el Distrito 12D01 la coordenada publicada "
            "en 2026. La diferencia de aproximadamente 4,25 km frente al registro de 2022 "
            "cambia la clase del punto en este cruce.", 205)
    y = par("<b>24 de Mayo.</b> Revisar el acceso efectivo entre el establecimiento y la E491. "
            "El tramo estatal clasificado como alto pasa a unos 146 m en línea recta.", y-10)
    par("La ficha orienta la preparación territorial. La operación del establecimiento y la "
        "transitabilidad se verifican con el MSP y el ECU 911.", y-12, size=9.4, color=MUTED)
    pagina.showPage()

    cabecera(2, "Establecimientos y accesos")
    rows = [["Unicódigo", "Establecimiento", "Parroquia y cantón", "Contraste 2022–2026"]]
    for a in altos:
        nombre = a["establecimiento"].title()
        territorio = (
            "Febres Cordero (Las Juntas) · Babahoyo" if a["unicodigo"] == "001155"
            else "Montalvo · Montalvo"
        )
        dif = a["diferencia_m_2022"]
        cambio = f"{formato(dif/1000, 2)} km entre registros" if dif > 1 else "Coordenadas coincidentes"
        rows.append([a["unicodigo"], nombre, territorio, cambio])
    table_style = ParagraphStyle("celda", fontName="Lato", fontSize=9.3,
                                 leading=12.2, textColor=colors.HexColor(TINTA),
                                 alignment=TA_LEFT)
    tb = Table([[Paragraph(escape(v) if i else f"<b>{escape(v)}</b>", table_style)
                 for v in fila] for i, fila in enumerate(rows)],
               colWidths=[72, 121, 175, ancho-368])
    tb.setStyle(TableStyle([("BACKGROUND", (0,0), (-1,0), colors.HexColor("#E6F0EF")),
                            ("ROWBACKGROUNDS", (0,1), (-1,-1),
                             [colors.white, colors.HexColor("#F6F8F8")]),
                            ("VALIGN",(0,0),(-1,-1),"TOP"),
                            ("TOPPADDING",(0,0),(-1,-1),8),
                            ("BOTTOMPADDING",(0,0),(-1,-1),8),
                            ("LINEBELOW",(0,0),(-1,-1),.35,colors.HexColor("#CDDADB"))]))
    _, h = tb.wrap(ancho,H)
    y = 709-h
    tb.drawOn(pagina, izq, y)

    rotulo("Redes viales en clase alta", y-29, 13)
    a = mit[0][1]
    y = par(f"<b>Red Estatal MIT 2026.</b> {escape(a['codigo_via'])} · "
            f"{escape(a['nombre_tramo'].title())} · ID {escape(a['id_tramo'])}. "
            f"{formato(k_mit,2)} km de intersección con la clase alta.", y-40)
    y = par(f"<b>Red local IGM 1:50.000.</b> {len(iga)} registros de tramos suman "
            f"{formato(k_igm,2)} km. El CSV indica el ID de origen y la longitud "
            "recortada de cada registro. Las dos redes se consultan por separado.", y-8)

    rotulo("Poblados de referencia", y-26, 13)
    nombres = ", ".join(escape(a["nombre"]) for _, a in poblados)
    y = par(nombres + ".", y-37)

    rotulo("Método y fuentes", y-25, 13)
    y = par("Se intersectó el polígono de clase alta del MAG con los establecimientos de "
            "julio de 2026 y los ejes viales dentro de la cuenca preliminar H0371. "
            "Longitudes y distancias en línea recta calculadas en WGS 84 / UTM 17S.",
            y-37, size=9.4, leading=13)
    y = par("El mapa MAG representa susceptibilidad a escala 1:25.000. Los establecimientos "
            "se contrastaron por unicódigo con el archivo MSP 2022. Los dos centros "
            "figuran como Centro de Salud A en el listado MSP 2027. La cuenca proviene de la delimitación "
            "preliminar del piloto geoecu.", y-7, size=9.4, leading=13)
    fuentes_pdf = [(FICHA_MAG, "Mapa de susceptibilidad MAG 2024"),
                   (PORTAL_IEDG, "Inventarios MSP y MIT 2026 en IEDG"),
                   (LISTADO_MSP, "Listado MSP de plazas 2027"),
                   (ECU911, "Consulta de novedades viales del ECU 911")]
    enlaces = "  ·  ".join(f'<link href="{u}" color="#165971">{nombre}</link>'
                            for u, nombre in fuentes_pdf)
    par(enlaces, y-9, size=8.9, leading=12)
    pagina.showPage()
    pagina.save()


def construir(archivo_igm):
    ogr.UseExceptions()
    srs = crs(32717)
    contexto = PROYECTO / "h0371_contexto_local.gpkg"
    cuenca, atributos = next(leer(contexto, srs, "cuenca"))
    zona = [(g, {"clase": a["clase_susceptibilidad"]}) for g, a in
            leer(PROYECTO/"h0371_inundaciones_mag_2024.gpkg", srs)
            if a["clase_susceptibilidad"] == "ALTA"]
    m = ogr.Geometry(ogr.wkbMultiPolygon)
    for g, _ in zona:
        if g.GetGeometryName() == "POLYGON":
            m.AddGeometry(g)
        else:
            for h in g:
                m.AddGeometry(h)
    alta = m.UnionCascaded()

    campos = {"id_tramo": "OBJECTID", "tipo_via": "typ_desc", "superficie": "rst_desc"}
    vias = vial_alta(leer(archivo_igm, srs, territorio=cuenca), alta, campos, "IGM 1:50.000")
    nombre_mit = INSUMOS/"Red_vial_estatal"/"Red_Vial_Estatal_mit_shp.shp"
    campos = {"id_tramo": "TRAMO_ID", "codigo_via": "CODIGO_DE_", "nombre_tramo": "NOMBRE_TRA"}
    mit = vial_alta(leer(nombre_mit, srs, territorio=cuenca), alta, campos, "MIT 2026")
    salud = salud_2026(srs, cuenca, alta, contexto, vias, mit)
    barrios = [(g, {"nombre": a["nam"]}) for g, a in leer(contexto, srs, "poblados_igm")
               if alta.Intersects(g)]
    rios = list(leer(contexto, srs, "rios_simples_igm"))
    imagen = graficar(cuenca, zona, vias, mit, salud, barrios, rios)

    destino = PROYECTO/"ficha_msp_h0371"
    destino.mkdir(exist_ok=True)
    with TemporaryDirectory(dir=destino) as temporal:
        t = Path(temporal)
        gpkg = ogr.GetDriverByName("GPKG").CreateDataSource(str(t/"h0371_exposicion_msp.gpkg"))
        escribir_capa(gpkg, "cuenca", [(ogr.ForceToMultiPolygon(cuenca), atributos)],
                       srs, ogr.wkbMultiPolygon)
        escribir_capa(gpkg, "susceptibilidad_alta", [(ogr.ForceToMultiPolygon(g), a) for g,a in zona],
                       srs, ogr.wkbMultiPolygon)
        escribir_capa(gpkg, "vias_igm_alta", vias, srs, ogr.wkbMultiLineString)
        escribir_capa(gpkg, "vias_estatales_alta", mit, srs, ogr.wkbMultiLineString)
        escribir_capa(gpkg, "establecimientos_msp_2026", salud, srs, ogr.wkbPoint)
        escribir_capa(gpkg, "poblados_alta", barrios, srs, ogr.wkbPoint)
        gpkg = None
        guardar_tabla(t/"h0371_establecimientos_msp_2026.csv", [a for _, a in salud])
        guardar_tabla(t/"h0371_tramos_en_clase_alta.csv", [a for _, a in mit+vias])
        pdf_ficha(t/"ficha_msp_h0371.pdf", imagen, salud, vias, mit, barrios, date.today())
        for archivo in t.iterdir():
            archivo.replace(destino/archivo.name)
    print(destino)
    print(len(salud), "establecimientos 2026;", sum(a["en_clase_alta"] for _, a in salud), "en clase alta.")
    print(len(vias), "registros IGM;", len(mit), "tramo estatal;", len(barrios), "poblados.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("vias_igm", type=Path, help="Shapefile de vías IGM a 1:50.000")
    construir(parser.parse_args().vias_igm)
