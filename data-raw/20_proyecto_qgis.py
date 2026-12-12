"""Abre el cruce nacional de geoecu como un proyecto QGIS portátil.

Ejecutar desde geoecu con Python de QGIS:
    QT_QPA_PLATFORM=offscreen /usr/bin/python3 data-raw/20_proyecto_qgis.py
"""
import argparse
from pathlib import Path
import sqlite3

from qgis.core import (
    Qgis,
    QgsApplication,
    QgsBookmark,
    QgsCategorizedSymbolRenderer,
    QgsCoordinateReferenceSystem,
    QgsFeatureRequest,
    QgsFillSymbol,
    QgsLineSymbol,
    QgsMarkerSymbol,
    QgsProject,
    QgsRectangle,
    QgsReferencedRectangle,
    QgsRendererCategory,
    QgsVectorLayer,
)
from qgis.PyQt.QtGui import QColor


DIRECTORIO = Path("data-raw/build/exposicion-inundaciones-ecuador")


def relleno(color, borde, ancho):
    return QgsFillSymbol.createSimple({
        "color": color, "outline_color": borde, "outline_width": str(ancho),
    })


def linea(color, ancho):
    return QgsLineSymbol.createSimple({"line_color": color, "line_width": str(ancho)})


def punto(color, nombre, tamano):
    return QgsMarkerSymbol.createSimple({
        "name": nombre, "color": color, "size": str(tamano),
        "outline_color": "white", "outline_width": "0.24",
    })


def agregar(proyecto, grupo, gpkg, tabla, nombre, visible=False, simbolo=None, filtro=None):
    capa = QgsVectorLayer(f"{gpkg}|layername={tabla}", nombre, "ogr")
    if not capa.isValid():
        raise ValueError(f"No se pudo leer {tabla} del GeoPackage.")
    if filtro and not capa.setSubsetString(filtro):
        raise ValueError(f"El filtro de {tabla} no se pudo aplicar.")
    if simbolo is not None:
        capa.renderer().setSymbol(simbolo)
    capa.setReadOnly(True)
    proyecto.addMapLayer(capa, False)
    nodo = grupo.addLayer(capa)
    nodo.setItemVisibilityChecked(visible)
    nodo.setExpanded(False)
    return capa


def encuadre(capa, filtro=None, margen=1.08):
    rect = QgsRectangle()
    peticion = QgsFeatureRequest()
    if filtro:
        peticion.setFilterExpression(filtro)
    for feature in capa.getFeatures(peticion):
        rect.combineExtentWith(feature.geometry().boundingBox())
    if rect.isEmpty():
        raise ValueError(f"El encuadre {filtro} no contiene geometrías.")
    rect.scale(margen)
    return QgsReferencedRectangle(rect, capa.crs())


