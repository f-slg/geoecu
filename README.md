# geoecu <img src="man/figures/logo.png" align="right" width="115" alt="Logotipo de geoecu" />

**Cartografía y análisis territorial del Ecuador en R.**

<!-- badges: start -->
[![Versión en CRAN](https://www.r-pkg.org/badges/version/geoecu)](https://CRAN.R-project.org/package=geoecu)
[![R CMD check](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml)
[![DOI](https://img.shields.io/badge/DOI-10.32614%2FCRAN.package.geoecu-0F2233.svg)](https://doi.org/10.32614/CRAN.package.geoecu)
<!-- badges: end -->

Lee los límites de CONALI como objetos `sf` y usa los códigos de la División
Político-Administrativa (DPA) para unirlos con indicadores de población, salud
o de tu propia tabla. Los datos cubren Ecuador continental y Galápagos.

[Versiones](#alcance-de-las-versiones) · [Instalación](#instalación) ·
[Nota técnica](#prueba-la-versión-de-github-antes-de-cran) · [Primer mapa](#primer-mapa-en-rstudio) ·
[Uniones DPA](#consultas-y-unión-con-datos-propios) · [Capas temáticas](#catálogo-de-capas-y-modos-de-acceso) ·
[Cuencas y precipitación](#cuencas-y-precipitación) · [Inundaciones](#cruce-nacional-de-inundaciones) ·
[QGIS](#recortar-capas-y-exportarlas-a-qgis) · [Galería](#galería-de-mapas-y-código-reproducible) ·
[English](README.en.md)

![Ecuador por regiones naturales, cantones y parroquias, con Galápagos en recuadros.](man/figures/README-niveles.png)

## Alcance de las versiones

**La candidata 0.5.0-rc1** está disponible para pruebas en GitHub.
R muestra `0.4.99.1` para que la versión final `0.5.0` se reconozca como
una actualización. La versión estable en CRAN es `0.4.2`.

| Disponible en | Qué puedes hacer | Primer ejemplo |
| --- | --- | --- |
| **CRAN 0.4.2** | Leer límites de CONALI como objetos `sf`, buscar y actualizar códigos DPA, unir indicadores y preparar mapas con Galápagos. | [Mapa de Loja](#primer-mapa-en-rstudio) |
| **CRAN 0.4.2 + pobecu 0.4.0** | Unir la población oficial y la superficie de la misma unidad territorial. | [Densidad en Cotopaxi](#unir-población-y-límites-cantonales) |
| **GitHub 0.5.0-rc1** | Consultar el catálogo, leer el límite nacional, filtrar parroquias, recortar capas temáticas, medir lluvia y cobertura por cuenca y resumir susceptibilidad a inundaciones. | [Capas y modos de acceso](#catálogo-de-capas-y-modos-de-acceso) |

Una capa vectorial se puede inspeccionar con `sf::st_geometry_type()`. Los
productos ráster requieren `terra` y se devuelven como `SpatRaster`.

## Instalación

En la consola de R o RStudio, instala la edición de CRAN para trabajar con los
límites, el catálogo DPA y las funciones de unión y cartografía.

```r
install.packages("geoecu")
```

<details>
<summary><strong>Probar la candidata y sus capas temáticas</strong></summary>

La versión de desarrollo añade capas de hidrografía y clima, cobertura del
suelo, establecimientos de salud y análisis de susceptibilidad a inundaciones.

```r
install.packages("remotes")
remotes::install_github("f-slg/geoecu", ref = "v0.5.0-rc1")

# Para leer rásteres
install.packages("terra")
```

</details>

La primera consulta de límites descarga el GeoPackage de la resolución
elegida, comprueba su huella y lo guarda en caché. Para usar archivos de tu
organización o trabajar sin conexión, configura su carpeta con
`geoecu_usar_carpeta()`. [GeoPackages de CONALI](https://github.com/f-slg/geoecu/releases/tag/datos-v0.3.0)

<details>
<summary><strong>Instalar sf en Ubuntu o Debian</strong></summary>

Desde la terminal del sistema, puedes instalar el binario de `sf` con
`sudo apt install r-cran-sf`. La compilación de `sf` desde R requiere las
bibliotecas de desarrollo de GDAL, GEOS, PROJ y UDUNITS2.

</details>

## Primer mapa en RStudio

Lee los cantones de Loja por nombre y dibuja sus límites con R base.

```r
library(geoecu)

loja <- read_cantones(provincia = "Loja")
plot(sf::st_geometry(loja), col = "#DCEAF2", border = "#153346",
     main = "Cantones de Loja")
```

| Nivel | Función | Código DPA |
| --- | --- | --- |
| Provincia | `read_provincias()` | `dpa_provin` |
| Cantón | `read_cantones()` | `dpa_canton` |
| Parroquia | `read_parroquias()` | `dpa_parroq` |

Las capas nacionales representan 24 provincias, 223 cantones y 1.048
unidades parroquiales. Al incluir una, dos y tres zonas en estudio, los
lectores devuelven **25, 225 y 1.051 filas** respectivamente. Conserva esas
geometrías para un mapa continuo. Para contar unidades administrativas
usa `subset(capa, tipo != "zona en estudio")`. Un indicador ausente se
mantiene como `NA`.

Filtra por nombre o código. Usa `resolucion = "baja"` (3 MB) para mapas,
boletines y tableros, o `resolucion = "alta"` (39 MB) para análisis espacial.
Las geometrías se entregan en WGS84 (EPSG:4326) por defecto y `area_km2`
contiene la superficie calculada sobre el elipsoide con la resolución alta.

### Reproduce la consulta de La Victoria

Este ejemplo usa `geoecu_leer()`, disponible en **GitHub 0.5.0-rc1**.
Con CRAN 0.4.2 puedes obtener la misma geometría con
`read_parroquias(canton = "Pujilí", resolucion = "alta")` y filtrar por
`dpa_parroq == "050455"`.

El nombre de una parroquia puede repetirse. Delimita la búsqueda con el cantón
o consulta por código. Las dos consultas siguientes devuelven la misma unidad.

```r
library(geoecu)

victoria <- geoecu_leer("parroquias", canton = "Pujilí",
                        parroquia = "La Victoria", resolucion = "alta")
por_codigo <- geoecu_leer("parroquias", parroquia = "050455", resolucion = "alta")
stopifnot(nrow(victoria) == 1L, identical(victoria, por_codigo))

sf::st_drop_geometry(victoria)[c("dpa_parroq", "tipo", "area_km2")]
```

El código `050455` identifica la parroquia rural La Victoria, de **18,64 km²**
en la capa de CONALI. El prefijo `05` corresponde a Cotopaxi y `0504` a
Pujilí. Conserva los códigos como texto. Para medir áreas de un cruce de
capas, trabaja con un CRS de igual área, como EPSG:6933. Para medir en metros
en un área de estudio, elige un CRS proyectado adecuado a su ubicación.

## Consultas y unión con datos propios

`geoecu_unir()` enlaza la tabla de indicadores por código DPA y conserva los
cantones sin observaciones. Este ejemplo usa cifras ficticias.

```r
library(geoecu)

indicadores <- data.frame(
  codigo = c("1101", "1102", "1110"),
  eventos = c(12, 4, 7)
)

mapa <- geoecu_unir(indicadores, codigo = "codigo", nivel = "canton",
                    provincia = "Loja")
plot(mapa["eventos"], main = "Loja | Datos de demostración")
```

Usa `buscar_dpa()` para localizar un código y `formatear_codigo()` para
recuperar los ceros iniciales. `actualizar_codigo()` y
`dpa_equivalencias` ayudan a armonizar unidades de versiones anteriores.
[Guía de uso y ejemplos de unión](https://f-slg.github.io/geoecu/articles/guia.html)

### Unir población y límites cantonales

Instala `pobecu` con `install.packages("pobecu")`. Para mapear la población del INEC y calcular densidades usa `pobecu::pob_mapa()`. La función
agrupa los polígonos de CONALI 2026 en unidades del Censo 2022 antes de
dividir por la superficie. Un código DPA puede conservarse aunque cambien
los límites. Usa `geoecu_unir()` con indicadores ya referidos a la
cartografía de CONALI.

```r
# Paquetes de CRAN geoecu 0.4.2 y pobecu 0.4.0
densidad <- pobecu::pob_mapa("canton", provincia = "Cotopaxi", anio = 2026,
                            resolucion = "alta", crs = 32717)
stopifnot(nrow(densidad) == 7L, !anyNA(densidad$densidad))
sf::st_drop_geometry(densidad)[c("dpa_canton", "canton", "poblacion",
                                "area_km2", "densidad")]
plot(densidad["densidad"], main = "Cotopaxi | Habitantes por km², 2026")
```

Pujilí (`0504`) tiene **68.149 habitantes proyectados** sobre 1.328,49 km²,
equivalentes a **51,3 habitantes por km²**. La figura usa las superficies
de la cartografía de alta resolución.

![Mapa y barras de densidad de los siete cantones de Cotopaxi en 2026, en habitantes por km². Los códigos de dos dígitos del mapa son los sufijos de cada DPA cantonal.](man/figures/README-densidad-cotopaxi.png)

### Una tasa para Eloy Alfaro con Borbón

En 2026 los 52.520 habitantes proyectados para el cantón censal `0802`
corresponden a 4.477,30 km², incluida la superficie de Borbón. La densidad
es 11,73 hab./km². Usar solo el polígono actual de `0802` daría 112,94.
Para el Censo 2022, Sevilla Don Bosco (`1413`) también se integra en
Morona (`1401`). Si agrupas polígonos manualmente, hazlo antes de filtrar.

Este ejemplo usa **casos ficticios de 2025** con un conteo por cantón de
origen y año. Si falta un conteo, la tasa conjunta se mantiene como `NA`.

```r
eventos <- data.frame(dpa_canton = c("0809", "0802"), anio = 2025,
                      casos = c(8, 17))
stopifnot(!anyNA(eventos[c("dpa_canton", "anio")]),
          !anyDuplicated(eventos[c("dpa_canton", "anio")]))
eventos$dpa_canton <- pobecu::homologar_canton(eventos$dpa_canton)
stopifnot(!anyNA(eventos$dpa_canton))
agrupados <- aggregate(casos ~ dpa_canton + anio, eventos,
                       FUN = sum, na.action = na.pass)
tasas <- pobecu::pob_tasa(agrupados, "casos", por = 100000)
tasas
```

Borbón (`0809`) y Eloy Alfaro (`0802`) aportan 25 casos sobre 52.040
habitantes, una tasa de **48,04 por 100.000** en 2025.
[Ejemplo de homologación](https://github.com/f-slg/pobecu#códigos-territoriales-y-mapas-con-geoecu) ·
[Densidad en los tres niveles](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#6-densidad-poblacional-provincias-cantones-y-parroquias) ·
[Código de la figura](https://github.com/f-slg/geoecu/blob/main/data-raw/22_figura_densidad_cotopaxi.R)

## Prueba la versión de GitHub antes de CRAN

La nota técnica de `geoecu` 0.4.2.9000 muestra cómo cruzar la cuenca
H0371 con los límites cantonales y cómo unir las proyecciones de `pobecu`
a un mapa por código DPA. También ilustra el recorte de ríos, la lluvia
ponderada por área, los cruces de susceptibilidad y la revisión de códigos MSP.

<img src="man/figures/README-nota-tecnica.jpg" width="100%" alt="Mapa de la delimitación preliminar de la cuenca H0371 superpuesta a los límites de los cantones de Bolívar y Los Ríos." />

[Leer la nota técnica de diez láminas (PDF)](https://github.com/f-slg/geoecu/blob/main/difusion/geoecu-nota-tecnica.pdf)

## Catálogo de capas y modos de acceso

En la versión de desarrollo, `geoecu_capas()` muestra la fuente, su fecha,
la cobertura y la disponibilidad local sin iniciar descargas.

| Capa | Acceso habitual | Escala o alcance |
| --- | --- | --- |
| Límites CONALI | Descarga inicial y caché. También admite GeoPackages locales. | DPA de julio de 2026, en resolución baja o alta. |
| Natural Earth y geoBoundaries | La selección `localidades` está incluida. Otras capas son referencias externas. | Contexto para mapas generales. |
| Cuencas MAE, estaciones INAMHI y OSM | Fuentes externas. Consulta el catálogo y usa `archivo` para fijar una copia local. | Las estaciones son un inventario de 2017. Para OSM, anota la fecha del extracto PBF. |
| NASA POWER, CHIRPS y WorldCover | Productos externos. Instala `terra` para trabajar con sus rásteres. | Climatología mensual, lluvia diaria estimada y cobertura del suelo de 2021, respectivamente. |
| Establecimientos MSP y susceptibilidad MAG | Proporciona el CSV del MSP y el ZIP o equivalente del MAG. | El mapa MAG cubre Ecuador continental a escala 1:25.000. |

```r
geoecu_capas()
localidades <- geoecu_leer("localidades", provincia = "Loja")
```

`archivo` reutiliza un insumo local y `recortar = TRUE` ajusta las capas
vectoriales temáticas al límite CONALI. Con establecimientos del MSP, el filtro
por defecto usa el DPA publicado. `recortar = TRUE` selecciona por coordenadas
y conserva los códigos del inventario. [Catálogo y licencias de las fuentes](https://f-slg.github.io/geoecu/articles/datos.html)

### Elegir fuente, acceso y escala

```r
capas <- geoecu_capas()
subset(capas, capa %in% c("cuencas_mae_n5", "precipitacion_chirps",
                          "susceptibilidad_inundaciones"),
       select = c(capa, fuente, fecha_datos, cobertura, detalle_espacial,
                  acceso, disponible))
```

| Necesidad | Fuente | Cómo preparar la consulta |
| --- | --- | --- |
| Delimitar unidades de análisis | Límites CONALI, edición del 17 de julio de 2026 | Usa la resolución alta para medir intersecciones. |
| Contexto vial e hidrográfico | OpenStreetMap, extracto de Geofabrik | Filtra por DPA y usa `recortar = TRUE` para medir solo la geometría dentro del límite. |
| Cuencas y estaciones | MAE nivel 5 (2022) e INAMHI (2017) | Usa la unidad hidrográfica para análisis territoriales y el inventario para ubicar estaciones. |
| Series de clima | NASA POWER y CHIRPS v3 sat | Distingue climatología mensual de lluvia diaria estimada. Especifica fecha y producto cuando uses CHIRPS. |
| Cobertura del suelo | ESA WorldCover 2021 | Selecciona un territorio para el producto de 10 m. |
| Susceptibilidad y servicios | MAG 2024 y MSP 2026 | Proporciona el ZIP del MAG y el CSV del MSP. Revisa por separado los registros sin cobertura. |

## Cuencas y precipitación

### Medir cuánto de una cuenca queda en cada cantón

**GitHub 0.5.0-rc1.** El primer bloque puede descargar la capa de cuencas
MAE. El resultado del piloto H0371 requiere su GeoPackage específico.

`geoecu_cruzar_cuencas()` recibe polígonos `sf` con CRS definido e
identificadores únicos. Devuelve el área de la intersección, el área total
de la cuenca y su porcentaje por código DPA. El siguiente bloque usa las
unidades del MAE que intersectan Los Ríos y cruza sus polígonos completos.

```r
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
[Delimitación e insumos del piloto](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)

<details>
<summary>Ver el mapa de cuencas y el cruce cantonal</summary>

<img src="man/figures/README-hidrografia.png" width="100%" alt="Cuencas y estaciones hidrológicas de Ecuador. Barras de superficie de la cuenca H0371 por cantón." />

</details>

### Estimar la lluvia media sobre una cuenca

**GitHub 0.5.0-rc1 + terra.** Ejecuta el código desde la raíz del repositorio.
Este ejemplo usa el GeoPackage preliminar del piloto y CHIRPS v3 sat
preliminar del **5 de diciembre de 2026**. Descarga o genera ambos
insumos siguiendo el enlace anterior. `terra::extract(exact = TRUE)`
calcula la fracción de cada celda que cae en el polígono. Se multiplica
esa fracción por el área de la celda para ponderar la lluvia.

```r
library(geoecu)

cuenca <- sf::st_read("data-raw/build/piloto-h0371/h0371_cuenca_preliminar.gpkg",
                     layer = "cuenca", quiet = TRUE)
archivo <- file.path("data-raw/insumos/piloto-h0371/chirps-diario-prelim",
                     "chirps-v3.0.prelim.2026.12.05.tif")
lluvia <- geoecu_leer("precipitacion_chirps", archivo = archivo,
                      fecha = "2026-12-05", preliminar = TRUE)
geoecu_resumir_precipitacion(lluvia, cuenca)
```

El lector contrasta la fecha y el producto con los nombres estándar de
CHIRPS. `fraccion_con_datos` divide el área con valores válidos por la
**superficie completa de la cuenca**, incluso si parte queda fuera del
ráster. Con cobertura parcial, la media describe solo el área observada.
Sin datos, la media es `NA`.

El resultado es **50,59 mm estimados**, con datos en toda la superficie
de la cuenca preliminar para ese día. La cuadrícula de **0,05 grados**
representa estimación diaria. Usa registros de estaciones y productos
subdiarios cuando necesites estudiar la respuesta a crecidas rápidas.
[Producto CHIRPS v3](https://www.chc.ucsb.edu/data/chirps3)

## Cruce nacional de inundaciones

El flujo del repositorio cruza la susceptibilidad del MAG (2024) con el
inventario del MSP y la red vial estatal del MIT (2026). Genera tablas para R y
capas para QGIS por provincia, cantón, parroquia y cuenca.

En el corte del **12 de diciembre de 2026**, la clase alta intersectó **32
establecimientos fijos**, **8 ubicaciones de unidades móviles** y **454,78 km
de vías estatales**. La asignación territorial usa las coordenadas y los
límites CONALI. Para 840 de las 2.671 ubicaciones, la parroquia espacial difería
de la registrada por el MSP. La salida conserva ambos códigos.

De las 2.671 ubicaciones, 625 tienen clase de susceptibilidad, 2.032
figuran como «No aplicable» y 14 quedan fuera del mapa. En 821 de las
840 discrepancias, el código del MSP estaba ausente del catálogo CONALI.
Revisa la versión de los códigos antes de atribuir una diferencia a las
coordenadas.

[Metodología, cobertura e insumos del cruce](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional) ·
[Ejemplo en R para resumir áreas por territorio](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#susceptibilidad-a-inundaciones-por-territorio)

### Resumir superficies con el mapa del MAG

**GitHub 0.5.0-rc1 + archivo MAG local.** El mapa de susceptibilidad del
MAG (2024, escala 1:25.000) cubre Ecuador
continental. Coloca el ZIP oficial en la ruta que indiques y selecciona el
territorio. La función devuelve superficies y porcentajes por clase.
Consulta las categorías sin cobertura antes de comparar territorios.

```r
library(geoecu)

mag <- "ruta/al/shp_susceptibilidad_inundaciones_2024.zip"
superficies <- geoecu_resumir_inundaciones(archivo = mag,
                                           provincia = "Los Ríos",
                                           canton = "Montalvo",
                                           nivel = "canton")
head(superficies)
```

La intersección con el inventario del MSP mide localizaciones y la
intersección con la red del MIT mide longitud de segmentos estatales.
La clase alta es una categoría de susceptibilidad cartográfica. Para
estimar extensión o profundidad durante un evento se requieren modelos
y observaciones del evento. En el flujo nacional, conserva el código
publicado por el MSP y el derivado de las coordenadas para poder revisar
registros que difieren.
[Mapa oficial del MAG](https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000) ·
[Resultados y archivos del cruce](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

<details>
<summary>Ver los cruces por provincia</summary>

<img src="man/figures/README-exposicion.png" width="100%" alt="Cantidad de establecimientos fijos y kilómetros de vías estatales que intersectan la clase alta, por provincia." />

</details>

## Recortar capas y exportarlas a QGIS

**GitHub 0.5.0-rc1 + extracto OSM local.** El ejemplo usa los límites de
Montalvo y los ríos de OpenStreetMap.
`archivo` permite usar el PBF ecuatoriano de Geofabrik que ya descargaste.
Ambas capas se escriben con el mismo CRS proyectado (EPSG:32717).

```r
library(geoecu)

parroquias <- read_parroquias(canton = "Montalvo", resolucion = "alta",
                              crs = 32717)
rios <- geoecu_leer("rios_osm", canton = "Montalvo", recortar = TRUE,
                     crs = 32717, archivo = "ruta/al/ecuador-latest.osm.pbf")

archivo <- tempfile("montalvo-", tmpdir = getwd(), fileext = ".gpkg")
sf::st_write(parroquias, archivo, layer = "parroquias")
sf::st_write(rios, archivo, layer = "rios")
print(archivo)
sf::st_layers(archivo)$name
```

Cada ejecución guarda un archivo nuevo en la carpeta de trabajo e imprime
su ruta. El GeoPackage contiene **dos capas**. Ábrelo en QGIS con el administrador
de fuentes vectoriales. La nota muestra **172,65 km** de líneas
hidrográficas cartografiadas después del recorte, calculadas con
`sum(sf::st_length(rios))` y convertidas a kilómetros. La cifra depende del
extracto y del detalle de OpenStreetMap.
[Extracto de Geofabrik](https://download.geofabrik.de/south-america/ecuador/index.html) ·
[Registro de insumos de las figuras](https://github.com/f-slg/geoecu/blob/main/data-raw/insumos-galeria.csv)

## Galería de mapas y código reproducible

| Colección | Qué puedes reproducir |
| --- | --- |
| [Mapas administrativos](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#galería-de-mapas-y-código-reproducible) | Seis ejemplos completos en R, desde los límites provinciales hasta densidad poblacional con `pobecu`. |
| [Capas y análisis temáticos](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#galería-de-capas-y-análisis-temáticos) | Diez figuras de hidrografía, clima, OpenStreetMap, cobertura del suelo e inundaciones. |
| [Casos de uso](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#casos-de-uso-paso-a-paso) | Inventario MSP, lluvia promedio en una cuenca y exportación de capas a QGIS. |
| [Galería web](https://f-slg.github.io/geoecu/articles/galeria.html) | Mapas y ejemplos con las capas del paquete. |

Desde la raíz del repositorio, con la versión de desarrollo instalada y los
insumos preparados, puedes comprobar sus huellas antes de generar una figura.

```sh
Rscript data-raw/21_figuras_tematicas.R clima --salida=mis_mapas --verificar-insumos
```

[Registro de insumos](https://github.com/f-slg/geoecu/blob/main/data-raw/insumos-galeria.csv) ·
[Instrucciones para reproducir las figuras](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#reproducir-los-mismos-mapas-en-r)

Abre una colección para ver sus mapas. Las simulaciones de H0371 permiten explorar cómo cambia el caudal al variar la lluvia supuesta.

<details>
<summary><strong>Provincias, cantones y parroquias</strong></summary>

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-provincias.png" width="100%" alt="Las 24 provincias por región natural, con Galápagos en un recuadro" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-cantones.png" width="100%" alt="Número de parroquias por cantón, con límites provinciales" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-parroquias.png" width="100%" alt="Tipos de parroquia y detalle de Puyango, Loja" />

</details>

<details>
<summary><strong>Mapas nacionales, Loja y densidad de población</strong></summary>

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-nacional.png" width="100%" alt="Cantones del Ecuador con Galápagos reubicado para la visualización" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-loja.png" width="100%" alt="Los 16 cantones de Loja y sus parroquias" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-densidad.png" width="100%" alt="Habitantes por kilómetro cuadrado en los tres niveles administrativos" />

</details>

<details>
<summary><strong>Localidades, calles y usos del suelo</strong></summary>

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-referencias.png" width="100%" alt="Localidades del Ecuador continental y detalle cantonal" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-osm-loja.png" width="100%" alt="Hidrografía, edificios, puntos de interés y vías de Loja según OpenStreetMap" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-cobertura-suelo.png" width="100%" alt="Cobertura de la cuenca H0371 según WorldCover y las clases históricas del MAE" />

</details>

<details>
<summary><strong>Clima, precipitación y caudal en H0371</strong></summary>

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-clima.png" width="100%" alt="Temperatura y humedad mensuales y lluvia diaria estimada por CHIRPS" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-h0371-eventos.png" width="100%" alt="Nivel máximo horario disponible por día y lluvia estimada en dos episodios de 2026" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-h0371-simulacion.png" width="100%" alt="Caudal observado y dos simulaciones para 2016 con distintos supuestos de lluvia" />

</details>

<details>
<summary><strong>Susceptibilidad a inundaciones y accesos a servicios de salud</strong></summary>

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-susceptibilidad.png" width="100%" alt="Proporción de la superficie de cada provincia en la categoría de susceptibilidad alta del MAG" />

<img src="https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-h0371-exposicion.png" width="100%" alt="Establecimientos de salud y vía E491 en la cuenca H0371, con detalle de Montalvo" />

</details>

## Datos

Los límites provienen de la Organización Territorial del Estado de CONALI,
edición del **17 de julio de 2026**. La cobertura incluye **24 provincias, 223
cantones y 1.048 unidades parroquiales**, además de las zonas en estudio. Las
parroquias urbanas forman parte de su cabecera cantonal. Los tres niveles
encajan entre sí.

`reubicar_galapagos()` prepara un recuadro cartográfico. Usa las geometrías
originales para medir superficies, distancias e intersecciones.
[Fuente CONALI](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial) ·
[Preparación de los datos](https://f-slg.github.io/geoecu/articles/datos.html)

## Cómo citar

Usa `citation("geoecu")` e indica la versión que usaste con
`packageVersion("geoecu")`. Atribuye también cada fuente cartográfica.
[Referencia en CRAN](https://doi.org/10.32614/CRAN.package.geoecu) ·
[Referencia y atribución en BibTeX](https://github.com/f-slg/geoecu/blob/main/EJEMPLOS.md#cómo-citar)

## Contribuir

[Preguntas de uso](https://github.com/f-slg/geoecu/discussions/categories/q-a) ·
[Errores y propuestas](https://github.com/f-slg/geoecu/issues/new/choose) ·
[Guía de contribución](https://github.com/f-slg/geoecu/blob/main/.github/CONTRIBUTING.md) ·
[Código de conducta](https://github.com/f-slg/geoecu/blob/main/.github/CODE_OF_CONDUCT.md)

## Licencia

El código usa la licencia MIT y los límites de CONALI se publican bajo CC BY.
Las capas temáticas conservan las licencias de sus fuentes.
[Licencia del paquete](https://github.com/f-slg/geoecu/blob/main/LICENSE.md) ·
[Atribuciones y licencias de los datos](https://github.com/f-slg/geoecu/blob/main/inst/COPYRIGHTS)
