# geoecu <img src="man/figures/logo.png" align="right" height="139" alt="logo de geoecu" />

**Español** · [English](https://github.com/f-slg/geoecu/blob/main/README.en.md)

<!-- badges: start -->
[![CRAN](https://www.r-pkg.org/badges/version/geoecu)](https://cran.r-project.org/package=geoecu)
[![DOI](https://img.shields.io/badge/DOI-10.32614%2FCRAN.package.geoecu-0F2233.svg)](https://doi.org/10.32614/CRAN.package.geoecu)
[![Descargas de CRAN](https://cranlogs.r-pkg.org/badges/grand-total/geoecu)](https://cran.r-project.org/package=geoecu)
[![R-CMD-check](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml)
[![Sitio web](https://img.shields.io/badge/documentaci%C3%B3n-f--slg.github.io%2Fgeoecu-0F2233.svg)](https://f-slg.github.io/geoecu/)
[![Licencia: MIT](https://img.shields.io/badge/licencia-MIT-blue.svg)](https://github.com/f-slg/geoecu/blob/main/LICENSE.md)
[![Datos: CC BY](https://img.shields.io/badge/datos-CONALI%20%C2%B7%20CC%20BY-F2B705.svg)](https://github.com/f-slg/geoecu/blob/main/inst/COPYRIGHTS)
<!-- badges: end -->

**geoecu** es un paquete independiente de R para **mapear y analizar el
territorio ecuatoriano**. Usa los códigos de la División
Político-Administrativa (DPA) para unir indicadores de salud, población y
vigilancia epidemiológica con los límites de CONALI. Integra acceso a capas
de hidrografía, clima y susceptibilidad a inundaciones. Ofrece un flujo para estudiar
la exposición de servicios de salud y vías a inundaciones.
[Límites de la Organización Territorial del Estado](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial)

## Alcance actual

Los límites de CONALI cubren **Ecuador continental y Galápagos**. Puedes
trabajar a nivel **nacional, provincial, cantonal o parroquial**, y cruzar
esos límites con las cuencas. Las parroquias urbanas forman parte de su
cabecera cantonal. El catálogo indica la cobertura de cada fuente y su
forma de acceso.

| Qué quieres hacer | Datos y herramientas |
|---|---|
| Mapear o unir indicadores | `geoecu_leer("pais")`, `read_provincias()`, `read_cantones()`, `read_parroquias()` y `geoecu_unir()`. |
| Consultar ríos, estaciones y cuencas | Ríos y vías de OpenStreetMap, inventarios hidrológicos y meteorológicos del INAMHI (2017), y unidades hidrográficas MAE de nivel 5 (2022). `geoecu_cruzar_cuencas()` mide el área de intersección por territorio. |
| Explorar clima y cobertura del suelo | Temperatura mensual y humedad relativa del aire de NASA POWER, lluvia diaria estimada de CHIRPS v3 sat y cobertura ESA WorldCover. Los rásteres requieren `terra`. |
| Medir susceptibilidad a inundaciones | Mapa continental MAG 2024 a escala 1:25.000. `geoecu_resumir_inundaciones()` mide la superficie por clase y territorio con el archivo de la fuente. |
| Revisar qué servicios y accesos intersectan la clase alta | Cruce del MAG con el MSP y la red estatal MIT de 2026. El flujo del repositorio genera un GeoPackage y tablas por código DPA y cuenca para R y QGIS. |

El análisis de exposición y el estudio de crecidas son dos aplicaciones
del proyecto. El primero cruza un mapa de susceptibilidad con inventarios.
El [piloto H0371](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)
explora cómo respondería una cuenca ante cambios de lluvia. Para estimar
niveles o profundidades de un evento se necesitan mediciones y modelos
calibrados en esa cuenca.

[Instalación](#instalación) · [Diez figuras temáticas](#galería-de-capas-y-análisis-temáticos) · [Cruce nacional de inundaciones](#cruce-nacional-de-inundaciones) · [Datos y metodología](https://f-slg.github.io/geoecu/articles/datos.html)

## Instalación

Ejecuta este bloque en la **consola de R o RStudio**, no en la terminal de Ubuntu. Los paquetes de visualización son opcionales para leer capas, pero necesarios para reproducir las figuras de esta página.

```r
install.packages(c("geoecu", "ggplot2", "patchwork", "scales"))
library(geoecu)
library(ggplot2)
```

**Versión en desarrollo en GitHub.** Las capas temáticas y el análisis
espacial avanzado de este README corresponden al desarrollo
`0.4.2.9000`. El primer bloque instala la edición 0.4.2 de CRAN.

```r
install.packages("remotes")
remotes::install_github("f-slg/geoecu")
```

En la primera lectura, las geometrías se descargan desde el [release de datos](https://github.com/f-slg/geoecu/releases/tag/datos-v0.3.0), se verifican y se conservan en caché para futuras sesiones.

<details>
<summary><strong>Ubuntu / Debian: requisitos de sf</strong></summary>

`geoecu` utiliza `sf`. Para evitar compilar bibliotecas geoespaciales en Ubuntu, puedes instalar el binario desde la **terminal de Ubuntu** antes de la instalación de R:

```bash
sudo apt update
sudo apt install r-cran-sf
```

Si compilas `sf` desde R, las dependencias del sistema incluyen `libgdal-dev`, `libgeos-dev`, `libproj-dev`, `libudunits2-dev` y `libssl-dev`.

</details>

## Primer mapa en RStudio

Tras instalar el paquete, ejecuta este ejemplo mínimo:

```r
library(geoecu)
library(ggplot2)

provincias <- read_provincias()
ggplot(provincias) +
  geom_sf(fill = "#DCEAF2", color = "#0F2233", linewidth = 0.25) +
  labs(title = "Provincias del Ecuador") +
  theme_void()
```

La [galería](#galería-de-mapas-y-código-reproducible) incluye ejemplos
autónomos con las capas y los estilos de cada figura.

## Qué ofrece geoecu

- **Datos actualizados**: 24 provincias, 223 cantones y 1048 parroquias
  según la Organización Territorial del Estado del 17 de julio de 2026
  (incluye el cantón Borbón y la parroquia Miss Ecuador).
- Los tres niveles **encajan exactamente**: cada cantón es la unión de sus
  parroquias y cada provincia la unión de sus cantones, sin huecos ni
  traslapes.
- Dos resoluciones: `"baja"` (3 MB, para mapas, boletines y tableros Shiny) y
  `"alta"` (39 MB, para análisis espacial).
- Filtros por **nombre o código**, sin importar tildes ni mayúsculas, con
  sugerencias cuando un nombre no existe o es ambiguo.
- Une tus tablas por código DPA aunque los códigos vengan de Excel sin ceros a
  la izquierda.
- Mapas nacionales con **Galápagos reubicado** junto al continente.
- Convierte los códigos de versiones anteriores (parroquias urbanas, antiguo
  cantón Eloy Alfaro) con `actualizar_codigo()`.
- Descarga única, verificada y en caché; después funciona sin conexión.

📖 **Documentación:** [Guía de uso](https://f-slg.github.io/geoecu/articles/guia.html) · [Galería completa](https://f-slg.github.io/geoecu/articles/galeria.html) · [Fuente de datos](https://f-slg.github.io/geoecu/articles/datos.html) · [Funciones](https://f-slg.github.io/geoecu/reference/)


## Consultas y unión con datos propios

### Leer por provincia, cantón y tipo

```r
library(geoecu)

read_cantones(provincia = "Loja")
read_parroquias(canton = "Puyango", tipo = "rural")
read_parroquias(provincia = "Loja", resolucion = "alta")

# Sistema proyectado para análisis espacial de Loja
read_cantones(provincia = "Loja", crs = 32717)
```

Cada capa es un objeto `sf` con códigos DPA y el área `area_km2`:

| Capa | Principales columnas |
|---|---|
| `read_provincias()` | `dpa_provin`, `provincia`, `tipo`, `area_km2` |
| `read_cantones()` | `dpa_canton`, `canton`, `dpa_provin`, `provincia`, `area_km2` |
| `read_parroquias()` | `dpa_parroq`, `parroquia`, `tipo`, `dpa_canton`, `canton`, `area_km2` |

La columna `area_km2` es la superficie en km², calculada sobre el elipsoide
WGS84 con la resolución alta. Úsala en lugar de `sf::st_area()` sobre la capa
en WGS84, que calcula sobre una esfera y da superficies un 0,45 % mayores.

### Explorar capas temáticas

```r
geoecu_capas()
localidades <- geoecu_leer("localidades", provincia = "Loja")
# Consultas opcionales con descarga de datos
# rios <- geoecu_leer("rios_osm", canton = "Puyango")
# humedad <- geoecu_leer("humedad_aire_power", provincia = "Loja")
# lluvia <- geoecu_leer("precipitacion_chirps", provincia = "Los Ríos",
#                       fecha = "2026-12-05", preliminar = TRUE)

# Usar el CSV oficial extraído del archivo de la IEDG
# salud <- geoecu_leer("establecimientos_salud", provincia = "Loja",
#                     archivo = "20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv")
```

Las 37 localidades de [Natural Earth](https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-populated-places/)
vienen incluidas y sirven como referencia para mapas nacionales. Para establecimientos,
descarga la capa del MSP en la [IEDG](https://www.iedg.gob.ec/servicios/descargas/)
y usa su CSV directamente. También puedes configurar su carpeta con
`geoecu_usar_carpeta()`. El [artículo de datos](https://f-slg.github.io/geoecu/articles/datos.html)
describe las capas externas, sus licencias y su uso para estudiar crecidas.

### Catálogo de capas y modos de acceso

`geoecu_capas()` informa la fuente, el detalle espacial, la cobertura, la
fecha y la disponibilidad local. La tabla resume las familias del catálogo.

| Familia | Capa en `geoecu_leer()` | Acceso y cobertura |
|---|---|---|
| División administrativa | `pais`, `provincias`, `cantones`, `parroquias` | GeoPackage CONALI de Ecuador continental y Galápagos, en resolución alta o baja. |
| Referencias de límites y poblados | `limite_naturalearth`, `adm0_geoboundaries`, `adm1_geoboundaries`, `adm2_geoboundaries`, `localidades` | Límites de referencia de Natural Earth y geoBoundaries; selección incluida de 37 localidades Natural Earth. |
| Red y huella urbana | `rios_osm`, `vias_osm`, `edificios_osm`, `puntos_interes_osm` | Extracto PBF de Ecuador. Delimita edificios y puntos de interés con un filtro DPA. |
| Hidrografía oficial | `cuencas_mae_n5` y cuatro capas `estaciones_*_inamhi` | Unidades de nivel 5 del MAE (2022) e inventarios hidrológicos y meteorológicos, automáticos y convencionales del INAMHI (2017). La red hidrológica del inventario es continental. |
| Climatología mensual | `clima_power`, `humedad_aire_power` | NASA POWER. Temperatura en °C y humedad relativa del aire en %. |
| Precipitación diaria | `precipitacion_chirps` | CHIRPS v3 sat en mm por día. Indica `fecha`; para un producto reciente, usa `preliminar = TRUE` si está disponible. |
| Cobertura del suelo | `cobertura_worldcover` | ESA WorldCover 2021, cerca de 100 m o 10 m. Para 10 m indica un territorio. Los mapas históricos MAE se leen desde el flujo del piloto. |
| Salud y susceptibilidad | `establecimientos_salud`, `susceptibilidad_inundaciones` | CSV MSP de julio de 2026 y cartografía MAG 2024 con archivo local. El mapa MAG cubre Ecuador continental. |

Usa `archivo` para reutilizar un insumo local. `recortar = TRUE` corta
las capas temáticas vectoriales por el límite seleccionado. Conserva los
atributos de la fuente y calcula longitudes o superficies sobre la geometría
recortada. `actualizar = TRUE` renueva las fuentes dinámicas admitidas.
Los rásteres se devuelven como `SpatRaster`; instala `terra` para usarlos.

```r
catalogo <- geoecu_capas()
catalogo[c("capa", "cobertura", "detalle_espacial", "acceso", "disponible")]
```

### Unir una tabla propia con códigos DPA

Este ejemplo usa **datos ficticios identificados como demostración**, sin requerir un CSV que no exista en el repositorio. Sustituye `datos_demo` por tu tabla real antes de interpretar los resultados.

```r
library(geoecu)
library(ggplot2)

# Datos ficticios solo para probar la unión (NO casos reales)
datos_demo <- data.frame(
  cod_canton = c("1101", "1102", "1110"),
  eventos_demo = c(12, 4, 7)
)

mapa_demo <- geoecu_unir(
  datos_demo, codigo = "cod_canton", nivel = "canton",
  provincia = "Loja"
)

ggplot(mapa_demo) +
  geom_sf(aes(fill = eventos_demo), color = "white", linewidth = 0.2) +
  scale_fill_gradient(low = "#DCEAF2", high = "#12618A",
                      na.value = "grey90", name = "Ejemplo") +
  labs(title = "Demostración de unión DPA: Loja",
       subtitle = "Datos ficticios; no representan eventos observados") +
  theme_void()
```

Los cantones sin datos quedan con `NA`. Antes de generar mapas epidemiológicos, agrega los eventos al mismo nivel territorial y verifica la correspondencia de códigos.

Si tu tabla tiene columnas con el mismo nombre que la capa (por ejemplo, `tipo`, `canton` o `provincia`), desde la versión 0.4.2 se conservan con el sufijo `_datos` y se avisa con una advertencia. En la versión 0.4.1 y anteriores esas columnas se descartaban sin aviso: si usas una de ellas, renómbralas antes de unir.

### Catálogo DPA, búsqueda y limpieza

```r
head(dpa)
buscar_dpa("arenal")
buscar_dpa("puyango", nivel = "canton")
formatear_codigo(c(701, 1101), "canton")
normalizar_nombre("Cañar ")
```

`formatear_codigo()` recupera los ceros a la izquierda y devuelve `NA`, con una advertencia, cuando un valor no puede ser un código del nivel indicado (por ejemplo, `"01"` como cantón).

### Códigos de versiones anteriores

En la versión 0.4.0 las parroquias urbanas forman parte de su **cabecera cantonal**. Para actualizar códigos de versiones anteriores y revisar las equivalencias:

```r
actualizar_codigo(c("010101", "080253"))
subset(dpa_equivalencias, cambio == "código distinto")
```

`actualizar_codigo()` avisa cuando una parroquia anterior quedó repartida entre varias actuales y cuando conserva un código vigente cuyo territorio cambió mucho (por ejemplo, `170250`, Cayambe, de la que se separó Juan Montalvo). Después de convertir, agrega tus datos por el código nuevo.

### Datos sin conexión

```r
# Ver dónde se guardan las capas ya descargadas
geoecu_cache_dir()
geoecu_datos_disponibles()

# Si tienes GeoPackages propios, indica una carpeta que exista:
# geoecu_usar_carpeta("~/datos/geoecu")
```

La huella de cada archivo se comprueba al descargarlo y la primera vez que se usa en cada sesión: si quedó incompleto, se descarga de nuevo. `geoecu_limpiar_cache()` borra las capas descargadas.

## Cruce nacional de inundaciones

El cruce combina la susceptibilidad del MAG (2024), los establecimientos
del MSP (julio de 2026), la red vial estatal del MIT (2026), los límites
CONALI y las unidades hidrográficas MAE. Genera una tabla nacional, resúmenes
para cada nivel DPA y para **570 registros de unidades hidrográficas**, y
capas con el detalle espacial. Los archivos IGM de referencia pueden añadirse
como insumos locales. [Inventarios MSP y MIT](https://www.iedg.gob.ec/servicios/descargas/) · [Mapa del MAG](https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000)

En el cruce del **12 de diciembre de 2026**, la clase alta intersectó
**32 establecimientos fijos**, **8 ubicaciones registradas de unidades
móviles** y **454,78 km de vías estatales**. Las **2.032 ubicaciones** con
categoría «No aplicable» se cuentan por separado. Otras 14 están en Galápagos,
donde el mapa del MAG carece de cobertura. Estas cifras describen la
exposición cartográfica y sirven para planificar verificaciones en campo.

Para consultar superficies en R, usa el ZIP oficial del MAG. Se pueden
elegir uno o varios niveles. Si se omiten los filtros, se analiza todo
Ecuador y se informa la superficie sin cobertura.

```r
library(geoecu)

archivo_mag <- "ruta/al/shp_susceptibilidad_inundaciones_2024.zip"
superficies <- geoecu_resumir_inundaciones(
  archivo = archivo_mag,
  provincia = "Los Ríos",
  nivel = c("provincia", "canton", "parroquia")
)
subset(superficies, clase == "ALTA")
```

El cruce de infraestructura se genera desde el repositorio con el
[script nacional](https://github.com/f-slg/geoecu/blob/main/data-raw/19_exposicion_inundaciones_ecuador.py). Los
resultados locales quedan en `data-raw/build/exposicion-inundaciones-ecuador/`.
Para verlos en QGIS, abre `exposicion_inundaciones_ecuador.qgz` junto al
GeoPackage `ecuador_exposicion_inundaciones.gpkg`. En R puedes leer
`resumen_dpa.csv` conservando `codigo_dpa` como texto para mantener los
ceros iniciales. [Preparar los insumos y reproducir el cruce](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

## Galería de capas y análisis temáticos

Diez figuras generadas con datos de Ecuador, desde el detalle urbano hasta el análisis nacional y por cuenca. Cada figura conserva sus fuentes, unidades y fecha. [Generador de las figuras](https://github.com/f-slg/geoecu/blob/main/data-raw/21_figuras_tematicas.R) · [Insumos y pasos de reproducción](https://f-slg.github.io/geoecu/articles/datos.html#figuras-tematicas)

### Límites de referencia, localidades y detalle cantonal

<img src="man/figures/README-referencias.png" width="100%" alt="Mapa de Ecuador continental con localidades y contornos de referencia. Acercamiento a Puyango con parroquias CONALI y el contorno ADM2 de geoBoundaries." />

CONALI proporciona las geometrías y códigos para uniones DPA. Natural Earth
aporta un contorno general y 37 localidades de referencia. geoBoundaries
ofrece ADM0, ADM1 y ADM2 con versiones y niveles de detalle propios. El
acercamiento a Puyango muestra cómo superponer estas fuentes cuando
necesitas contexto para un mapa a distintas escalas.
[Natural Earth](https://www.naturalearthdata.com/) · [geoBoundaries gbOpen Ecuador](https://github.com/wmgeolab/geoBoundaries/tree/8ce2700661a28ee944350e2b329bbabb58d2ff83/releaseData/gbOpen/ECU)

### Hidrografía, estaciones y cuencas

<img src="man/figures/README-hidrografia.png" width="100%" alt="Mapa continental con cuencas MAE y estaciones INAMHI. Barras de superficie de H0371 en cinco cantones." />

Las unidades MAE son polígonos de nivel 5 y las estaciones corresponden al inventario INAMHI **2017**. El recuadro de barras mide cuántos km² de la cuenca preliminar H0371 se encuentran dentro de cada cantón. `geoecu_cruzar_cuencas()` calcula también el total nacional y los cruces provincial y parroquial. Para un cauce concreto, delimita el área aportante al punto de control. [INAMHI](https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/) · [Unidades hidrográficas del MAE](https://www.arcgis.com/home/item.html?id=5c24bfc422e84d1aacc8c988a0a768b6)

<details>
<summary>Ejemplo en R</summary>

```r
library(geoecu)
cuencas <- geoecu_leer("cuencas_mae_n5", provincia = "Los Ríos")
estaciones <- geoecu_leer("estaciones_hidrologicas_automaticas_inamhi",
                          provincia = "Los Ríos")
areas <- geoecu_cruzar_cuencas(cuencas, codigo = "FID")
subset(areas, nivel == "canton")
```

</details>

### Ríos, vías, edificios y puntos de interés

<img src="man/figures/README-osm-loja.png" width="100%" alt="Mapa de Loja con cursos de agua en azul, vías en ocre, edificios en gris y puntos de interés en verde." />

Cuatro capas de OpenStreetMap provienen del mismo extracto de Ecuador, lo que permite superponerlas con un solo insumo. El mapa amplía la cabecera cantonal de Loja. Las vías y los ríos se pueden filtrar por DPA. Los edificios y puntos de interés requieren indicar al menos una provincia, cantón o parroquia. [Datos © OpenStreetMap y sus colaboradores](https://www.openstreetmap.org/copyright) · [Extracto de Geofabrik](https://download.geofabrik.de/south-america/ecuador.html)

<details>
<summary>Ejemplo en R</summary>

```r
library(geoecu)
capas <- c("vias_osm", "rios_osm", "edificios_osm", "puntos_interes_osm")
loja <- lapply(capas, function(capa) {
  geoecu_leer(capa, parroquia = "110150", crs = 32717)
})
```

</details>

### Temperatura, humedad relativa y precipitación

<img src="man/figures/README-clima.png" width="100%" alt="Series mensuales de temperatura y humedad cerca de H0371 y mapa CHIRPS de lluvia estimada el 5 de diciembre de 2026." />

NASA POWER aporta doce capas por variable, con el período 2001–2025 para las curvas mostradas. `humedad_aire_power` mide humedad relativa del **aire** a 2 m. El mapa combina un corte diario de CHIRPS v3 sat preliminar con la cuenca H0371. Para series diarias, puedes iterar sobre fechas y conservar la modalidad preliminar o final en tus metadatos. [NASA POWER](https://power.larc.nasa.gov/docs/services/api/temporal/climatology/) · [CHIRPS v3](https://www.chc.ucsb.edu/data/chirps3)

<details>
<summary>Ejemplo en R</summary>

```r
library(geoecu)
temperatura <- geoecu_leer("clima_power", provincia = "Los Ríos")
humedad <- geoecu_leer("humedad_aire_power", provincia = "Los Ríos")
lluvia <- geoecu_leer("precipitacion_chirps", provincia = "Los Ríos",
                      fecha = "2026-12-05", preliminar = TRUE)
terra::plot(lluvia)
```

</details>

### Cobertura del suelo y mapas históricos

<img src="man/figures/README-cobertura-suelo.png" width="100%" alt="Mapa WorldCover 2021 de H0371 y barras de clases generales de cobertura de MAE 2014 y 2016." />

El piloto recorta WorldCover 2021 a la cuenca y lo remuestrea a cerca de **100 m**. Puedes consultar el producto de **10 m** delimitando un territorio. Las barras resumen las clases generales que figuran en los mapas históricos MAE a **1:100.000**. Para medir cambios entre fechas, hace falta homologar leyendas, métodos y escalas. [ESA WorldCover](https://esa-worldcover.org/en/data-access) · [Monitoreo de Bosques del MAE](https://snmb.ambiente.gob.ec/snmb/?page_id=713)

<details>
<summary>Ejemplo en R</summary>

```r
library(geoecu)
cobertura <- geoecu_leer("cobertura_worldcover", canton = "Montalvo",
                         resolucion = "alta")
terra::plot(cobertura)
```

</details>

### Susceptibilidad a inundaciones por territorio

<img src="man/figures/README-susceptibilidad.png" width="100%" alt="Mapa del porcentaje de cada provincia en clase alta, Galápagos en gris, y barras de superficie alta por provincia." />

El color del mapa se calcula sobre la **superficie total de cada provincia**. Las barras muestran área absoluta en km². Con el ZIP MAG, `geoecu_resumir_inundaciones()` devuelve las clases originales y la superficie sin cobertura. Galápagos entra en esa última categoría. La escala 1:25.000 orienta el análisis territorial. [Cartografía MAG 2024](https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000)

### Establecimientos de salud y red vial estatal

<img src="man/figures/README-exposicion.png" width="100%" alt="Barras provinciales de establecimientos fijos y kilómetros de vías estatales en clase alta." />

El panel de salud cuenta establecimientos **fijos**. El cruce conserva también las **8 ubicaciones registradas de unidades móviles** en clase alta y los registros con «No aplicable» o «Sin cobertura». El panel vial mide únicamente los segmentos intersectados de la red MIT. Los resultados incluyen tablas DPA, unidades MAE y capas para QGIS. Las capas históricas IGM se pueden añadir como insumo local. [Inventarios MSP y MIT](https://www.iedg.gob.ec/servicios/descargas/) · [Reproducir el cruce nacional](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

<details>
<summary>Ejemplo en R</summary>

```r
library(geoecu)
ruta <- "data-raw/build/exposicion-inundaciones-ecuador/resumen_dpa.csv"
exposicion <- read.csv(ruta, colClasses = c(codigo_dpa = "character"))
subset(exposicion, nivel == "canton" & msp_fijos_en_alta > 0)
```

</details>

### Mapa de establecimientos y accesos en H0371

<img src="man/figures/README-h0371-exposicion.png" width="100%" alt="Cuenca H0371 con polígonos de susceptibilidad alta, puntos del MSP y la E491. El segundo panel amplía el sector de 24 de Mayo en Montalvo." />

El mapa ubica los puntos de **24 de Mayo** y **Estero de la Plata** en la
cuenca y amplía el tramo de la **E491** alrededor de Montalvo. El registro
de Estero de la Plata requiere verificar la coordenada con el distrito.
El cruce ayuda a priorizar la revisión de accesos y la continuidad de
servicios. Datos de operación y transitabilidad se verifican con las
instituciones responsables.
[Inventarios MSP y MIT](https://www.iedg.gob.ec/servicios/descargas/) · [Cruce y productos para QGIS](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

### Nivel observado y lluvia estimada en H0371

<img src="man/figures/README-h0371-eventos.png" width="100%" alt="Nivel máximo horario disponible por día y lluvia CHIRPS para dos episodios de 2026 en la estación H0371." />

Los máximos diarios se calculan con las horas disponibles del INAMHI. La lluvia diaria es una estimación media de CHIRPS sobre la cuenca. El signo × indica un día sin dato de lluvia. En el piloto puedes revisar qué horas faltan, comparar las series con estaciones cercanas y consultar los caudales medios diarios de los boletines ERFEN. [Visor INAMHI](https://inamhi.gob.ec/visor/) · [Series y episodios del piloto](https://f-slg.github.io/geoecu/articles/datos.html#dos-episodios-observados-de-2026)

### Simulación de crecidas y sensibilidad a la lluvia

<img src="man/figures/README-h0371-simulacion.png" width="100%" alt="Caudal observado en H0371 y dos curvas simuladas para 2016, con lluvia de referencia y con 20 por ciento adicional." />

El reservorio lineal usa totales de cinco días. En la evaluación de 2016 el error RMSE fue **45,6 m³/s** frente a **44,0 m³/s** al repetir el caudal anterior. Con +20 % de lluvia, el pico simulado pasó de **233,8 a 280,3 m³/s**. Sirve para explorar sensibilidad histórica al caudal. Una alerta, una estimación de nivel o un mapa de profundidad requieren datos y calibración específicos de la cuenca, el evento y el cauce. [Método y resultados del piloto](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)

## Reproducir los mismos mapas en R

El generador utiliza los mismos datos, tamaños en pulgadas, resolución,
paletas, leyendas y extensiones que las figuras publicadas. Ejecuta
desde la raíz del repositorio con la versión de desarrollo instalada.
Puedes guardar los PNG en otra carpeta para compararlos con los que
están en `man/figures/`.
[Insumos de cada figura](https://f-slg.github.io/geoecu/articles/datos.html#figuras-tematicas)

```r
source("data-raw/21_figuras_tematicas.R", encoding = "UTF-8")
png <- figuras_tematicas(c("referencias", "h0371-exposicion"), salida = "mis_mapas")
tools::md5sum(c(file.path("man/figures", basename(png)), png))
```

En una terminal, el mismo ejemplo se ejecuta así:

```sh
Rscript data-raw/21_figuras_tematicas.R referencias h0371-exposicion --salida=mis_mapas
```

| Identificador | Qué genera |
|---|---|
| `referencias` | Contorno de Ecuador, localidades y detalle CONALI/geoBoundaries en Puyango. |
| `hidrografia` | Cuencas MAE, inventario INAMHI y cruce de H0371 por cantón. |
| `osm-loja` | Mapa urbano de vías, ríos, edificios y puntos de interés. |
| `clima` | Temperatura y humedad mensual, con un mapa de lluvia diaria. |
| `cobertura-suelo` | WorldCover y resumen de clases históricas del MAE. |
| `susceptibilidad` | Mapa provincial y superficie de susceptibilidad alta. |
| `exposicion` | Comparación provincial de servicios de salud y vías estatales. |
| `h0371-exposicion` | Mapa de establecimientos y tramo E491, con detalle de Montalvo. |
| `h0371-eventos` | Nivel observado y lluvia estimada durante dos episodios. |
| `h0371-simulacion` | Caudal observado y sensibilidad del reservorio a más lluvia. |

`figuras_tematicas()` genera las diez figuras y `--listar` muestra sus
identificadores en la terminal. Para las figuras administrativas,
`Rscript data-raw/03_figuras_readme.R --salida=mis_mapas` genera las seis
composiciones y la lámina general de niveles en la misma carpeta. La reproducción exacta del PNG depende
también de la edición del insumo, las versiones de R y sus bibliotecas
gráficas, y las fuentes del sistema. El extracto OSM puede cambiar entre
descargas. Conserva la copia usada si necesitas regenerar ese mapa.

## Casos de uso paso a paso

| Pregunta | Capas y operación | Resultado práctico |
|---|---|---|
| ¿En qué territorio están mis indicadores de salud o población? | Agrega los datos al nivel elegido y enlázalos con CONALI por código DPA mediante `geoecu_unir()`. | Mapas de tasas, cobertura o densidad por provincia, cantón y parroquia. |
| ¿Dónde están los servicios y cómo se conectan por carretera? | Ubicaciones MSP, red vial OSM o MIT y límites DPA. | Mapa de referencia para revisar accesos, priorizar visitas y preparar rutas en QGIS. |
| ¿Cuánta superficie de una cuenca queda en un cantón? | Cuenca MAE o delimitada para una estación, con `geoecu_cruzar_cuencas()`. | Tabla de km² y fracción de cuenca por territorio para unir con indicadores. |
| ¿Qué condiciones meteorológicas caracterizan un territorio? | Climatología mensual NASA POWER, lluvia diaria CHIRPS y límites o una cuenca. | Series y mapas con unidades y períodos explícitos. |
| ¿Qué servicios cruzan áreas de susceptibilidad alta? | Cartografía MAG, ubicaciones MSP, tramos MIT y límites CONALI. | Inventario de cruces para planificar verificaciones territoriales. |
| ¿Cómo cambia el caudal cuando aumenta la lluvia? | Lluvia y caudal de H0371, con el reservorio lineal del piloto. | Comparación retrospectiva del caudal ante un escenario de lluvia. |

### Inventario de salud por cantón con códigos DPA

Usa el CSV oficial del MSP. El lector filtra por los códigos publicados en
el inventario. Para comparar ese DPA con el que resulta de la coordenada,
usa las columnas del cruce nacional de exposición. El conteo siguiente
resume ubicaciones del inventario, que incluye unidades móviles.
[Inventario del MSP](https://www.iedg.gob.ec/servicios/descargas/)

```r
library(geoecu)
library(ggplot2)

archivo_msp <- "ruta/al/20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv"
salud <- geoecu_leer("establecimientos_salud", provincia = "Loja",
                     archivo = archivo_msp)
conteo <- as.data.frame(table(salud$dpa_canton), stringsAsFactors = FALSE)
names(conteo) <- c("codigo_dpa", "ubicaciones")
mapa <- geoecu_unir(conteo, codigo = "codigo_dpa", nivel = "canton",
                    provincia = "Loja")

ggplot(mapa) +
  geom_sf(aes(fill = ubicaciones), color = "white", linewidth = 0.25) +
  scale_fill_gradient(low = "#D8ECEB", high = "#176D85", na.value = "grey90") +
  labs(title = "Ubicaciones del inventario MSP por cantón", fill = "Ubicaciones") +
  theme_void()
```

### Lluvia diaria promedio sobre una cuenca

La extracción pondera el valor de cada celda por el área que intersecta
H0371. Conserva la fracción de superficie con datos antes de comparar
días o productos. Para un evento rápido, revisa la resolución temporal
de las series y compárala con las observaciones del INAMHI.
[Insumos del piloto](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)

```r
library(geoecu)

cuenca <- sf::st_read("data-raw/build/piloto-h0371/h0371_cuenca_preliminar.gpkg",
                     layer = "cuenca", quiet = TRUE)
archivo <- paste0("data-raw/insumos/piloto-h0371/chirps-diario-prelim/",
                  "chirps-v3.0.prelim.2026.12.05.tif")
lluvia <- geoecu_leer("precipitacion_chirps", archivo = archivo,
                      fecha = "2026-12-05", preliminar = TRUE)
area <- terra::cellSize(lluvia, unit = "km")
names(area) <- "km2"
zona <- terra::project(terra::vect(cuenca), terra::crs(lluvia))
celdas <- terra::extract(c(lluvia, area), zona, exact = TRUE)
peso <- celdas$km2 * celdas$fraction
valida <- is.finite(celdas$precipitacion_mm) & is.finite(peso)
c(
  lluvia_media_mm = weighted.mean(celdas$precipitacion_mm[valida], peso[valida]),
  fraccion_con_datos = sum(peso[valida]) / sum(peso, na.rm = TRUE)
)
```

### Exportar capas temáticas a QGIS y reutilizarlas sin conexión

El ejemplo recorta los ríos a Montalvo y exporta dos capas en un mismo
GeoPackage. Las geometrías conservan un CRS común en metros. El cruce
nacional también genera un proyecto QGIS con fuentes, leyendas e indicadores
ya configurados. [Proyecto nacional y salidas](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

```r
library(geoecu)

parroquias <- read_parroquias(canton = "Montalvo", resolucion = "alta", crs = 32717)
rios <- geoecu_leer("rios_osm", canton = "Montalvo", recortar = TRUE, crs = 32717)
sf::st_write(parroquias, "montalvo.gpkg", layer = "parroquias")
sf::st_write(rios, "montalvo.gpkg", layer = "rios")
```

Para trabajar sin conexión configura la carpeta de los GeoPackage CONALI
con `geoecu_usar_carpeta()` y pasa cada insumo temático local mediante
`archivo`. El catálogo indica qué fuentes pueden renovarse con
`actualizar = TRUE`. Mide áreas o longitudes con la geometría original
en el CRS adecuado. La herramienta `reubicar_galapagos()` se usa al componer
un mapa nacional con recuadro.

## Galería de mapas y código reproducible

Las seis imágenes siguientes se generan con los datos abiertos de CONALI disponibles en `geoecu`; la sexta añade la población del INEC mediante el paquete hermano [pobecu](https://f-slg.github.io/pobecu/). **Cada bloque de R es autónomo:** cópialo en RStudio para obtener la misma composición, paleta, capas, etiquetas y leyenda de la figura. El tamaño del panel *Plots* puede cambiar la distribución visual; cada ejemplo incluye la instrucción opcional de exportación con las dimensiones de la imagen publicada.

| Nivel | Función principal | Cobertura |
|---|---|---|
| Provincias | `read_provincias()` | 24 provincias + 1 zona en estudio |
| Cantones | `read_cantones()` | 223 cantones + 2 zonas en estudio |
| Parroquias | `read_parroquias()` | 1048 parroquias + 3 zonas en estudio |

### 1. Provincias: regiones naturales y límites

Muestra **24 provincias** y una zona en estudio. Los colores reflejan regiones naturales y los nombres provinciales aparecen sobre el continente.

<img src="man/figures/README-provincias.png" width="100%" alt="Ecuador: mapa provincial por región natural, nombres oficiales y Galápagos en recuadro" />

<details>
<summary><strong>Ver y copiar el código R exacto de esta figura</strong></summary>

```r
library(geoecu)
library(ggplot2)

azul   <- "#0F2233"
dorado <- "#F2B705"

tema <- theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 13, color = azul,
                                  hjust = 0.5, margin = margin(t = 3, b = 7, l = 4, r = 4)),
        plot.subtitle = element_text(size = 9.5, color = "grey40",
                                     hjust = 0.5, margin = margin(b = 5, l = 4, r = 4)),
        legend.position = "bottom",
        legend.title = element_text(size = 9, color = "grey30"),
        legend.text = element_text(size = 8.5, color = "grey30"),
        plot.title.position = "plot",
        plot.margin = margin(t = 18, r = 20, b = 18, l = 22, unit = "pt"),
        plot.background = element_rect(fill = "white", color = NA))

marco <- function(capa) {
  geom_sf(data = marco_galapagos(capa), fill = NA, color = "grey78",
          linewidth = 0.3)
}

region <- data.frame(
  dpa_provin = sprintf("%02d", 1:24),
  region = c("Sierra", "Sierra", "Sierra", "Sierra", "Sierra", "Sierra",
             "Costa", "Costa", "Costa", "Sierra", "Sierra", "Costa",
             "Costa", "Amazonía", "Amazonía", "Amazonía", "Sierra",
             "Sierra", "Amazonía", "Insular", "Amazonía", "Amazonía",
             "Costa", "Costa")
)
region <- rbind(region, data.frame(dpa_provin = "90", region = "Zona en estudio"))
region$region <- factor(region$region,
                        levels = c("Costa", "Sierra", "Amazonía", "Insular",
                                   "Zona en estudio"))

prov <- reubicar_galapagos(read_provincias(crs = 32717))
p_prov <- merge(prov, region, by = "dpa_provin")

prov_etiquetas <- prov[prov$tipo == "provincia" & prov$dpa_provin != "20", ]
p_provincias <- ggplot() +
  geom_sf(data = p_prov, aes(fill = region), color = "white", linewidth = 0.4) +
  geom_sf_text(data = prov_etiquetas, aes(label = provincia),
               color = azul, size = 2.1, fontface = "bold",
               check_overlap = TRUE) +
  marco(prov) +
  scale_fill_manual(values = c(Costa = "#E9A23B", Sierra = "#7B9E5A",
                               "Amazonía" = "#2E6E5C", Insular = "#4C8DB5",
                               "Zona en estudio" = "grey80"),
                    name = "Región natural", drop = FALSE,
                    guide = guide_legend(nrow = 1)) +
  labs(title = "Ecuador | Provincias",
       subtitle = "24 provincias y una zona en estudio · División Político-Administrativa",
       caption = "Galápagos reubicado únicamente para visualización") +
  tema +
  theme(legend.position = "bottom",
        plot.title = element_text(hjust = 0, face = "bold", size = 17),
        plot.subtitle = element_text(hjust = 0, size = 10),
        plot.caption = element_text(size = 8, color = "grey45"))

print(p_provincias)
# Exportación idéntica: 10.5 x 8 pulgadas y 200 dpi
# ggsave("mapa_provincias.png", p_provincias, width = 10.5, height = 8, dpi = 200)
```

</details>

### 2. Cantones: parroquias por cantón

Mapa temático de **223 cantones** y dos zonas en estudio, con un indicador verificable obtenido directamente del catálogo `dpa`. La escala de colores es **logarítmica**.

<img src="man/figures/README-cantones.png" width="100%" alt="Mapa nacional de cantones por número de parroquias, límites provinciales y Galápagos" />

<details>
<summary><strong>Ver y copiar el código R exacto de esta figura</strong></summary>

```r
library(geoecu)
library(ggplot2)

azul   <- "#0F2233"
dorado <- "#F2B705"

tema <- theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 13, color = azul,
                                  hjust = 0.5, margin = margin(t = 3, b = 7, l = 4, r = 4)),
        plot.subtitle = element_text(size = 9.5, color = "grey40",
                                     hjust = 0.5, margin = margin(b = 5, l = 4, r = 4)),
        legend.position = "bottom",
        legend.title = element_text(size = 9, color = "grey30"),
        legend.text = element_text(size = 8.5, color = "grey30"),
        plot.title.position = "plot",
        plot.margin = margin(t = 18, r = 20, b = 18, l = 22, unit = "pt"),
        plot.background = element_rect(fill = "white", color = NA))

marco <- function(capa) {
  geom_sf(data = marco_galapagos(capa), fill = NA, color = "grey78",
          linewidth = 0.3)
}

prov <- reubicar_galapagos(read_provincias(crs = 32717))
cant <- reubicar_galapagos(read_cantones(crs = 32717))
n_parr <- as.data.frame(table(dpa_canton = dpa$dpa_canton), stringsAsFactors = FALSE)
names(n_parr)[2] <- "parroquias"
c_parr <- merge(cant, n_parr, by = "dpa_canton")

p_cantones <- ggplot() +
  geom_sf(data = c_parr, aes(fill = parroquias),
          color = "white", linewidth = 0.08) +
  geom_sf(data = prov, fill = NA, color = azul, linewidth = 0.42) +
  marco(prov) +
  scale_fill_gradientn(
    colours = c("#FFF4D2", "#F2C14E", "#D9822B", "#8C3B12"),
    trans = "log10", breaks = c(1, 2, 5, 10, 25, 50),
    name = "Parroquias por cantón", na.value = "grey85"
  ) +
  labs(title = "Ecuador | Cantones",
       subtitle = "223 cantones y dos zonas en estudio · número de parroquias",
       caption = "Escala logarítmica · límites provinciales resaltados") +
  tema +
  theme(legend.position = "right",
        plot.title = element_text(hjust = 0, face = "bold", size = 17),
        plot.subtitle = element_text(hjust = 0, size = 10),
        plot.caption = element_text(size = 8, color = "grey45"))

print(p_cantones)
# ggsave("mapa_cantones.png", p_cantones, width = 10.5, height = 8, dpi = 200)
```

</details>

### 3. Parroquias: mapa nacional y detalle de Puyango

Combina dos vistas: clasificación de **1048 parroquias** y tres zonas en estudio, y detalle de **Puyango (Loja)** con sus nombres parroquiales en resolución alta.

<img src="man/figures/README-parroquias.png" width="100%" alt="Mapa nacional de parroquias según tipo y acercamiento de Puyango Loja con etiquetas parroquiales" />

<details>
<summary><strong>Ver y copiar el código R exacto de esta figura</strong></summary>

```r
library(geoecu)
library(ggplot2)
library(patchwork)

azul   <- "#0F2233"
dorado <- "#F2B705"

tema <- theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 13, color = azul,
                                  hjust = 0.5, margin = margin(t = 3, b = 7, l = 4, r = 4)),
        plot.subtitle = element_text(size = 9.5, color = "grey40",
                                     hjust = 0.5, margin = margin(b = 5, l = 4, r = 4)),
        legend.position = "bottom",
        legend.title = element_text(size = 9, color = "grey30"),
        legend.text = element_text(size = 8.5, color = "grey30"),
        plot.title.position = "plot",
        plot.margin = margin(t = 18, r = 20, b = 18, l = 22, unit = "pt"),
        plot.background = element_rect(fill = "white", color = NA))

marco <- function(capa) {
  geom_sf(data = marco_galapagos(capa), fill = NA, color = "grey78",
          linewidth = 0.3)
}

prov <- reubicar_galapagos(read_provincias(crs = 32717))
parr <- reubicar_galapagos(read_parroquias(crs = 32717))

p_parroquias <- ggplot() +
  geom_sf(data = parr, aes(fill = tipo), color = "white", linewidth = 0.04) +
  geom_sf(data = prov, fill = NA, color = azul, linewidth = 0.3) +
  marco(prov) +
  scale_fill_manual(values = c("cabecera cantonal" = "#C2410C",
                               "parroquia rural" = "#F6E7C8",
                               "zona en estudio" = "grey80"),
                    name = "Tipo de unidad") +
  labs(title = "Ecuador | Parroquias",
       subtitle = "1048 parroquias y tres zonas en estudio") +
  tema +
  theme(plot.title = element_text(hjust = 0, face = "bold", size = 14),
        plot.subtitle = element_text(hjust = 0, size = 9))

puyango <- read_parroquias(provincia = "Loja", canton = "Puyango",
                           resolucion = "alta", crs = 32717)
p_detalle <- ggplot(puyango) +
  geom_sf(aes(fill = tipo), color = azul, linewidth = 0.55) +
  geom_sf_text(aes(label = parroquia), color = azul,
               size = 2.6, fontface = "bold", check_overlap = TRUE) +
  scale_fill_manual(values = c("cabecera cantonal" = "#C2410C",
                               "parroquia rural" = "#F6E7C8"),
                    name = "Tipo de unidad") +
  labs(title = "Detalle | Puyango (Loja)",
       subtitle = "Límites y nombres parroquiales · alta resolución") +
  tema +
  theme(plot.title = element_text(hjust = 0, face = "bold", size = 14),
        plot.subtitle = element_text(hjust = 0, size = 9))

panel_parroquial <- (p_parroquias | p_detalle) +
  plot_layout(widths = c(1.55, 1), guides = "collect") &
  theme(legend.position = "bottom")

print(panel_parroquial)
# ggsave("mapa_parroquias.png", panel_parroquial, width = 15, height = 7.6, dpi = 200)
```

</details>

### 4. Galápagos: mapa nacional con recuadro

El recuadro muestra **Galápagos reubicado**, superpuesto a un mapa de cantones coloreados por número de parroquias. Es una composición **solo para visualización**, no para cálculos de área o distancias.

<img src="man/figures/README-nacional.png" width="100%" alt="Mapa temático cantonal por número de parroquias y Galápagos reubicado" />

<details>
<summary><strong>Ver y copiar el código R exacto de esta figura</strong></summary>

```r
library(geoecu)
library(ggplot2)

azul   <- "#0F2233"
dorado <- "#F2B705"

tema <- theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 13, color = azul,
                                  hjust = 0.5, margin = margin(t = 3, b = 7, l = 4, r = 4)),
        plot.subtitle = element_text(size = 9.5, color = "grey40",
                                     hjust = 0.5, margin = margin(b = 5, l = 4, r = 4)),
        legend.position = "bottom",
        legend.title = element_text(size = 9, color = "grey30"),
        legend.text = element_text(size = 8.5, color = "grey30"),
        plot.title.position = "plot",
        plot.margin = margin(t = 18, r = 20, b = 18, l = 22, unit = "pt"),
        plot.background = element_rect(fill = "white", color = NA))

marco <- function(capa) {
  geom_sf(data = marco_galapagos(capa), fill = NA, color = "grey78",
          linewidth = 0.3)
}

n_parr <- as.data.frame(table(dpa_canton = dpa$dpa_canton), stringsAsFactors = FALSE)
names(n_parr)[2] <- "parroquias"
mapa <- geoecu_unir(n_parr, "dpa_canton", "canton", crs = 32717) |>
  reubicar_galapagos()
prov <- reubicar_galapagos(read_provincias(crs = 32717))

g_nac <- ggplot() +
  geom_sf(data = mapa, aes(fill = parroquias), color = "white", linewidth = 0.12) +
  geom_sf(data = prov, fill = NA, color = azul, linewidth = 0.3) +
  marco(prov) +
  scale_fill_gradientn(colours = c("#FFF4D2", "#F2C14E", "#D9822B", "#8C3B12"),
                       trans = "log10", breaks = c(2, 5, 10, 25, 60),
                       name = "Parroquias") +
  labs(title = "Número de parroquias por cantón",
       subtitle = "geoecu_unir() + reubicar_galapagos()") +
  tema + theme(legend.position = "right",
               plot.title = element_text(hjust = 0),
               plot.subtitle = element_text(hjust = 0, family = "mono"))

print(g_nac)
# ggsave("mapa_nacional.png", g_nac, width = 9.5, height = 7.5, dpi = 200)
```

</details>

### 5. Loja: límites cantonales y parroquiales

Ejemplo de detalle con los **16 cantones y 94 parroquias de Loja**, límites cantonales resaltados y nombres de cantón. Se utilizan las capas de alta resolución.

<img src="man/figures/README-loja.png" width="100%" alt="Mapa de Loja con 16 cantones y 94 parroquias etiquetadas por cantón" />

<details>
<summary><strong>Ver y copiar el código R exacto de esta figura</strong></summary>

```r
library(geoecu)
library(ggplot2)

azul   <- "#0F2233"
dorado <- "#F2B705"

tema <- theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 13, color = azul,
                                  hjust = 0.5, margin = margin(t = 3, b = 7, l = 4, r = 4)),
        plot.subtitle = element_text(size = 9.5, color = "grey40",
                                     hjust = 0.5, margin = margin(b = 5, l = 4, r = 4)),
        legend.position = "bottom",
        legend.title = element_text(size = 9, color = "grey30"),
        legend.text = element_text(size = 8.5, color = "grey30"),
        plot.title.position = "plot",
        plot.margin = margin(t = 18, r = 20, b = 18, l = 22, unit = "pt"),
        plot.background = element_rect(fill = "white", color = NA))

marco <- function(capa) {
  geom_sf(data = marco_galapagos(capa), fill = NA, color = "grey78",
          linewidth = 0.3)
}

loja_p <- read_parroquias(provincia = "Loja", resolucion = "alta", crs = 32717)
loja_c <- read_cantones(provincia = "Loja", resolucion = "alta", crs = 32717)

loja_p$canton <- factor(loja_p$canton)
g_loja <- ggplot() +
  geom_sf(data = loja_p, aes(fill = canton), color = "white", linewidth = 0.2) +
  geom_sf(data = loja_c, fill = NA, color = azul, linewidth = 0.5) +
  geom_sf_label(data = loja_c, aes(label = canton), size = 2.3, color = azul,
                fontface = "bold", fill = scales::alpha("white", 0.8),
                linewidth = 0, label.padding = unit(0.12, "lines")) +
  scale_fill_manual(values = grDevices::hcl.colors(16, "Set 3"), guide = "none") +
  labs(title = sprintf("Provincia de Loja: %d cantones y %d parroquias",
                       nrow(loja_c), nrow(loja_p)),
       subtitle = "read_parroquias(provincia = \"Loja\", resolucion = \"alta\")") +
  tema + theme(plot.title = element_text(hjust = 0),
               plot.subtitle = element_text(hjust = 0, family = "mono"),
               plot.margin = margin(t = 18, r = 20, b = 18, l = 22, unit = "pt"))

print(g_loja)
# ggsave("mapa_loja.png", g_loja, width = 8, height = 8, dpi = 200)
```

</details>

### 6. Densidad poblacional: provincias, cantones y parroquias

Combina `area_km2` de geoecu con la **población 2026 del INEC**, disponible en el paquete hermano [pobecu](https://f-slg.github.io/pobecu/), para obtener **habitantes por km²** en los tres niveles con una **escala logarítmica común**. La población usa las divisiones del Censo 2022, así que las unidades creadas después se suman a aquella de la que se separaron: los cantones Borbón y Sevilla Don Bosco, y las parroquias Sosote, Shuar Pastaza, Juan Montalvo, La Magdalena, La Primavera y Miss Ecuador. Las cifras parroquiales son una estimación de pobecu, no oficial.

<img src="man/figures/README-densidad.png" width="100%" alt="Tres mapas de Ecuador con la densidad poblacional en habitantes por kilómetro cuadrado por provincia, cantón y parroquia, con una escala común y Galápagos en recuadro" />

<details>
<summary><strong>Ver y copiar el código R exacto de esta figura</strong></summary>

```r
# install.packages("pobecu")
library(geoecu)
library(ggplot2)
library(patchwork)

azul   <- "#0F2233"
dorado <- "#F2B705"

tema <- theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 13, color = azul,
                                  hjust = 0.5, margin = margin(t = 3, b = 7, l = 4, r = 4)),
        plot.subtitle = element_text(size = 9.5, color = "grey40",
                                     hjust = 0.5, margin = margin(b = 5, l = 4, r = 4)),
        legend.position = "bottom",
        legend.title = element_text(size = 9, color = "grey30"),
        legend.text = element_text(size = 8.5, color = "grey30"),
        plot.title.position = "plot",
        plot.margin = margin(t = 18, r = 20, b = 18, l = 22, unit = "pt"),
        plot.background = element_rect(fill = "white", color = NA))

marco <- function(capa) {
  geom_sf(data = marco_galapagos(capa), fill = NA, color = "grey78",
          linewidth = 0.3)
}

anio <- 2026
prov <- reubicar_galapagos(read_provincias(crs = 32717))
cant <- reubicar_galapagos(read_cantones(crs = 32717))
parr <- reubicar_galapagos(read_parroquias(crs = 32717))

# Habitantes por km². `grupo` es el código de la unidad en la población del
# INEC (pobecu): las unidades creadas después se suman a la de origen.
densidad <- function(capa, grupo, pob) {
  area <- tapply(capa$area_km2, grupo, sum)
  hab <- pob$poblacion[match(names(area), pob$codigo)]
  unname((hab / area)[grupo])
}

pob_prov <- pobecu::poblacion(nivel = "provincia", anio = anio)
pob_prov$codigo <- pob_prov$dpa_provin
prov$densidad <- densidad(prov, prov$dpa_provin, pob_prov)

# Borbón (0809) y Sevilla Don Bosco (1413) se separaron de Eloy Alfaro y Morona
pob_cant <- pobecu::poblacion(nivel = "canton", anio = anio)
pob_cant$codigo <- pob_cant$dpa_canton
grupo_cant <- c("0809" = "0802", "1413" = "1401")
cant$densidad <- densidad(
  cant, ifelse(cant$dpa_canton %in% names(grupo_cant),
               grupo_cant[cant$dpa_canton], cant$dpa_canton), pob_cant)

# Parroquias (estimación de pobecu, no oficial): los códigos del Censo 2022
# que cambiaron se actualizan, y las parroquias creadas después se suman a
# la parroquia de la que se separaron.
pob_parr <- pobecu::poblacion(nivel = "parroquia", anio = anio)
pob_parr$codigo <- pob_parr$dpa_parroq
anterior <- !pob_parr$codigo %in% parr$dpa_parroq
pob_parr$codigo[anterior] <- actualizar_codigo(pob_parr$codigo[anterior])
grupo_parr <- c("131251" = "131250",   # Sosote -> Rocafuerte
                "160167" = "160162",   # Shuar Pastaza -> Simón Bolívar
                "170257" = "170250",   # Juan Montalvo -> Cayambe
                "210456" = "210450",   # La Magdalena -> Shushufindi
                "210457" = "210450",   # La Primavera -> Shushufindi
                "210458" = "210450")   # Miss Ecuador -> Shushufindi
parr$densidad <- densidad(
  parr, ifelse(parr$dpa_parroq %in% names(grupo_parr),
               grupo_parr[parr$dpa_parroq], parr$dpa_parroq), pob_parr)

# Una sola escala para comparar los tres niveles
limites <- range(c(prov$densidad, cant$densidad, parr$densidad), na.rm = TRUE)
escala <- scale_fill_gradientn(
  colours = c("#FFF4D2", "#F2C14E", "#D9822B", "#8C3B12"),
  trans = "log10", limits = limites,
  breaks = c(0.1, 1, 10, 100, 1000),
  labels = c("0,1", "1", "10", "100", "1.000"),
  name = "Habitantes por km²", na.value = "grey85"
)

mapa_densidad <- function(capa, titulo, borde) {
  ggplot() +
    geom_sf(data = capa, aes(fill = densidad), color = "white",
            linewidth = borde) +
    geom_sf(data = prov, fill = NA, color = azul, linewidth = 0.3) +
    marco(prov) +
    escala +
    labs(title = titulo) +
    tema +
    theme(plot.margin = margin(t = 6, r = 6, b = 6, l = 6, unit = "pt"))
}

panel_densidad <- (mapa_densidad(prov, "Provincias", 0.15) |
                     mapa_densidad(cant, "Cantones", 0.08) |
                     mapa_densidad(parr, "Parroquias", 0.03)) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Ecuador | Densidad poblacional",
    subtitle = sprintf("Población %d (INEC, vía pobecu) / area_km2 de geoecu", anio),
    caption = paste("Escala logarítmica común · parroquias: estimación de pobecu, no oficial",
                    "· gris: zonas en estudio, sin población asignada"),
    theme = theme(plot.title = element_text(face = "bold", size = 17, color = azul),
                  plot.subtitle = element_text(size = 10, color = "grey40"),
                  plot.caption = element_text(size = 8, color = "grey45"),
                  plot.margin = margin(t = 18, r = 20, b = 12, l = 22, unit = "pt"),
                  plot.background = element_rect(fill = "white", color = NA))
  ) &
  theme(legend.position = "bottom",
        legend.title.position = "top", legend.title = element_text(hjust = 0.5),
        legend.key.width = unit(2.2, "cm"), legend.key.height = unit(0.3, "cm"))

print(panel_densidad)
# ggsave("mapa_densidad.png", panel_densidad, width = 15, height = 6.2, dpi = 200)
```

</details>

> **Nota:** `reubicar_galapagos()` altera las coordenadas únicamente para mapas con recuadro. Para mediciones espaciales utiliza las capas originales sin reubicar.

**[Consulta la guía de uso](https://f-slg.github.io/geoecu/articles/guia.html)** · **[Galería web](https://f-slg.github.io/geoecu/articles/galeria.html)** · **[Generador original de figuras](https://github.com/f-slg/geoecu/blob/main/data-raw/03_figuras_readme.R)**


## Datos

| | |
|---|---|
| **Fuente** | [Organización Territorial del Estado](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial), Comité Nacional de Límites Internos (CONALI), Ministerio de Gobierno del Ecuador. Versión del 17 de julio de 2026. Datos abiertos, licencia CC BY. |
| **Figuras** | Las imágenes de este README se generan con [`data-raw/03_figuras_readme.R`](https://github.com/f-slg/geoecu/blob/main/data-raw/03_figuras_readme.R) a partir de los datos del paquete. |
| **Procesamiento** | Cantones y provincias construidos disolviendo las parroquias por código DPA; se excluye un polígono sin código ("ISLA"); simplificación topológica con [mapshaper](https://github.com/mbloch/mapshaper) (10 m en alta, 250 m en baja); reproyección a WGS84. Scripts en [`data-raw/`](https://github.com/f-slg/geoecu/tree/main/data-raw). |
| **Cobertura** | 24 provincias, 223 cantones y 1048 parroquias (223 cabeceras cantonales y 825 rurales), más 3 zonas en estudio. |
| **Sistema de coordenadas** | WGS84 (EPSG:4326) por defecto. |

Las parroquias urbanas forman parte de su cabecera cantonal. Las
circunscripciones creadas después de la versión de origen no aparecen hasta la
siguiente actualización de datos.

## Cómo citar

Si usas geoecu en un informe, tablero, tesis o artículo, cítalo. El DOI
apunta siempre a la versión vigente en CRAN; indica la versión que usaste
(`packageVersion("geoecu")`).

> Salas Guerrero, R. F. (2026). *geoecu: Maps of the Provinces, Cantons and
> Parishes of Ecuador (Mapas de Provincias, Cantones y Parroquias del
> Ecuador)*. R package version 0.4.2.
> <https://doi.org/10.32614/CRAN.package.geoecu>

En BibTeX:

```bibtex
@Manual{geoecu,
  title  = {geoecu: Maps of the Provinces, Cantons and Parishes of Ecuador
            (Mapas de Provincias, Cantones y Parroquias del Ecuador)},
  author = {Ronald Fabricio {Salas Guerrero}},
  year   = {2026},
  note   = {R package version 0.4.2},
  doi    = {10.32614/CRAN.package.geoecu},
  url    = {https://CRAN.R-project.org/package=geoecu},
}
```

Desde R, `citation("geoecu")` devuelve la misma referencia, y en GitHub el
botón **Cite this repository** la ofrece en APA y BibTeX.

Al usar los datos, cita también la fuente, como pide el CONALI:

```
Comité Nacional de Límites Internos (CONALI), Ministerio de Gobierno del
Ecuador. Límites territoriales de la Organización Territorial del Estado
interparroquiales, aprobados por el Directorio del CONALI en sesión ordinaria
del 24 de marzo de 2022, 17 de enero de 2023 y 13 de marzo de 2026. Datos
abiertos, licencia CC BY.
```

## Contribuir

Las preguntas de uso van en [Discussions](https://github.com/f-slg/geoecu/discussions/categories/q-a),
y los errores y propuestas en [issues](https://github.com/f-slg/geoecu/issues/new/choose).
Consulta la [guía de contribución](https://github.com/f-slg/geoecu/blob/main/.github/CONTRIBUTING.md).
Este proyecto sigue un [código de conducta](https://github.com/f-slg/geoecu/blob/main/.github/CODE_OF_CONDUCT.md):
al participar, te comprometes a respetarlo.

## Licencia

El código se distribuye bajo licencia [MIT](https://github.com/f-slg/geoecu/blob/main/LICENSE.md).
Los límites de CONALI se distribuyen con licencia CC BY. Las capas temáticas
conservan las licencias y condiciones de cada fuente. [Fuentes y licencias](https://github.com/f-slg/geoecu/blob/main/inst/COPYRIGHTS)
