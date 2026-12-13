# geoecu

**Cartografía y análisis territorial del Ecuador en R.**

Lee los límites de CONALI como objetos `sf` y usa los códigos de la
División Político-Administrativa (DPA) para unirlos con indicadores de
población, salud o de tu propia tabla. Los datos cubren Ecuador
continental y Galápagos.

[Instalación](#instalaci%C3%B3n) · [Primer
mapa](#primer-mapa-en-rstudio) · [Capas
temáticas](#cat%C3%A1logo-de-capas-y-modos-de-acceso) ·
[Documentación](https://f-slg.github.io/geoecu/) ·
[English](https://github.com/f-slg/geoecu/blob/main/README.en.md)

![Ecuador por regiones naturales, cantones y parroquias, con Galápagos
en recuadros.](reference/figures/README-niveles.png)

Ecuador por regiones naturales, cantones y parroquias, con Galápagos en
recuadros.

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

## Catálogo de capas y modos de acceso

En la versión de desarrollo,
[`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
muestra la fuente, su fecha, la cobertura y la disponibilidad local sin
iniciar descargas.

| Tema | Fuentes y funciones |
|----|----|
| Límites y localidades | CONALI, Natural Earth y geoBoundaries mediante [`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md). |
| Hidrografía | Cuencas del MAE, estaciones del INAMHI y [`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md) para medir áreas de intersección. |
| Cartografía urbana | Vías, ríos, edificios y puntos de interés de OpenStreetMap. |
| Clima y cobertura del suelo | Climatología mensual NASA POWER, lluvia diaria CHIRPS y ESA WorldCover. Los rásteres requieren `terra`. |
| Salud e inundaciones | Inventario de establecimientos del MSP y susceptibilidad del MAG. Proporciona el archivo de la fuente para cada una. |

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