def crear_proyecto(gpkg, salida):
    with sqlite3.connect(f"{gpkg.as_uri()}?mode=ro", uri=True) as db:
        tablas = {r[0] for r in db.execute("SELECT table_name FROM gpkg_contents")}
    proyecto = QgsProject.instance()
    proyecto.setTitle("Ecuador | Exposición a inundaciones")
    proyecto.setCrs(QgsCoordinateReferenceSystem("EPSG:4326"))
    proyecto.setFilePathStorage(Qgis.FilePathType.Relative)
    proyecto.setBackgroundColor(QColor("#eef4f7"))
    meta = proyecto.metadata()
    meta.setTitle(proyecto.title())
    meta.setAbstract(
        "Cruce cartográfico para planificación. Susceptibilidad MAG 2024, inventario MSP "
        "julio de 2026, red estatal MIT 2026, límites CONALI y cuencas MAE. "
        "El mapa MAG cubre Ecuador continental. La tabla Fuentes identifica las ediciones."
    )
    proyecto.setMetadata(meta)
    raiz = proyecto.layerTreeRoot()

    exposicion = raiz.addGroup("Exposición a inundaciones")
    salud = agregar(proyecto, exposicion, gpkg, "establecimientos_msp",
                    "MSP en susceptibilidad alta", True, filtro='"en_clase_alta" = 1')
    salud.setRenderer(QgsCategorizedSymbolRenderer("movil_msp", [
        QgsRendererCategory(0, punto("#126a76", "circle", 2.7), "Establecimiento fijo"),
        QgsRendererCategory(1, punto("#aa700c", "diamond", 3.0), "Ubicación registrada de unidad móvil"),
    ]))
    salud.setDisplayExpression('"establecimiento"')
    exposicion.findLayer(salud.id()).setExpanded(True)
    agregar(proyecto, exposicion, gpkg, "mit_alta", "Vías estatales MIT en clase alta",
            True, linea("#943a32", 0.44))
    agregar(proyecto, exposicion, gpkg, "mag_susceptibilidad_alta",
            "Susceptibilidad alta MAG 2024", True, relleno("#eead87", "0,0,0,0", 0))
    agregar(proyecto, exposicion, gpkg, "establecimientos_msp",
            "Inventario MSP completo", simbolo=punto("#6c8a96", "circle", 1.8))
    for tabla, nombre, simbolo in (
        ("poblados_igm_alta", "Poblados IGM de referencia en clase alta", punto("#5a6251", "square", 1.7)),
        ("igm_vias_alta", "Vías IGM de referencia en clase alta", linea("#876450", 0.25)),
    ):
        if tabla in tablas:
            agregar(proyecto, exposicion, gpkg, tabla, nombre, simbolo=simbolo)

    limites = raiz.addGroup("Territorio y cuencas")
    agregar(proyecto, limites, gpkg, "parroquias", "Parroquias CONALI",
            simbolo=relleno("0,0,0,0", "#919ca4", 0.13))
    agregar(proyecto, limites, gpkg, "cantones", "Cantones CONALI",
            simbolo=relleno("0,0,0,0", "#667d90", 0.22))
    agregar(proyecto, limites, gpkg, "cuencas_mae_n5", "Unidades hidrográficas MAE nivel 5",
            simbolo=relleno("0,0,0,0", "#2f698c", 0.28))
    provincias = agregar(proyecto, limites, gpkg, "provincias", "Provincias CONALI",
                         True)
    provincias.setRenderer(QgsCategorizedSymbolRenderer(
        'CASE WHEN "mag_pct_cobertura" = 0 THEN 0 ELSE 1 END',
        [
            QgsRendererCategory(1, relleno("#fcfaf4", "#516875", 0.29), "Con cobertura MAG"),
            QgsRendererCategory(0, relleno("#cfd5db", "#67747f", 0.29), "Sin cobertura MAG"),
        ],
    ))
    limites.findLayer(provincias.id()).setExpanded(True)

    detalle = raiz.addGroup("Consultas y fuentes")
    for tabla, nombre in (
        ("resumen_dpa", "Resumen por territorio"),
        ("resumen_cuencas", "Resumen por cuenca"),
        ("mit_alta_por_parroquia", "Vías MIT en clase alta por parroquia"),
        ("mit_alta_por_cuenca", "Vías MIT en clase alta por cuenca"),
        ("igm_vias_alta_por_parroquia", "Vías IGM en clase alta por parroquia"),
        ("igm_vias_alta_por_cuenca", "Vías IGM en clase alta por cuenca"),
        ("fuentes", "Fuentes"),
    ):
        if tabla in tablas:
            agregar(proyecto, detalle, gpkg, tabla, nombre)
    detalle.setExpanded(False)

    for nombre, filtro in (
        ("Ecuador", None),
        ("Ecuador continental", '"codigo_dpa" <> \'20\''),
        ("Galápagos", '"codigo_dpa" = \'20\''),
    ):
        extent = encuadre(provincias, filtro)
        marcador = QgsBookmark()
        marcador.setName(nombre)
        marcador.setExtent(extent)
        proyecto.bookmarkManager().addBookmark(marcador)
        if filtro is None:
            proyecto.viewSettings().setDefaultViewExtent(extent)

    proyecto.setFileName(str(salida))
    if not proyecto.write():
        raise RuntimeError(f"No se pudo guardar {salida}.")
    proyecto.clear()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directorio", type=Path, nargs="?", default=DIRECTORIO)
    args = parser.parse_args()
    carpeta = args.directorio.resolve()
    gpkg = carpeta / "ecuador_exposicion_inundaciones.gpkg"
    salida = carpeta / "exposicion_inundaciones_ecuador.qgz"
    if not gpkg.is_file():
        raise FileNotFoundError(f"Genera primero {gpkg}.")
    app = QgsApplication([], False)
    app.initQgis()
    try:
        crear_proyecto(gpkg, salida)
    finally:
        app.exitQgis()
    print(salida)


if __name__ == "__main__":
    main()
