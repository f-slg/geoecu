# geoecu

**Cartografía y análisis territorial del Ecuador en R.**

Lee los límites de CONALI como objetos `sf` y usa los códigos de la
División Político-Administrativa (DPA) para unirlos con indicadores de
población, salud o de tu propia tabla. Los datos cubren Ecuador
continental y Galápagos.

[Versiones](#alcance-de-las-versiones) ·
[Instalación](#instalaci%C3%B3n) · [Nota
técnica](#prueba-la-versi%C3%B3n-de-github-antes-de-cran) · [Primer
mapa](#primer-mapa-en-rstudio) · [Uniones
DPA](#consultas-y-uni%C3%B3n-con-datos-propios) · [Capas
temáticas](#cat%C3%A1logo-de-capas-y-modos-de-acceso) · [Cuencas y
precipitación](#cuencas-y-precipitaci%C3%B3n) ·
[Inundaciones](#cruce-nacional-de-inundaciones) ·
[QGIS](#recortar-capas-y-exportarlas-a-qgis) ·
[Galería](#galer%C3%ADa-de-mapas-y-c%C3%B3digo-reproducible) ·
[English](https://f-slg.github.io/geoecu/README.en.md)

![Ecuador por regiones naturales, cantones y parroquias, con Galápagos
en recuadros.](reference/figures/README-niveles.png)

Ecuador por regiones naturales, cantones y parroquias, con Galápagos en
recuadros.

## Alcance de las versiones

| Disponible en | Qué puedes hacer | Primer ejemplo |
|----|----|----|
| **CRAN 0.4.2** | Leer límites de CONALI como objetos `sf`, buscar y actualizar códigos DPA, unir indicadores y preparar mapas con Galápagos. | [Mapa de Loja](#primer-mapa-en-rstudio) |
| **CRAN 0.4.2 + pobecu 0.4.0** | Unir la población oficial y la superficie de la misma unidad territorial. | [Densidad en Cotopaxi](#unir-poblaci%C3%B3n-y-l%C3%ADmites-cantonales) |
| **GitHub 0.4.2.9000** | Consultar el catálogo, leer el límite nacional, filtrar parroquias, recortar capas temáticas, cruzar cuencas y resumir susceptibilidad a inundaciones. | [Capas y modos de acceso](#cat%C3%A1logo-de-capas-y-modos-de-acceso) |

Una capa vectorial se puede inspeccionar con
[`sf::st_geometry_type()`](https://r-spatial.github.io/sf/reference/st_geometry_type.html).
Los productos ráster requieren `terra` y se devuelven como `SpatRaster`.

## Instalación

En la consola de R o RStudio, instala la edición de CRAN para trabajar
con los límites, el catálogo DPA y las funciones de unión y cartografía.

``` r

install.packages("geoecu")
```

**Versión en desarrollo y capas temáticas**

La versión de desarrollo añade capas de hidrografía y clima, cobertura
del suelo, establecimientos de salud y análisis de susceptibilidad a
inundaciones.

``` r

install.packages("remotes")
remotes::install_github("f-slg/geoecu")

# Para leer rásteres
install.packages("terra")
```

La primera consulta de límites descarga el GeoPackage de la resolución
elegida, comprueba su huella y lo guarda en caché. Para usar archivos de
tu organización o trabajar sin conexión, configura su carpeta con
[`geoecu_usar_carpeta()`](https://f-slg.github.io/geoecu/reference/geoecu_usar_carpeta.md).
[GeoPackages de
CONALI](https://github.com/f-slg/geoecu/releases/tag/datos-v0.3.0)

**Instalar sf en Ubuntu o Debian**

Desde la terminal del sistema, puedes instalar el binario de `sf` con
`sudo apt install r-cran-sf`. La compilación de `sf` desde R requiere
las bibliotecas de desarrollo de GDAL, GEOS, PROJ y UDUNITS2.

## Prueba la versión de GitHub antes de CRAN

La nota técnica de `geoecu` 0.4.2.9000 muestra cómo cruzar la cuenca
H0371 con los límites cantonales y cómo unir las proyecciones de
`pobecu` a un mapa por código DPA. También ilustra el recorte de ríos,
la lluvia ponderada por área, los cruces de susceptibilidad y la
revisión de códigos MSP.

![Mapa de la delimitación preliminar de la cuenca H0371 superpuesta a
los límites de los cantones de Bolívar y Los
Ríos.](reference/figures/README-nota-tecnica.jpg)

[Leer la nota técnica de diez láminas
(PDF)](https://github.com/f-slg/geoecu/blob/main/difusion/geoecu-nota-tecnica.pdf)

## Primer mapa en RStudio

Lee los cantones de Loja por nombre y dibuja sus límites con R base.

``` r

library(geoecu)

loja <- read_cantones(provincia = "Loja")
plot(sf::st_geometry(loja), col = "#DCEAF2", border = "#153346",
     main = "Cantones de Loja")
```

| Nivel | Función | Código DPA |
|----|----|----|
| Provincia | [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_provin` |
| Cantón | [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_canton` |
| Parroquia | [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_parroq` |

Filtra por nombre o código. Usa `resolucion = "baja"` (3 MB) para mapas,
boletines y tableros, o `resolucion = "alta"` (39 MB) para análisis
espacial. Las geometrías se entregan en WGS84 (EPSG:4326) por defecto y
`area_km2` contiene la superficie calculada sobre el elipsoide con la
resolución alta.

### Reproduce la consulta de La Victoria

Este ejemplo usa
[`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md),
disponible en **GitHub 0.4.2.9000**. Con CRAN 0.4.2 puedes obtener la
misma geometría con
`read_parroquias(canton = "Pujilí", resolucion = "alta")` y filtrar por
`dpa_parroq == "050455"`.

El nombre de una parroquia puede repetirse. Delimita la búsqueda con el
cantón o consulta por código. Las dos consultas siguientes devuelven la
misma unidad.

``` r

library(geoecu)

victoria <- geoecu_leer("parroquias", canton = "Pujilí",
                        parroquia = "La Victoria", resolucion = "alta")
por_codigo <- geoecu_leer("parroquias", parroquia = "050455")
stopifnot(identical(victoria$dpa_parroq, por_codigo$dpa_parroq))

sf::st_drop_geometry(victoria)[c("dpa_parroq", "tipo", "area_km2")]
```

El código `050455` identifica la parroquia rural La Victoria, de **18,64
km²** en la capa de CONALI. El prefijo `05` corresponde a Cotopaxi y
`0504` a Pujilí. Conserva los códigos como texto. Para medir áreas de un
cruce de capas, trabaja con un CRS de igual área, como EPSG:6933. Para
medir en metros en un área de estudio, elige un CRS proyectado adecuado
a su ubicación.

## Consultas y unión con datos propios

[`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md)
enlaza la tabla de indicadores por código DPA y conserva los cantones
sin observaciones. Este ejemplo usa cifras ficticias.

``` r

indicadores <- data.frame(
  codigo = c("1101", "1102", "1110"),
  eventos = c(12, 4, 7)
)

mapa <- geoecu_unir(indicadores, codigo = "codigo", nivel = "canton",
                    provincia = "Loja")
plot(mapa["eventos"], main = "Loja | Datos de demostración")
```

Usa
[`buscar_dpa()`](https://f-slg.github.io/geoecu/reference/buscar_dpa.md)
para localizar un código y
[`formatear_codigo()`](https://f-slg.github.io/geoecu/reference/formatear_codigo.md)
para recuperar los ceros iniciales.
[`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md)
y `dpa_equivalencias` ayudan a armonizar unidades de versiones
anteriores. [Guía de uso y ejemplos de
unión](https://f-slg.github.io/geoecu/articles/guia.html)

### Unir población y límites cantonales

Cotopaxi ofrece un ejemplo con los siete cantones de la provincia. Toma
solo el código y la variable de análisis para conservar los atributos de
la capa administrativa. El ejemplo requiere `pobecu` 0.4.0 o posterior.

``` r

library(geoecu)

p <- pobecu::poblacion("canton", provincia = "Cotopaxi", anio = 2026)
mapa <- geoecu_unir(p[c("dpa_canton", "poblacion")],
                    codigo = "dpa_canton", nivel = "canton",
                    provincia = "Cotopaxi")
sf::st_drop_geometry(mapa)[c("dpa_canton", "canton", "poblacion")]
plot(mapa["poblacion"], main = "Cotopaxi | Proyección de población 2026")
```

Pujilí (`0504`) tiene **68.149 habitantes proyectados** en 2026. Para
calcular densidad, `pob_mapa()` agrupa las geometrías de CONALI 2026 en
unidades del Censo 2022 cuando corresponde y divide la población por
`area_km2`. La superficie es la del cantón completo.

``` r

densidad <- pobecu::pob_mapa("canton", provincia = "Cotopaxi", anio = 2026,
                            resolucion = "alta", crs = 32717)
sf::st_drop_geometry(densidad)[c("dpa_canton", "canton", "poblacion",
                                "area_km2", "densidad")]
```

![Mapa y barras de densidad de los siete cantones de Cotopaxi en 2026,
en habitantes por km². Los códigos de dos dígitos del mapa son los
sufijos de cada DPA
cantonal.](reference/figures/README-densidad-cotopaxi.png)

Mapa y barras de densidad de los siete cantones de Cotopaxi en 2026, en
habitantes por km². Los códigos de dos dígitos del mapa son los sufijos
de cada DPA cantonal.

Para calcular tasas con eventos registrados bajo la DPA de CONALI 2026,
homologa primero los códigos al Censo 2022, suma los eventos por unidad
y año, y después incorpora el denominador. Por ejemplo, Borbón (`0809`)
se agrega a Eloy Alfaro (`0802`) para usar el denominador censal de este
último. [Ejemplo de
homologación](https://github.com/f-slg/pobecu#9-c%C3%B3digos-territoriales-y-mapas-con-geoecu)
· [Densidad en los tres
niveles](https://f-slg.github.io/geoecu/EJEMPLOS.html#6-densidad-poblacional-provincias-cantones-y-parroquias)
· [Código de la
figura](https://github.com/f-slg/geoecu/blob/main/data-raw/22_figura_densidad_cotopaxi.R)

## Catálogo de capas y modos de acceso

En la versión de desarrollo,
[`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
muestra la fuente, su fecha, la cobertura y la disponibilidad local sin
iniciar descargas.

| Capa | Acceso habitual | Escala o alcance |
|----|----|----|
| Límites CONALI | Descarga inicial y caché. También admite GeoPackages locales. | DPA de julio de 2026, en resolución baja o alta. |
| Natural Earth y geoBoundaries | La selección `localidades` está incluida. Otras capas son referencias externas. | Contexto para mapas generales. |
| Cuencas MAE, estaciones INAMHI y OSM | Fuentes externas. Consulta el catálogo y usa `archivo` para fijar una copia local. | Las estaciones son un inventario de 2017. Para OSM, anota la fecha del extracto PBF. |
| NASA POWER, CHIRPS y WorldCover | Productos externos. Instala `terra` para trabajar con sus rásteres. | Climatología mensual, lluvia diaria estimada y cobertura del suelo de 2021, respectivamente. |
| Establecimientos MSP y susceptibilidad MAG | Proporciona el CSV del MSP y el ZIP o equivalente del MAG. | El mapa MAG cubre Ecuador continental a escala 1:25.000. |

``` r

geoecu_capas()
localidades <- geoecu_leer("localidades", provincia = "Loja")
```

`archivo` reutiliza un insumo local y `recortar = TRUE` ajusta las capas
vectoriales temáticas al límite CONALI. Con establecimientos del MSP, el
filtro por defecto usa el DPA publicado. `recortar = TRUE` selecciona
por coordenadas y conserva los códigos del inventario. [Catálogo y
licencias de las
fuentes](https://f-slg.github.io/geoecu/articles/datos.html)

### Elegir fuente, acceso y escala

``` r

capas <- geoecu_capas()
subset(capas, capa %in% c("cuencas_mae_n5", "precipitacion_chirps",
                          "susceptibilidad_inundaciones"),
       select = c(capa, fuente, fecha_datos, cobertura, detalle_espacial,
                  acceso, disponible))
```

| Necesidad | Fuente | Cómo preparar la consulta |
|----|----|----|
| Delimitar unidades de análisis | Límites CONALI, edición del 17 de julio de 2026 | Usa la resolución alta para medir intersecciones. |
| Contexto vial e hidrográfico | OpenStreetMap, extracto de Geofabrik | Filtra por DPA y usa `recortar = TRUE` para medir solo la geometría dentro del límite. |
| Cuencas y estaciones | MAE nivel 5 (2022) e INAMHI (2017) | Usa la unidad hidrográfica para análisis territoriales y el inventario para ubicar estaciones. |
| Series de clima | NASA POWER y CHIRPS v3 sat | Distingue climatología mensual de lluvia diaria estimada. Especifica fecha y producto cuando uses CHIRPS. |
| Cobertura del suelo | ESA WorldCover 2021 | Selecciona un territorio para el producto de 10 m. |
| Susceptibilidad y servicios | MAG 2024 y MSP 2026 | Proporciona el ZIP del MAG y el CSV del MSP. Revisa por separado los registros sin cobertura. |

## Cuencas y precipitación

### Medir cuánto de una cuenca queda en cada cantón

**GitHub 0.4.2.9000.** El primer bloque puede descargar la capa de
cuencas MAE. El resultado del piloto H0371 requiere su GeoPackage
específico.

[`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md)
recibe polígonos `sf` con CRS definido e identificadores únicos.
Devuelve el área de la intersección, el área total de la cuenca y su
porcentaje por código DPA. El siguiente bloque usa las unidades del MAE
que intersectan Los Ríos y cruza sus polígonos completos.

``` r

library(geoecu)

cuencas <- geoecu_leer("cuencas_mae_n5", provincia = "Los Ríos")
cruces <- geoecu_cruzar_cuencas(cuencas, codigo = "FID", nivel = "canton")
head(cruces[c("id_cuenca", "codigo_dpa", "territorio",
              "superficie_interseccion_km2", "porcentaje_cuenca")])
```

En el piloto **H0371, San Pablo en Palmar**, la delimitación preliminar
abarca **1.206,3 km²** en 2 provincias, 5 cantones y 13 parroquias. El
**65,65 %** de esa superficie corresponde a Bolívar y el **34,35 %** a
Los Ríos. Para obtener la tabla exacta del piloto, usa su GeoPackage
generado por el flujo y la columna `estacion` como identificador.
[Delimitación e insumos del
piloto](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)

Ver el mapa de cuencas y el cruce cantonal

![Cuencas y estaciones hidrológicas de Ecuador. Barras de superficie de
la cuenca H0371 por cantón.](reference/figures/README-hidrografia.png)

### Estimar la lluvia media sobre una cuenca

**GitHub 0.4.2.9000 + terra.** Ejecuta el código desde la raíz del
repositorio. Este ejemplo usa el GeoPackage preliminar del piloto y
CHIRPS v3 sat preliminar del **5 de diciembre de 2026**. Descarga o
genera ambos insumos siguiendo el enlace anterior.
`terra::extract(exact = TRUE)` calcula la fracción de cada celda que cae
en el polígono. Se multiplica esa fracción por el área de la celda para
ponderar la lluvia.

``` r

library(geoecu)

cuenca <- sf::st_read("data-raw/build/piloto-h0371/h0371_cuenca_preliminar.gpkg",
                     layer = "cuenca", quiet = TRUE)
archivo <- file.path("data-raw/insumos/piloto-h0371/chirps-diario-prelim",
                     "chirps-v3.0.prelim.2026.12.05.tif")
lluvia <- geoecu_leer("precipitacion_chirps", archivo = archivo,
                      fecha = "2026-12-05", preliminar = TRUE)
zona <- terra::project(terra::vect(cuenca), terra::crs(lluvia))
lluvia <- terra::crop(lluvia, zona, snap = "out")
area <- terra::cellSize(lluvia, unit = "km")
names(area) <- "km2"
celdas <- terra::extract(c(lluvia, area), zona, exact = TRUE)

peso <- celdas$km2 * celdas$fraction
valida <- is.finite(celdas$precipitacion_mm) & is.finite(peso)
c(lluvia_media_mm = weighted.mean(celdas$precipitacion_mm[valida], peso[valida]),
  fraccion_con_datos = sum(peso[valida]) / sum(peso, na.rm = TRUE))
```

El resultado es **50,59 mm estimados**, con datos en toda la superficie
de la cuenca preliminar para ese día. La cuadrícula de **0,05 grados**
representa estimación diaria. Usa registros de estaciones y productos
subdiarios cuando necesites estudiar la respuesta a crecidas rápidas.
[Producto CHIRPS v3](https://www.chc.ucsb.edu/data/chirps3)

## Cruce nacional de inundaciones

El flujo del repositorio cruza la susceptibilidad del MAG (2024) con el
inventario del MSP y la red vial estatal del MIT (2026). Genera tablas
para R y capas para QGIS por provincia, cantón, parroquia y cuenca.

En el corte del **12 de diciembre de 2026**, la clase alta intersectó
**32 establecimientos fijos**, **8 ubicaciones de unidades móviles** y
**454,78 km de vías estatales**. La asignación territorial usa las
coordenadas y los límites CONALI. Para 840 de las 2.671 ubicaciones, la
parroquia espacial difería de la registrada por el MSP. La salida
conserva ambos códigos.

[Metodología, cobertura e insumos del
cruce](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)
· [Ejemplo en R para resumir áreas por
territorio](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#susceptibilidad-a-inundaciones-por-territorio)

### Resumir superficies con el mapa del MAG

**GitHub 0.4.2.9000 + archivo MAG local.** El mapa de susceptibilidad
del MAG (2024, escala 1:25.000) cubre Ecuador continental. Coloca el ZIP
oficial en la ruta que indiques y selecciona el territorio. La función
devuelve superficies y porcentajes por clase. Consulta las categorías
sin cobertura antes de comparar territorios.

``` r

library(geoecu)

mag <- "ruta/al/shp_susceptibilidad_inundaciones_2024.zip"
superficies <- geoecu_resumir_inundaciones(archivo = mag,
                                           provincia = "Los Ríos",
                                           canton = "Montalvo",
                                           nivel = "canton")
head(superficies)
```

La intersección con el inventario del MSP mide localizaciones y la
intersección con la red del MIT mide longitud de segmentos estatales. La
clase alta es una categoría de susceptibilidad cartográfica. Para
estimar extensión o profundidad durante un evento se requieren modelos y
observaciones del evento. En el flujo nacional, conserva el código
publicado por el MSP y el derivado de las coordenadas para poder revisar
registros que difieren. [Mapa oficial del
MAG](https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000)
· [Resultados y archivos del
cruce](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

Ver los cruces por provincia

![Cantidad de establecimientos fijos y kilómetros de vías estatales que
intersectan la clase alta, por
provincia.](reference/figures/README-exposicion.png)

## Recortar capas y exportarlas a QGIS

**GitHub 0.4.2.9000 + extracto OSM local.** El ejemplo usa los límites
de Montalvo y los ríos de OpenStreetMap. `archivo` permite usar el PBF
ecuatoriano de Geofabrik que ya descargaste. Ambas capas se escriben con
el mismo CRS proyectado (EPSG:32717).

``` r

library(geoecu)

parroquias <- read_parroquias(canton = "Montalvo", resolucion = "alta",
                              crs = 32717)
rios <- geoecu_leer("rios_osm", canton = "Montalvo", recortar = TRUE,
                     crs = 32717, archivo = "ruta/al/ecuador-latest.osm.pbf")

archivo <- "montalvo.gpkg"
sf::st_write(parroquias, archivo, layer = "parroquias", delete_layer = TRUE)
sf::st_write(rios, archivo, layer = "rios", delete_layer = TRUE)
sf::st_layers(archivo)$name
```

El GeoPackage contiene **dos capas**. Ábrelo en QGIS con el
administrador de fuentes vectoriales. La nota muestra **172,65 km** de
líneas hidrográficas cartografiadas después del recorte, calculadas con
`sum(sf::st_length(rios))` y convertidas a kilómetros. La cifra depende
del extracto y del detalle de OpenStreetMap. [Extracto de
Geofabrik](https://download.geofabrik.de/south-america/ecuador.html) ·
[Registro de insumos de las
figuras](https://f-slg.github.io/geoecu/data-raw/insumos-galeria.csv)

## Galería de mapas y código reproducible

| Colección | Qué puedes reproducir |
|----|----|
| [Mapas administrativos](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#galer%C3%ADa-de-mapas-y-c%C3%B3digo-reproducible) | Seis ejemplos completos en R, desde los límites provinciales hasta densidad poblacional con `pobecu`. |
| [Capas y análisis temáticos](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#galer%C3%ADa-de-capas-y-an%C3%A1lisis-tem%C3%A1ticos) | Diez figuras de hidrografía, clima, OpenStreetMap, cobertura del suelo e inundaciones. |
| [Casos de uso](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#casos-de-uso-paso-a-paso) | Inventario MSP, lluvia promedio en una cuenca y exportación de capas a QGIS. |
| [Galería web](https://f-slg.github.io/geoecu/articles/galeria.html) | Mapas y ejemplos con las capas del paquete. |

Desde la raíz del repositorio, con la versión de desarrollo instalada y
los insumos preparados, puedes comprobar sus huellas antes de generar
una figura.

``` sh
Rscript data-raw/21_figuras_tematicas.R clima --salida=mis_mapas --verificar-insumos
```

[Registro de
insumos](https://github.com/f-slg/geoecu/blob/main/data-raw/insumos-galeria.csv)
· [Instrucciones para reproducir las
figuras](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#reproducir-los-mismos-mapas-en-r)

## Datos

Los límites provienen de la Organización Territorial del Estado de
CONALI, edición del **17 de julio de 2026**. La cobertura incluye **24
provincias, 223 cantones y 1.048 unidades parroquiales**, además de las
zonas en estudio. Las parroquias urbanas forman parte de su cabecera
cantonal. Los tres niveles encajan entre sí.

[`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md)
prepara un recuadro cartográfico. Usa las geometrías originales para
medir superficies, distancias e intersecciones. [Fuente
CONALI](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial)
· [Preparación de los
datos](https://f-slg.github.io/geoecu/articles/datos.html)

## Cómo citar

Usa `citation("geoecu")` e indica la versión que usaste con
`packageVersion("geoecu")`. Atribuye también cada fuente cartográfica.
[Referencia en CRAN](https://doi.org/10.32614/CRAN.package.geoecu) ·
[Referencia y atribución en
BibTeX](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#c%C3%B3mo-citar)

## Contribuir

[Preguntas de
uso](https://github.com/f-slg/geoecu/discussions/categories/q-a) ·
[Errores y
propuestas](https://github.com/f-slg/geoecu/issues/new/choose) · [Guía
de
contribución](https://github.com/f-slg/geoecu/blob/main/.github/CONTRIBUTING.md)
· [Código de
conducta](https://github.com/f-slg/geoecu/blob/main/.github/CODE_OF_CONDUCT.md)

## Licencia

El código usa la licencia MIT y los límites de CONALI se publican bajo
CC BY. Las capas temáticas conservan las licencias de sus fuentes.
[Licencia del
paquete](https://github.com/f-slg/geoecu/blob/main/LICENSE.md) ·
[Atribuciones y licencias de los
datos](https://github.com/f-slg/geoecu/blob/main/inst/COPYRIGHTS)
