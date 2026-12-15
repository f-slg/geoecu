# Consultar y leer las capas de geoecu

`geoecu_capas()` muestra el origen, cobertura, detalle espacial, fecha,
licencia y disponibilidad local de cada capa. Consultar el catálogo no
descarga datos.

## Usage

``` r
geoecu_capas()

geoecu_leer(
  capa,
  provincia = NULL,
  canton = NULL,
  resolucion = NULL,
  crs = 4326,
  archivo = NULL,
  fecha = NULL,
  preliminar = FALSE,
  parroquia = NULL,
  recortar = FALSE,
  actualizar = FALSE
)
```

## Arguments

- capa:

  Identificador devuelto en la columna `capa` del catálogo.

- provincia, canton, parroquia:

  Nombres o códigos DPA, como en
  [read_dpa](https://f-slg.github.io/geoecu/reference/read_dpa.md). Los
  filtros se aplican por atributos cuando la capa tiene el código
  correspondiente, o por intersección espacial. La capa `"pais"` se
  consulta sin filtros. Delimita edificios y puntos de interés de OSM, y
  WorldCover a 10 m, con al menos un filtro territorial.

- resolucion:

  Para la DPA, `"baja"` o `"alta"`. Para WorldCover en línea, `"baja"`
  (cerca de 100 m, por defecto) o `"alta"` (10 m).

- crs:

  Sistema de coordenadas de salida. Por defecto, EPSG:4326.

- archivo:

  Ruta opcional al archivo local de la fuente. Para OSM, indica un
  .osm.pbf. Para WorldCover o CHIRPS, indica un GeoTIFF. Para NASA
  POWER, indica el CSV regional de la variable solicitada.

- fecha:

  Fecha de precipitación CHIRPS en formato `"AAAA-MM-DD"`. Es
  obligatoria para la descarga.

- preliminar:

  Indica si se usa CHIRPS preliminar para fechas recientes. Por defecto
  se descarga la serie final. Con `archivo`, se deduce del nombre si se
  omite. Para archivos renombrados, indica `TRUE` si el producto es
  preliminar o `FALSE` si es final.

- recortar:

  Si es `TRUE`, recorta las capas vectoriales temáticas al límite de
  CONALI y conserva sus atributos. Sin filtros se usa el límite
  nacional. La selección por defecto conserva las geometrías completas.
  El recorte de puntos usa su ubicación. Los rásteres y las capas de
  límites administrativos siguen su lógica habitual.

- actualizar:

  Si es `TRUE`, descarga de nuevo la fuente del MAE, OpenStreetMap o
  NASA POWER, o el archivo CHIRPS de la fecha indicada. Usa esta opción
  sin `archivo`. La descarga validada sustituye la copia de la caché.
  Los archivos de la carpeta configurada se conservan. En NASA POWER se
  comprueban el parámetro y los datos mensuales antes de reemplazar el
  CSV en caché.

## Value

`geoecu_capas()` devuelve un `data.frame`. La columna `disponible`
indica si la capa viene incluida o si el archivo se encuentra en caché o
en la carpeta local. `fecha_cache` indica la fecha y hora de
modificación UTC del archivo fijo en caché, cuando existe.
`actualizacion` indica cómo se renueva la capa. Los archivos por fecha o
región se consultan a través de `geoecu_leer()`. La cobertura describe
dónde hay datos de la fuente, con un nivel de detalle que varía entre
capas. `geoecu_leer()` devuelve un objeto `sf` o `SpatRaster`, según la
capa.

## Details

`geoecu_leer()` devuelve capas vectoriales `sf` y rásteres `SpatRaster`.
Las capas de la DPA usan la misma descarga y caché de
[read_dpa](https://f-slg.github.io/geoecu/reference/read_dpa.md). La
capa `"pais"` reúne los límites de CONALI del continente, Galápagos y
las zonas en estudio. La selección de localidades de Natural Earth viene
incluida en el paquete y está pensada para mapas generales. Sus códigos
DPA se asignaron por intersección con CONALI.

Para establecimientos de salud, descarga el archivo del MSP desde la
IEDG y extrae `20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv`. Pasa la ruta
en `archivo` o coloca ese CSV en la carpeta de
[`geoecu_usar_carpeta()`](https://f-slg.github.io/geoecu/reference/geoecu_usar_carpeta.md).
La capa devuelve el identificador, el nombre y los códigos DPA
publicados por el MSP. Por defecto se filtra por esos códigos, con los
nombres y códigos de consulta resueltos en el catálogo CONALI. Usa
`recortar = TRUE` para seleccionar por la coordenada y el límite CONALI.
En ambos casos se conservan los códigos del inventario.

Las capas externas de Natural Earth y geoBoundaries son referencias
cartográficas. OpenStreetMap se lee desde un extracto compartido de
Geofabrik. `puntos_interes_osm` incluye nodos etiquetados como lugares
de interés. Los filtros territoriales seleccionan vectores por
intersección y recortan los rásteres con los límites de CONALI. En
edificios de OSM se reparan las huellas inválidas y se conservan las
partes con superficie y sus atributos originales.

Las redes de estaciones del INAMHI corresponden a un inventario de 2017.
Se conserva el código institucional en `codigo_estacion`. Las unidades
hidrográficas de nivel 5 del MAE conservan su geometría y llevan el
código de drenaje en `codigo_pfafstetter`. Consulta las fuentes y fechas
en `geoecu_capas()`.

`susceptibilidad_inundaciones` lee la cartografía del MAG de 2024 a
escala 1:25.000 para Ecuador continental. Usa el ZIP oficial, el
shapefile completo o una copia GeoPackage o GeoJSON en `archivo`. La
columna `clase_susceptibilidad` conserva las categorías del MAG.
[`geoecu_resumir_inundaciones()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_inundaciones.md)
calcula las superficies por código DPA.

ESA WorldCover muestra clases de cobertura del suelo de 2021. NASA POWER
ofrece climatologías de temperatura (°C) y humedad relativa del aire (%)
a 2 m, con doce capas mensuales y el período de la fuente en el atributo
`periodo_climatologico`. CHIRPS v3 sat estima precipitación diaria en mm
a 0,05 grados. Su distribución dentro de cada grupo de cinco días se
deriva de IMERG. Estas capas se leen con el paquete opcional `terra`.
[`geoecu_resumir_precipitacion()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_precipitacion.md)
calcula la media y la cobertura de una cuenca a partir de una capa de
precipitación.

Para un GeoTIFF local de CHIRPS, se reconocen los nombres
`chirps-v3.0.sat.AAAA.MM.DD.tif` (final) y
`chirps-v3.0.prelim.AAAA.MM.DD.tif` (preliminar). La fecha indicada en
el nombre, el GeoTIFF y los argumentos debe coincidir si se dispone de
varias fuentes. Un `preliminar` explícito debe concordar con el nombre.
Consulta la fecha con `terra::time(x)` y el producto con
`attr(x, "producto_chirps")` (`"prelim"` o `"final"`). Si se desconoce
alguno de estos datos, su valor es `NA`.

## Examples

``` r
geoecu_capas()
#>                                               capa    geometria resolucion
#> 1                                             pais MULTIPOLYGON       baja
#> 2                                             pais MULTIPOLYGON       alta
#> 3                                       provincias MULTIPOLYGON       baja
#> 4                                       provincias MULTIPOLYGON       alta
#> 5                                         cantones MULTIPOLYGON       baja
#> 6                                         cantones MULTIPOLYGON       alta
#> 7                                       parroquias MULTIPOLYGON       baja
#> 8                                       parroquias MULTIPOLYGON       alta
#> 9                                      localidades        POINT       <NA>
#> 10                          establecimientos_salud        POINT       <NA>
#> 11                             limite_naturalearth MULTIPOLYGON       <NA>
#> 12                              adm0_geoboundaries MULTIPOLYGON       <NA>
#> 13                              adm1_geoboundaries MULTIPOLYGON       <NA>
#> 14                              adm2_geoboundaries MULTIPOLYGON       <NA>
#> 15                                        vias_osm   LINESTRING       <NA>
#> 16                                        rios_osm   LINESTRING       <NA>
#> 17                                   edificios_osm MULTIPOLYGON       <NA>
#> 18                              puntos_interes_osm        POINT       <NA>
#> 19                            cobertura_worldcover       RASTER       baja
#> 20                            cobertura_worldcover       RASTER       alta
#> 21                                     clima_power       RASTER       <NA>
#> 22                              humedad_aire_power       RASTER       <NA>
#> 23                            precipitacion_chirps       RASTER       <NA>
#> 24      estaciones_hidrologicas_automaticas_inamhi        POINT       <NA>
#> 25   estaciones_hidrologicas_convencionales_inamhi        POINT       <NA>
#> 26    estaciones_meteorologicas_automaticas_inamhi        POINT       <NA>
#> 27 estaciones_meteorologicas_convencionales_inamhi        POINT       <NA>
#> 28                                  cuencas_mae_n5 MULTIPOLYGON       <NA>
#> 29                    susceptibilidad_inundaciones MULTIPOLYGON       <NA>
#>                                                fuente              version
#> 1                                              CONALI         datos-v0.3.0
#> 2                                              CONALI         datos-v0.3.0
#> 3                                              CONALI         datos-v0.3.0
#> 4                                              CONALI         datos-v0.3.0
#> 5                                              CONALI         datos-v0.3.0
#> 6                                              CONALI         datos-v0.3.0
#> 7                                              CONALI         datos-v0.3.0
#> 8                                              CONALI         datos-v0.3.0
#> 9                                       Natural Earth                5.1.2
#> 10                 Ministerio de Salud Pública (IEDG)              2026-07
#> 11                                      Natural Earth         1:50 000 000
#> 12                               geoBoundaries gbOpen         8ce2700661a2
#> 13                               geoBoundaries gbOpen         8ce2700661a2
#> 14                               geoBoundaries gbOpen         8ce2700661a2
#> 15                          OpenStreetMap / Geofabrik   extracto Geofabrik
#> 16                          OpenStreetMap / Geofabrik   extracto Geofabrik
#> 17                          OpenStreetMap / Geofabrik   extracto Geofabrik
#> 18                          OpenStreetMap / Geofabrik   extracto Geofabrik
#> 19                                     ESA WorldCover                 v200
#> 20                                     ESA WorldCover                 v200
#> 21                                         NASA POWER climatología mensual
#> 22                                         NASA POWER climatología mensual
#> 23           Climate Hazards Center, UC Santa Barbara        CHIRPS v3 sat
#> 24                                             INAMHI                 2017
#> 25                                             INAMHI                 2017
#> 26                                             INAMHI                 2017
#> 27                                             INAMHI                 2017
#> 28 Ministerio del Ambiente y Energía (réplica ArcGIS)  Pfafstetter nivel 5
#> 29        Ministerio de Agricultura y Ganadería (MAG)                 2024
#>    fecha_datos                                          licencia
#> 1   2026-07-17                                             CC BY
#> 2   2026-07-17                                             CC BY
#> 3   2026-07-17                                             CC BY
#> 4   2026-07-17                                             CC BY
#> 5   2026-07-17                                             CC BY
#> 6   2026-07-17                                             CC BY
#> 7   2026-07-17                                             CC BY
#> 8   2026-07-17                                             CC BY
#> 9         <NA>                                   Dominio público
#> 10        <NA>                                              <NA>
#> 11        <NA>                                   Dominio público
#> 12        2011                                           CC0 1.0
#> 13        2011                                           CC0 1.0
#> 14        2019                                     CC BY 3.0 IGO
#> 15        <NA>                                          ODbL 1.0
#> 16        <NA>                                          ODbL 1.0
#> 17        <NA>                                          ODbL 1.0
#> 18        <NA>                                          ODbL 1.0
#> 19        2021                                         CC BY 4.0
#> 20        2021                                         CC BY 4.0
#> 21        <NA>                                         CC BY 4.0
#> 22        <NA>                                         CC BY 4.0
#> 23        <NA>                                         CC BY 4.0
#> 24        2017                                              <NA>
#> 25        2017                                              <NA>
#> 26        2017                                              <NA>
#> 27        2017                                              <NA>
#> 28     2022-11                 Uso técnico con atribución al MAE
#> 29        2024 Creative Commons, uso no comercial (catálogo MAG)
#>                                                                                                               url
#> 1                                    https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial
#> 2                                    https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial
#> 3                                    https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial
#> 4                                    https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial
#> 5                                    https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial
#> 6                                    https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial
#> 7                                    https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial
#> 8                                    https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial
#> 9                           https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-populated-places/
#> 10                                                                   https://www.iedg.gob.ec/servicios/descargas/
#> 11                       https://www.naturalearthdata.com/downloads/50m-cultural-vectors/50m-admin-0-countries-2/
#> 12 https://github.com/wmgeolab/geoBoundaries/tree/8ce2700661a28ee944350e2b329bbabb58d2ff83/releaseData/gbOpen/ECU
#> 13 https://github.com/wmgeolab/geoBoundaries/tree/8ce2700661a28ee944350e2b329bbabb58d2ff83/releaseData/gbOpen/ECU
#> 14 https://github.com/wmgeolab/geoBoundaries/tree/8ce2700661a28ee944350e2b329bbabb58d2ff83/releaseData/gbOpen/ECU
#> 15                                                 https://download.geofabrik.de/south-america/ecuador/index.html
#> 16                                                 https://download.geofabrik.de/south-america/ecuador/index.html
#> 17                                                 https://download.geofabrik.de/south-america/ecuador/index.html
#> 18                                                 https://download.geofabrik.de/south-america/ecuador/index.html
#> 19                                                                      https://esa-worldcover.org/en/data-access
#> 20                                                                      https://esa-worldcover.org/en/data-access
#> 21                                            https://power.larc.nasa.gov/docs/services/api/temporal/climatology/
#> 22                                            https://power.larc.nasa.gov/docs/services/api/temporal/climatology/
#> 23                                                                          https://www.chc.ucsb.edu/data/chirps3
#> 24                                                   https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/
#> 25                                                   https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/
#> 26                                                   https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/
#> 27                                                   https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/
#> 28                                      https://www.arcgis.com/home/item.html?id=5c24bfc422e84d1aacc8c988a0a768b6
#> 29                   https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000
#>                          cobertura                             detalle_espacial
#> 1  Ecuador continental y Galápagos                       Geometría simplificada
#> 2  Ecuador continental y Galápagos                          Geometría detallada
#> 3  Ecuador continental y Galápagos                       Geometría simplificada
#> 4  Ecuador continental y Galápagos                          Geometría detallada
#> 5  Ecuador continental y Galápagos                       Geometría simplificada
#> 6  Ecuador continental y Galápagos                          Geometría detallada
#> 7  Ecuador continental y Galápagos                       Geometría simplificada
#> 8  Ecuador continental y Galápagos                          Geometría detallada
#> 9  Ecuador continental y Galápagos      Selección de localidades (1:10 000 000)
#> 10     Inventario nacional del MSP           Establecimientos georreferenciados
#> 11 Ecuador continental y Galápagos                                 1:50 000 000
#> 12 Ecuador continental y Galápagos                       Geometría simplificada
#> 13 Ecuador continental y Galápagos                       Geometría simplificada
#> 14 Ecuador continental y Galápagos                       Geometría simplificada
#> 15 Ecuador continental y Galápagos        Detalle variable según contribuciones
#> 16 Ecuador continental y Galápagos        Detalle variable según contribuciones
#> 17 Ecuador continental y Galápagos        Detalle variable según contribuciones
#> 18 Ecuador continental y Galápagos        Detalle variable según contribuciones
#> 19 Ecuador continental y Galápagos                 Cerca de 100 m, remuestreado
#> 20 Ecuador continental y Galápagos                                 10 m nativos
#> 21 Ecuador continental y Galápagos                           0,5 x 0,625 grados
#> 22 Ecuador continental y Galápagos                           0,5 x 0,625 grados
#> 23 Ecuador continental y Galápagos               0,05 grados, celdas terrestres
#> 24             Ecuador continental     Ubicaciones del inventario de estaciones
#> 25             Ecuador continental     Ubicaciones del inventario de estaciones
#> 26 Ecuador continental y Galápagos     Ubicaciones del inventario de estaciones
#> 27 Ecuador continental y Galápagos     Ubicaciones del inventario de estaciones
#> 28 Ecuador continental y Galápagos Pfafstetter nivel 5. Galápagos en una unidad
#> 29             Ecuador continental                                     1:25 000
#>          actualizacion                                   archivo
#> 1  edición del paquete                      geoecu_dpa_baja.gpkg
#> 2  edición del paquete                      geoecu_dpa_alta.gpkg
#> 3  edición del paquete                      geoecu_dpa_baja.gpkg
#> 4  edición del paquete                      geoecu_dpa_alta.gpkg
#> 5  edición del paquete                      geoecu_dpa_baja.gpkg
#> 6  edición del paquete                      geoecu_dpa_alta.gpkg
#> 7  edición del paquete                      geoecu_dpa_baja.gpkg
#> 8  edición del paquete                      geoecu_dpa_alta.gpkg
#> 9  edición del paquete                           localidades.csv
#> 10       archivo local  20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv
#> 11 edición del paquete              ne_50m_admin_0_countries.zip
#> 12 edición del paquete geoBoundaries-ECU-ADM0_simplified.geojson
#> 13 edición del paquete geoBoundaries-ECU-ADM1_simplified.geojson
#> 14 edición del paquete geoBoundaries-ECU-ADM2_simplified.geojson
#> 15 descarga a petición                    ecuador-latest.osm.pbf
#> 16 descarga a petición                    ecuador-latest.osm.pbf
#> 17 descarga a petición                    ecuador-latest.osm.pbf
#> 18 descarga a petición                    ecuador-latest.osm.pbf
#> 19 consulta de teselas               esa_worldcover_ecu_2021.tif
#> 20 consulta de teselas               esa_worldcover_ecu_2021.tif
#> 21 descarga a petición                                      <NA>
#> 22 descarga a petición                                      <NA>
#> 23 descarga a petición                                      <NA>
#> 24 edición del paquete                     red_est_hid_autom.zip
#> 25 edición del paquete              red_est-Hid_convencional.zip
#> 26 edición del paquete                         red_est_autom.zip
#> 27 edición del paquete                     red_est_convencio.zip
#> 28 descarga a petición                    cuencas_mae_n5.geojson
#> 29       archivo local shp_susceptibilidad_inundaciones_2024.zip
#>                                 md5             acceso disponible
#> 1  66e9f34f0f616ff8ee6e194f50072a31           descarga       TRUE
#> 2  59ddf5f007f4e6a73e70069a958bc08a           descarga       TRUE
#> 3  66e9f34f0f616ff8ee6e194f50072a31           descarga       TRUE
#> 4  59ddf5f007f4e6a73e70069a958bc08a           descarga       TRUE
#> 5  66e9f34f0f616ff8ee6e194f50072a31           descarga       TRUE
#> 6  59ddf5f007f4e6a73e70069a958bc08a           descarga       TRUE
#> 7  66e9f34f0f616ff8ee6e194f50072a31           descarga       TRUE
#> 8  59ddf5f007f4e6a73e70069a958bc08a           descarga       TRUE
#> 9                              <NA>           incluida       TRUE
#> 10                             <NA>      archivo local      FALSE
#> 11 a33f3bf62d90e1916ebc16fe38959165           descarga      FALSE
#> 12 12ea23ea72ce6bf6bceb50ffbf0fe734           descarga      FALSE
#> 13 e844f3e0dd4c7c8fb27ee7f6f6973073           descarga      FALSE
#> 14 3191e182eb85fc0e57f6db190ab7de12           descarga      FALSE
#> 15                             <NA>           descarga      FALSE
#> 16                             <NA>           descarga      FALSE
#> 17                             <NA>           descarga      FALSE
#> 18                             <NA>           descarga      FALSE
#> 19                             <NA>   teselas en línea      FALSE
#> 20                             <NA>   teselas en línea      FALSE
#> 21                             <NA>  servicio en línea      FALSE
#> 22                             <NA>  servicio en línea      FALSE
#> 23                             <NA> descarga por fecha      FALSE
#> 24 bcb72a72a78ac083cec29eb42c887eb0           descarga      FALSE
#> 25 02df1fedade19429689c590ef591407d           descarga      FALSE
#> 26 94144d3bfbb7ca2709ec38f95a9f7829           descarga      FALSE
#> 27 5bd9c790cab43923b8d54a92bc7f4357           descarga      FALSE
#> 28                             <NA>           descarga      FALSE
#> 29                             <NA>      archivo local      FALSE
#>             fecha_cache
#> 1  2026-12-15T16:44:26Z
#> 2  2026-12-15T16:44:27Z
#> 3  2026-12-15T16:44:26Z
#> 4  2026-12-15T16:44:27Z
#> 5  2026-12-15T16:44:26Z
#> 6  2026-12-15T16:44:27Z
#> 7  2026-12-15T16:44:26Z
#> 8  2026-12-15T16:44:27Z
#> 9                  <NA>
#> 10                 <NA>
#> 11                 <NA>
#> 12                 <NA>
#> 13                 <NA>
#> 14                 <NA>
#> 15                 <NA>
#> 16                 <NA>
#> 17                 <NA>
#> 18                 <NA>
#> 19                 <NA>
#> 20                 <NA>
#> 21                 <NA>
#> 22                 <NA>
#> 23                 <NA>
#> 24                 <NA>
#> 25                 <NA>
#> 26                 <NA>
#> 27                 <NA>
#> 28                 <NA>
#> 29                 <NA>
geoecu_leer("localidades", provincia = "Loja")
#> Simple feature collection with 2 features and 4 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -79.94999 ymin: -4.379592 xmax: -79.21001 ymax: -3.990003
#> Geodetic CRS:  WGS 84
#>           id nombre dpa_provin dpa_canton                    geometry
#> 1 1159139921 Macará         11       1108 POINT (-79.94999 -4.379592)
#> 2 1159148399   Loja         11       1101 POINT (-79.21001 -3.990003)
```
