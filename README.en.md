# geoecu

**Mapping and spatial analysis for Ecuador in R.**

[Español](https://f-slg.github.io/geoecu/README.md) · **English**

[![CRAN](https://www.r-pkg.org/badges/version/geoecu)](https://cran.r-project.org/package=geoecu)
[![DOI](https://img.shields.io/badge/DOI-10.32614%2FCRAN.package.geoecu-0F2233.svg)](https://doi.org/10.32614/CRAN.package.geoecu)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/grand-total/geoecu)](https://cran.r-project.org/package=geoecu)
[![R-CMD-check](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml)
[![Website](https://img.shields.io/badge/docs-f--slg.github.io%2Fgeoecu-0F2233.svg)](https://f-slg.github.io/geoecu/)
[![License:
MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/f-slg/geoecu/blob/main/LICENSE.md)
[![Data: CC
BY](https://img.shields.io/badge/data-CONALI%20%C2%B7%20CC%20BY-F2B705.svg)](https://github.com/f-slg/geoecu/blob/main/inst/COPYRIGHTS)

> **About the language.** This is a translation of the Spanish README.
> The package is aimed at users in Ecuador and Latin America: function
> names, arguments, column names, messages, the reference documentation
> and the vignettes are in Spanish. See the [glossary](#glossary) below.

**geoecu** is an independent R package for **mapping and analysing
Ecuador**. It uses Political-Administrative Division (DPA) codes to join
health, population and surveillance indicators to CONALI boundaries. It
adds access to hydrology, climate and flood susceptibility layers, with
a reproducible workflow for analysing the exposure of health facilities
and roads to flooding. [Territorial Organization of the State
boundaries](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial)

## Current scope

CONALI boundaries cover **mainland Ecuador and the Galápagos Islands**.
Work at **national, provincial, cantonal or parish level**, or intersect
those boundaries with watersheds. Urban parishes are grouped into their
cantonal seat. The data catalogue lists each source’s coverage and
access method.

| Task | Data and tools |
|----|----|
| Map or join indicators | `geoecu_leer("pais")`, [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md), [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md), [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) and [`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md). |
| Explore rivers, stations and watersheds | OpenStreetMap rivers and roads, the 2017 INAMHI hydrological and meteorological station inventories, and the 2022 MAE level 5 watershed units. [`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md) measures intersections by territory. |
| Read climate and land cover | NASA POWER monthly temperature and relative humidity, CHIRPS v3 sat estimated daily rainfall and ESA WorldCover. Raster readers use `terra`. |
| Summarize flood susceptibility | The 2024 MAG map covers mainland Ecuador at 1:25,000. [`geoecu_resumir_inundaciones()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_inundaciones.md) reports area by class and territory from the source file. |
| Identify health services and roads in high-susceptibility areas | The repository workflow intersects MAG polygons with the 2026 MSP inventory and MIT state roads, then exports a GeoPackage and tables by DPA code and watershed for R and QGIS. |

The exposure analysis overlays mapped susceptibility and infrastructure.
The [H0371 watershed
pilot](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)
explores how streamflow responds to rainfall. Event-specific water
levels and flood depths require observations and models calibrated for
the watershed.

[Installation](#installation) · [Ten thematic
figures](#thematic-maps-and-analysis) · [National flood exposure
workflow](#national-flood-exposure-workflow) · [Data and
methods](https://f-slg.github.io/geoecu/articles/datos.html)

## Installation

Run this in the **R or RStudio console**. The plotting packages are
optional for reading layers but needed to reproduce the figures on this
page.

``` r

install.packages(c("geoecu", "ggplot2", "patchwork", "scales"))
library(geoecu)
library(ggplot2)
```

**Development version on GitHub.** The thematic readers and advanced
spatial analysis described here are part of development version
`0.4.2.9000`. The first command installs CRAN version 0.4.2.

``` r

install.packages("remotes")
remotes::install_github("f-slg/geoecu")
```

On first use, the geometries are downloaded from the [data
release](https://github.com/f-slg/geoecu/releases/tag/datos-v0.3.0),
verified and cached for future sessions.

**Ubuntu / Debian: sf system requirements**

`geoecu` depends on `sf`. To avoid compiling geospatial libraries on
Ubuntu, install the binary from the **shell** before installing the R
package:

``` bash
sudo apt update
sudo apt install r-cran-sf
```

If you build `sf` from source, the system dependencies include
`libgdal-dev`, `libgeos-dev`, `libproj-dev`, `libudunits2-dev` and
`libssl-dev`.

## First map

``` r

library(geoecu)
library(ggplot2)

provincias <- read_provincias()
ggplot(provincias) +
  geom_sf(fill = "#DCEAF2", color = "#0F2233", linewidth = 0.25) +
  labs(title = "Provinces of Ecuador") +
  theme_void()
```

## Features

- **Up-to-date data**: 24 provinces, 223 cantons and 1,048 parishes
  according to the Territorial Organization of the State of 17 July 2026
  (including the new canton of Borbón and the parish of Miss Ecuador).
- The three levels **nest exactly**: each canton is the union of its
  parishes and each province the union of its cantons, with no gaps or
  overlaps.
- Two resolutions: `"baja"` (low, 3 MB, for maps, bulletins and Shiny
  dashboards) and `"alta"` (high, 39 MB, for spatial analysis).
- Filters by **name or code**, ignoring accents and case, with
  suggestions when a name does not exist or is ambiguous.
- Joins your tables by DPA code even when the codes come from Excel
  without leading zeros.
- National maps with **Galápagos relocated** next to the mainland.
- Converts codes from earlier DPA versions (urban parishes, the former
  Eloy Alfaro canton) with
  [`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md).
- One-time download, verified and cached; works offline afterwards.

📖 **Documentation (Spanish):** [User
guide](https://f-slg.github.io/geoecu/articles/guia.html) · [Full
gallery](https://f-slg.github.io/geoecu/articles/galeria.html) · [Data
source](https://f-slg.github.io/geoecu/articles/datos.html) ·
[Functions](https://f-slg.github.io/geoecu/reference/)

## Queries and joining your own data

### Read by province, canton and type

``` r

library(geoecu)

read_cantones(provincia = "Loja")
read_parroquias(canton = "Puyango", tipo = "rural")
read_parroquias(provincia = "Loja", resolucion = "alta")

# Projected CRS for spatial analysis in Loja
read_cantones(provincia = "Loja", crs = 32717)
```

Each layer is an `sf` object with DPA codes and the area `area_km2`:

| Layer | Main columns |
|----|----|
| [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_provin`, `provincia`, `tipo`, `area_km2` |
| [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_canton`, `canton`, `dpa_provin`, `provincia`, `area_km2` |
| [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_parroq`, `parroquia`, `tipo`, `dpa_canton`, `canton`, `area_km2` |

`area_km2` is the area in km², computed on the WGS84 ellipsoid from the
high-resolution layer. Use it rather than
[`sf::st_area()`](https://r-spatial.github.io/sf/reference/geos_measures.html)
on the WGS84 layer, which works on a sphere and gives areas 0.45%
larger.

### Explore thematic layers

``` r

geoecu_capas()
places <- geoecu_leer("localidades", provincia = "Loja")
```

The package includes 37 [Natural
Earth](https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-populated-places/)
places for national maps. To read health facilities, extract
`20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv` from the [IEDG
download](https://www.iedg.gob.ec/servicios/descargas/) and pass its
path as the `archivo` argument to
`geoecu_leer("establecimientos_salud", ...)`.

The [full catalogue in
Spanish](https://github.com/f-slg/geoecu#cat%C3%A1logo-de-capas-y-modos-de-acceso)
lists administrative boundaries, Natural Earth and geoBoundaries
references, OpenStreetMap, INAMHI, MAE, NASA POWER, CHIRPS, ESA
WorldCover, MSP and MAG. Use `archivo` for local inputs,
`recortar = TRUE` to clip thematic vectors and `actualizar = TRUE` for
supported dynamic sources. Raster readers require `terra` and return
`SpatRaster` objects.

### Join a table by DPA code

This example uses **made-up demonstration data**. Replace `datos_demo`
with your own table before interpreting any result.

``` r

library(geoecu)
library(ggplot2)

# Made-up data, only to test the join (NOT real cases)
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
                      na.value = "grey90", name = "Example") +
  labs(title = "DPA join demo: Loja",
       subtitle = "Made-up data; not observed events") +
  theme_void()
```

Cantons without data get `NA`. Before making epidemiological maps,
aggregate events to the same territorial level and check the code
matching.

If your table has columns named like those of the layer (for example
`tipo`, `canton` or `provincia`), since version 0.4.2 they are kept with
the suffix `_datos`, with a warning. In version 0.4.1 and earlier those
columns were dropped silently: if you use one of them, rename them
before joining.

### DPA catalogue, search and cleaning

``` r

head(dpa)
buscar_dpa("arenal")
buscar_dpa("puyango", nivel = "canton")
formatear_codigo(c(701, 1101), "canton")
normalizar_nombre("Cañar ")
```

[`formatear_codigo()`](https://f-slg.github.io/geoecu/reference/formatear_codigo.md)
restores leading zeros and returns `NA`, with a warning, when a value
cannot be a code of the given level (for example `"01"` as a canton).

### Codes from earlier versions

Since version 0.4.0, urban parishes are part of their **cantonal seat**
(*cabecera cantonal*). To update codes from earlier versions and review
the equivalences:

``` r

actualizar_codigo(c("010101", "080253"))
subset(dpa_equivalencias, cambio == "código distinto")
```

[`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md)
warns when an earlier parish was split among several current ones, and
when it keeps a current code whose territory changed substantially (for
example `170250`, Cayambe, from which Juan Montalvo was separated).
After converting, aggregate your data by the new code.

### Offline use

``` r

# Where the downloaded layers are stored
geoecu_cache_dir()
geoecu_datos_disponibles()

# If you have your own GeoPackages, point to an existing folder:
# geoecu_usar_carpeta("~/datos/geoecu")
```

Each file is checked against a checksum when it is downloaded and the
first time it is used in a session: an incomplete file is downloaded
again.
[`geoecu_limpiar_cache()`](https://f-slg.github.io/geoecu/reference/geoecu_limpiar_cache.md)
deletes the downloaded layers.

## National flood exposure workflow

The workflow combines the 2024 MAG susceptibility map, the July 2026 MSP
inventory, the 2026 MIT state road network, CONALI boundaries and MAE
watersheds. Its outputs include national totals, summaries for each DPA
level and **570 watershed records**, and detailed spatial layers. Local
IGM reference layers can be supplied as inputs. [MSP and MIT
inventories](https://www.iedg.gob.ec/servicios/descargas/) · [MAG
susceptibility
map](https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000)

The **12 December 2026** run intersected high-susceptibility areas with
**32 fixed facilities**, **8 recorded locations of mobile units** and
**454.78 km of state roads**. It records **2,032 locations** as *Not
applicable* and 14 locations in Galápagos outside MAG coverage. These
are mapped exposure indicators for planning field verification.

Use the official MAG ZIP to summarize susceptibility areas in R.
Omitting filters reports the full country, including areas outside the
source map’s coverage.

``` r

library(geoecu)

archivo_mag <- "path/to/shp_susceptibilidad_inundaciones_2024.zip"
areas <- geoecu_resumir_inundaciones(
  archivo = archivo_mag,
  provincia = "Los Ríos",
  nivel = c("provincia", "canton", "parroquia")
)
subset(areas, clase == "ALTA")
```

The [national workflow
script](https://github.com/f-slg/geoecu/blob/main/data-raw/19_exposicion_inundaciones_ecuador.py)
writes the infrastructure results to
`data-raw/build/exposicion-inundaciones-ecuador/`. Open
`exposicion_inundaciones_ecuador.qgz` alongside
`ecuador_exposicion_inundaciones.gpkg` in QGIS. In R, read
`resumen_dpa.csv` with `codigo_dpa` as character text to preserve
leading zeros. [Input data and reproduction instructions in
Spanish](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

## Thematic maps and analysis

Ten figures based on Ecuadorian data, from city detail to national and
watershed analysis. Each figure identifies its sources, units and date.
[Figure
generator](https://github.com/f-slg/geoecu/blob/main/data-raw/21_figuras_tematicas.R)
· [Inputs and reproduction steps in
Spanish](https://f-slg.github.io/geoecu/articles/datos.html#figuras-tematicas)

### Reference boundaries, populated places and canton detail

![Mainland Ecuador with populated places and reference boundaries,
alongside Puyango with CONALI parishes and the geoBoundaries ADM2
outline.](reference/figures/README-referencias.png)

CONALI supplies official DPA geometries and join keys. Natural Earth
adds a national reference outline and 37 selected populated places.
geoBoundaries provides ADM0, ADM1 and ADM2 summaries. The Puyango detail
shows how these sources appear when they are overlaid. [Natural
Earth](https://www.naturalearthdata.com/) · [geoBoundaries gbOpen
Ecuador](https://github.com/wmgeolab/geoBoundaries/tree/8ce2700661a28ee944350e2b329bbabb58d2ff83/releaseData/gbOpen/ECU)

### Hydrography, stations and watersheds

![Mainland map of MAE watersheds and INAMHI stations. Bars show H0371
area in five cantons.](reference/figures/README-hidrografia.png)

MAE polygons represent level 5 units. INAMHI points identify sites in
the **2017** inventory. The bars show how much of the preliminary H0371
watershed falls in each canton.
[`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md)
also reports national, provincial and parish intersections. Delineate
the upstream area at the outlet to study a specific river reach.
[INAMHI](https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/) ·
[MAE watershed
units](https://www.arcgis.com/home/item.html?id=5c24bfc422e84d1aacc8c988a0a768b6)

### Rivers, roads, buildings and points of interest

![Map of Loja with blue waterways, ochre roads, grey buildings and green
points of interest.](reference/figures/README-osm-loja.png)

All four OpenStreetMap layers come from one Ecuador extract. The map
shows the urban centre of Loja. DPA filters work for roads and
waterways. Buildings and points of interest require a province, canton
or parish filter. [Data © OpenStreetMap
contributors](https://www.openstreetmap.org/copyright) · [Geofabrik
extract](https://download.geofabrik.de/south-america/ecuador.html)

### Temperature, relative humidity and rainfall

![Monthly temperature and relative humidity near H0371, with a CHIRPS
rainfall map for 5 December 2026.](reference/figures/README-clima.png)

NASA POWER provides twelve monthly layers per variable. The curves use
the 2001–2025 climatology. `humedad_aire_power` is relative **air**
humidity at 2 m. The map overlays a daily preliminary CHIRPS v3 sat
estimate with H0371. For daily time series, record the date and whether
you used the preliminary or final product. [NASA
POWER](https://power.larc.nasa.gov/docs/services/api/temporal/climatology/)
· [CHIRPS v3](https://www.chc.ucsb.edu/data/chirps3)

### Land cover and historical mapping

![WorldCover 2021 map of H0371 with bars for broad MAE land-cover
classes in 2014 and 2016.](reference/figures/README-cobertura-suelo.png)

The pilot clips WorldCover 2021 to the watershed and resamples it to
about **100 m**. A territory filter enables the **10 m** product. The
bars summarize broad classes in the **1:100,000** historical MAE maps.
Estimates of change require matching class definitions, methods and
scale. [ESA WorldCover](https://esa-worldcover.org/en/data-access) ·
[MAE forest monitoring](https://snmb.ambiente.gob.ec/snmb/?page_id=713)

### Flood susceptibility by territory

![Map of the share of each province in the high class, Galápagos in
grey, and bars showing high-class area by
province.](reference/figures/README-susceptibilidad.png)

The map uses the **total area of each province** as its denominator. The
bars show absolute areas in km². With the MAG ZIP,
[`geoecu_resumir_inundaciones()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_inundaciones.md)
reports the original classes and unmapped area, including Galápagos. The
1:25,000 scale supports territorial planning. [MAG 2024
map](https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000)

### Health facilities and state roads

![Provincial bars for fixed health facilities and kilometres of state
roads in the high class.](reference/figures/README-exposicion.png)

The health chart counts **fixed facilities**. The workflow also records
**8 mobile-unit locations** in the high class and distinguishes *Not
applicable* from *Outside map coverage*. Road lengths refer to MIT
segments within the high class. Outputs include DPA and MAE summaries
and QGIS layers. Local IGM layers can be added as historical context.
[MSP and MIT inventories](https://www.iedg.gob.ec/servicios/descargas/)
· [Reproduce the national
workflow](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

### Health facilities and access routes in H0371

![H0371 watershed with high-susceptibility polygons, MSP facilities and
the E491. An inset zooms in on 24 de Mayo in
Montalvo.](reference/figures/README-h0371-exposicion.png)

The map shows **24 de Mayo** and **Estero de la Plata** in the watershed
and zooms in on the **E491** near Montalvo. The health district should
verify the recorded Estero de la Plata coordinates. The overlay helps
prioritize access checks and continuity of care. [MSP and MIT
inventories](https://www.iedg.gob.ec/servicios/descargas/) · [Workflow
and QGIS
outputs](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

### Recorded river levels and estimated rainfall at H0371

![Highest available hourly water level per day and CHIRPS rainfall for
two 2026 episodes at H0371.](reference/figures/README-h0371-eventos.png)

Daily maxima use the hourly INAMHI readings available on each day.
Rainfall is the CHIRPS daily basin estimate. A cross marks a day with no
rainfall data. The pilot preserves missing hours and includes nearby
rain gauges and daily discharge values from ERFEN bulletins. [INAMHI
viewer](https://inamhi.gob.ec/visor/) · [Pilot
observations](https://f-slg.github.io/geoecu/articles/datos.html#dos-episodios-observados-de-2026)

### Streamflow simulation and rainfall sensitivity

![Observed H0371 streamflow and two 2016 simulations with baseline
rainfall and 20 percent additional
rainfall.](reference/figures/README-h0371-simulacion.png)

The linear-reservoir model uses five-day rainfall totals. On the 2016
evaluation set, its RMSE was **45.6 m³/s**, compared with **44.0 m³/s**
when repeating the previous discharge. Adding 20% rainfall increased the
simulated peak from **233.8 to 280.3 m³/s**. Event-specific stages,
flood depths and warnings require local calibration and observations.
[Pilot methods and
results](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)

## Reproduce the same figures in R

Run from the repository root with the development package installed. The
generator uses the inputs and plot settings of the published figures.
Save a separate copy to compare with the PNGs in `man/figures/`. [Inputs
and reproduction
instructions](https://f-slg.github.io/geoecu/articles/datos.html#figuras-tematicas)

``` r

source("data-raw/21_figuras_tematicas.R", encoding = "UTF-8")
figuras_tematicas(c("referencias", "h0371-exposicion"), salida = "my_maps")
```

From a terminal, use `Rscript data-raw/21_figuras_tematicas.R --listar`
for all figure IDs. With no figure IDs, the script renders all ten.
Exact PNG comparison also depends on source editions, R, graphic
libraries and system fonts. [Worked use cases in
Spanish](https://github.com/f-slg/geoecu#casos-de-uso-paso-a-paso)

## Map gallery

All figures are built from the CONALI open data shipped with `geoecu`;
the last one adds INEC population figures through the sister package
[pobecu](https://f-slg.github.io/pobecu/). The fully reproducible R code
for each figure (labels in Spanish) is in the [Spanish
README](https://f-slg.github.io/geoecu/README.html#galer%C3%ADa-de-mapas-y-c%C3%B3digo-reproducible)
and the [web
gallery](https://f-slg.github.io/geoecu/articles/galeria.html).

| Level | Main function | Coverage |
|----|----|----|
| Provinces | [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | 24 provinces + 1 area under study |
| Cantons | [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | 223 cantons + 2 areas under study |
| Parishes | [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | 1,048 parishes + 3 areas under study |

“Areas under study” (*zonas en estudio*) are territories whose
jurisdiction has not yet been settled.

### 1. Provinces by natural region

![Map of Ecuador's 24 provinces coloured by natural region (Coast,
Highlands, Amazon, Insular), with Galápagos in an
inset](reference/figures/README-provincias.png)

### 2. Cantons by number of parishes (log scale)

![National map of cantons coloured by number of parishes, with
provincial boundaries and
Galápagos](reference/figures/README-cantones.png)

### 3. Parishes nationwide and detail of Puyango (Loja)

![National map of parishes by type and close-up of Puyango, Loja, with
parish labels](reference/figures/README-parroquias.png)

### 4. National map with Galápagos inset

![Thematic map of cantons by number of parishes with Galápagos
relocated](reference/figures/README-nacional.png)

### 5. Loja: cantonal and parish boundaries

![Map of Loja province with 16 cantons and 94
parishes](reference/figures/README-loja.png)

### 6. Population density by province, canton and parish

Combines `area_km2` from geoecu with the **2026 INEC population** from
[pobecu](https://f-slg.github.io/pobecu/) to obtain **inhabitants per
km²** on a **common log scale**. Population uses the 2022 Census units,
so units created afterwards are added to the unit they split from.
Parish figures are pobecu estimates, not official.

![Three maps of Ecuador showing population density per km² by province,
canton and parish on a common
scale](reference/figures/README-densidad.png)

> **Note:**
> [`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md)
> changes coordinates only for inset maps. For spatial measurements use
> the original, unrelocated layers.

## Glossary

| Spanish | English |
|----|----|
| `provincia`, `canton`, `parroquia` | province, canton (municipality), parish |
| `cabecera cantonal` / `parroquia rural` | cantonal seat (urban) / rural parish |
| [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md), [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md), [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | read the layer for each level |
| [`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md) | join your table to a layer by DPA code |
| [`buscar_dpa()`](https://f-slg.github.io/geoecu/reference/buscar_dpa.md) | search the DPA catalogue by name |
| [`formatear_codigo()`](https://f-slg.github.io/geoecu/reference/formatear_codigo.md) | pad codes with leading zeros |
| [`normalizar_nombre()`](https://f-slg.github.io/geoecu/reference/normalizar_nombre.md) | normalise names (accents, case, spaces) |
| [`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md) | convert codes from earlier DPA versions |
| [`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md) / [`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md) | catalogue and read administrative and thematic layers |
| [`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md) | intersect watersheds with DPA boundaries |
| [`geoecu_resumir_inundaciones()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_inundaciones.md) | summarize flood susceptibility area by territory |
| [`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md), [`marco_galapagos()`](https://f-slg.github.io/geoecu/reference/marco_galapagos.md) | relocate Galápagos / draw its inset frame |
| [`geoecu_cache_dir()`](https://f-slg.github.io/geoecu/reference/geoecu_cache_dir.md), [`geoecu_limpiar_cache()`](https://f-slg.github.io/geoecu/reference/geoecu_limpiar_cache.md) | cache location / clear the cache |
| [`geoecu_usar_carpeta()`](https://f-slg.github.io/geoecu/reference/geoecu_usar_carpeta.md) | use a local folder of GeoPackages |
| `resolucion = "baja" / "alta"` | low / high resolution |

## Data

|  |  |
|----|----|
| **Source** | [Territorial Organization of the State](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial), National Committee of Internal Boundaries (CONALI), Ministry of Government of Ecuador. Version of 17 July 2026. Open data, CC BY licence. |
| **Processing** | Cantons and provinces built by dissolving parishes by DPA code; one polygon without a code (“ISLA”) is excluded; topological simplification with [mapshaper](https://github.com/mbloch/mapshaper) (10 m high, 250 m low); reprojected to WGS84. Scripts in [`data-raw/`](https://github.com/f-slg/geoecu/tree/main/data-raw). |
| **Coverage** | 24 provinces, 223 cantons and 1,048 parishes (223 cantonal seats and 825 rural), plus 3 areas under study. |
| **CRS** | WGS84 (EPSG:4326) by default. |

## Citation

If you use geoecu in a report, dashboard, thesis or paper, please cite
it. The DOI always resolves to the current CRAN version; state the
version you used (`packageVersion("geoecu")`).

> Salas Guerrero, R. F. (2026). *geoecu: Maps of the Provinces, Cantons
> and Parishes of Ecuador (Mapas de Provincias, Cantones y Parroquias
> del Ecuador)*. R package version 0.4.2.
> <https://doi.org/10.32614/CRAN.package.geoecu>

BibTeX:

``` bibtex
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

From R, `citation("geoecu")` returns the same reference, and on GitHub
the **Cite this repository** button offers it in APA and BibTeX.

When using the data, please also cite the source, as CONALI requests:

    Comité Nacional de Límites Internos (CONALI), Ministerio de Gobierno del
    Ecuador. Límites territoriales de la Organización Territorial del Estado
    interparroquiales, aprobados por el Directorio del CONALI en sesión ordinaria
    del 24 de marzo de 2022, 17 de enero de 2023 y 13 de marzo de 2026. Datos
    abiertos, licencia CC BY.

## Contributing

Questions go to
[Discussions](https://github.com/f-slg/geoecu/discussions/categories/q-a),
bugs and proposals to
[issues](https://github.com/f-slg/geoecu/issues/new/choose) (English or
Spanish are both welcome). See the [contributing
guide](https://github.com/f-slg/geoecu/blob/main/.github/CONTRIBUTING.md)
and the [code of
conduct](https://github.com/f-slg/geoecu/blob/main/.github/CODE_OF_CONDUCT.md).

## License

The code is licensed under
[MIT](https://github.com/f-slg/geoecu/blob/main/LICENSE.md). CONALI
boundaries use CC BY. Thematic layers retain their sources’ licences and
terms. [Sources and
licences](https://github.com/f-slg/geoecu/blob/main/inst/COPYRIGHTS)
