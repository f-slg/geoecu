# geoecu

**Mapping and territorial analysis for Ecuador in R.**

[![CRAN
version](https://www.r-pkg.org/badges/version/geoecu)](https://CRAN.R-project.org/package=geoecu)
[![R CMD
check](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml)
[![DOI](https://img.shields.io/badge/DOI-10.32614%2FCRAN.package.geoecu-0F2233.svg)](https://doi.org/10.32614/CRAN.package.geoecu)

Read CONALI boundaries as `sf` objects and join them to health,
population or other indicators by Political-Administrative Division
(DPA) code. The data cover mainland Ecuador and the Galápagos Islands.

[Versions](#version-scope) · [Installation](#installation) · [Technical
note](#test-the-github-version-before-cran) · [First map](#first-map) ·
[DPA joins](#queries-and-joining-your-own-data) · [Thematic
layers](#thematic-layers) · [Watersheds and
rainfall](#watersheds-and-rainfall) · [Flood
exposure](#national-flood-exposure-workflow) ·
[QGIS](#clip-layers-and-export-them-to-qgis) · [Gallery](#map-gallery) ·
[Español](https://f-slg.github.io/geoecu/)

![Ecuador by natural region, canton and parish, with Galápagos shown in
insets.](reference/figures/README-niveles.png)

Ecuador by natural region, canton and parish, with Galápagos shown in
insets.

## Version scope

**Release candidate 0.5.0-rc1** is available on GitHub for testing. R
displays `0.4.99.1` so the final `0.5.0` will sort above this build. The
stable release on CRAN is `0.4.2`.

| Version | What you can do | First example |
|----|----|----|
| **CRAN 0.4.2** | Read CONALI boundaries as `sf` objects, clean and update DPA codes, join indicators, and make maps with a Galápagos inset. | [First map of Loja](#first-map) |
| **CRAN 0.4.2 + pobecu 0.4.0** | Join official population and surface area for the same territorial unit. | [Density in Cotopaxi](#join-population-projections-to-canton-boundaries) |
| **GitHub 0.5.0-rc1** | Inspect the layer catalogue, read the national boundary, select a parish, clip thematic layers, calculate watershed rainfall and coverage, and summarise flood susceptibility. | [Thematic layers and access](#thematic-layers) |

Vector layers are `sf` objects. Raster readers return `SpatRaster`
objects and require `terra`.

## Installation

Run this in R or RStudio for boundaries, the DPA catalogue, joins and
mapping.

``` r

install.packages("geoecu")
```

**Test the release candidate and thematic layers**

The development version adds hydrology, climate, land cover, health
facility and flood susceptibility layers.

``` r

install.packages("remotes")
remotes::install_github("f-slg/geoecu", ref = "v0.5.0-rc1")

# Required for raster layers
install.packages("terra")
```

On first use, the selected CONALI GeoPackage is downloaded, verified and
cached. To reuse local files, point
[`geoecu_usar_carpeta()`](https://f-slg.github.io/geoecu/reference/geoecu_usar_carpeta.md)
to their folder. [CONALI
GeoPackages](https://github.com/f-slg/geoecu/releases/tag/datos-v0.3.0)

**Installing sf on Ubuntu or Debian**

Run `sudo apt install r-cran-sf` in your system terminal to install
`sf`. Building `sf` from source requires the GDAL, GEOS, PROJ and
UDUNITS2 development libraries.

## First map

Read the cantons of Loja by name and plot them using base R.

``` r

library(geoecu)

loja <- read_cantones(provincia = "Loja")
plot(sf::st_geometry(loja), col = "#DCEAF2", border = "#153346",
     main = "Cantons of Loja")
```

| Level | Function | DPA column |
|----|----|----|
| Province | [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_provin` |
| Canton | [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_canton` |
| Parish | [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md) | `dpa_parroq` |

The national layers contain 24 provinces, 223 cantons and 1,048 parish
units. The readers return **25, 225 and 1,051 rows** because they also
include one, two and three areas under study, respectively. Keep those
polygons for a continuous map. Use
`subset(layer, tipo != "zona en estudio")` to count administrative
units. Missing indicators stay `NA`.

Use `resolucion = "baja"` (3 MB) for maps and dashboards or
`resolucion = "alta"` (39 MB) for detailed spatial analysis. Geometry
uses WGS84 (EPSG:4326) by default. `area_km2` is calculated on the
ellipsoid from the high-resolution data.

### Look up La Victoria by name or parish code

This example uses
[`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
from **GitHub 0.5.0-rc1**. With CRAN 0.4.2, read the high-resolution
layer with `read_parroquias(canton = "Pujilí", resolucion = "alta")` and
select `dpa_parroq == "050455"`.

``` r

library(geoecu)

victoria <- geoecu_leer("parroquias", canton = "Pujilí",
                        parroquia = "La Victoria", resolucion = "alta")
by_code <- geoecu_leer("parroquias", parroquia = "050455", resolucion = "alta")
stopifnot(nrow(victoria) == 1L, identical(victoria, by_code))
sf::st_drop_geometry(victoria)[c("dpa_parroq", "tipo", "area_km2")]
```

The CONALI layer identifies rural La Victoria with code `050455` and an
area of **18.64 km²**. Keep leading zeros when importing codes. Choose
an equal-area CRS such as EPSG:6933 to measure area intersections.

## Queries and joining your own data

[`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md)
matches a table by DPA code and retains cantons with missing
observations. The values below are fictional.

``` r

library(geoecu)

indicators <- data.frame(
  code = c("1101", "1102", "1110"),
  events = c(12, 4, 7)
)

map <- geoecu_unir(indicators, codigo = "code", nivel = "canton",
                   provincia = "Loja")
plot(map["events"], main = "Loja | Demonstration data")
```

Find codes with
[`buscar_dpa()`](https://f-slg.github.io/geoecu/reference/buscar_dpa.md),
restore leading zeros with
[`formatear_codigo()`](https://f-slg.github.io/geoecu/reference/formatear_codigo.md),
and look up older codes with
[`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md)
and `dpa_equivalencias`. Function names and documentation are in
Spanish.
[Glossary](https://f-slg.github.io/geoecu/EXAMPLES.html#glossary) ·
[User guide](https://f-slg.github.io/geoecu/articles/guia.html)

### Join population projections to canton boundaries

Install `pobecu` with `install.packages("pobecu")`. For INEC population
and density, use
[`pobecu::pob_mapa()`](https://f-slg.github.io/pobecu/reference/pob_mapa.html).
It combines CONALI 2026 polygons into 2022 Census units before computing
the denominator in km². A matching DPA code alone cannot establish that
the boundaries still coincide. Use
[`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md)
for indicators already tabulated on CONALI boundaries.

``` r

# CRAN packages geoecu 0.4.2 and pobecu 0.4.0
density <- pobecu::pob_mapa("canton", provincia = "Cotopaxi", anio = 2026,
                            resolucion = "alta", crs = 32717)
stopifnot(nrow(density) == 7L, !anyNA(density$densidad))
sf::st_drop_geometry(density)[c("dpa_canton", "canton", "poblacion",
                               "area_km2", "densidad")]
plot(density["densidad"], main = "Cotopaxi | Residents per km², 2026")
```

Pujilí (`0504`) has a projected population of **68,149** on 1,328.49
km², or **51.3 residents per km²**. The figure uses high-resolution
areas.

![Map and bar chart of population density in Cotopaxi’s seven cantons in
2026, in residents per square kilometre. Two-digit map labels are the
endings of canton DPA
codes.](reference/figures/README-densidad-cotopaxi-en.png)

Map and bar chart of population density in Cotopaxi’s seven cantons in
2026, in residents per square kilometre. Two-digit map labels are the
endings of canton DPA codes.

### A rate for Eloy Alfaro including Borbón

In 2026 the projected 52,520 residents of census canton `0802`
correspond to 4,477.30 km², including Borbón. The resulting density is
11.73 residents per km². Using only the current `0802` polygon would
give 112.94. Sevilla Don Bosco (`1413`) likewise belongs to Morona
(`1401`) for census comparisons. Group the full set of polygons before
filtering.

The example below uses **synthetic 2025 cases**, one count per source
canton and year. A missing count keeps the combined rate unknown.

``` r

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

Borbón (`0809`) and Eloy Alfaro (`0802`) yield 25 cases for 52,040
residents, or **48.04 per 100,000** in 2025. [Code
harmonisation](https://github.com/f-slg/pobecu/blob/main/README.en.md#territorial-codes-and-maps-with-geoecu)
· [Density at all three
levels](https://github.com/f-slg/geoecu/blob/main/EXAMPLES.md#6-population-density-by-province-canton-and-parish)
· [Figure
script](https://github.com/f-slg/geoecu/blob/main/data-raw/22_figura_densidad_cotopaxi.R)

## Test the GitHub version before CRAN

The technical note for `geoecu` 0.4.2.9000 shows how to overlay the
H0371 watershed on canton boundaries and join `pobecu` population
projections to a map by DPA code. It covers clipped waterways,
area-weighted rainfall, flood susceptibility overlays and review of MSP
codes.

![Map of the preliminary H0371 watershed boundary overlaid on canton
boundaries in Bolívar and Los
Ríos.](reference/figures/README-nota-tecnica.jpg)

[Read the technical note in Spanish
(PDF)](https://github.com/f-slg/geoecu/blob/main/difusion/geoecu-nota-tecnica.pdf)

## Thematic layers

In the development version,
[`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
lists sources, dates, coverage and local availability.
[`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
reads the selected layer.

| Layer | Typical access | Scale or coverage |
|----|----|----|
| CONALI boundaries | Downloaded and cached on first use. Local GeoPackages are supported. | July 2026 DPA, in two resolutions. |
| Natural Earth and geoBoundaries | The `localidades` selection is bundled. Other layers are external references. | Context for general maps. |
| MAE watersheds, INAMHI stations and OSM | External sources. Check the catalogue and supply `archivo` for a fixed local copy. | INAMHI is a 2017 inventory. Record the date of any OSM PBF used. |
| NASA POWER, CHIRPS and WorldCover | External products. Install `terra` to work with rasters. | Monthly climatology, daily rainfall estimates and 2021 land cover, respectively. |
| MSP facilities and MAG susceptibility | Supply the MSP CSV and the MAG ZIP or equivalent. | The 1:25,000 MAG map covers mainland Ecuador. |

Use `archivo` for local inputs and `recortar = TRUE` to clip them
against CONALI boundaries. For the MSP inventory, the default filter
uses published DPA codes. Coordinate-based selection with
`recortar = TRUE` retains those original codes. [Data and
methodology](https://f-slg.github.io/geoecu/articles/datos.html)

### Check availability, coverage and scale

``` r

layers <- geoecu_capas()
subset(layers, capa %in% c("cuencas_mae_n5", "precipitacion_chirps",
                           "susceptibilidad_inundaciones"),
       select = c(capa, fuente, fecha_datos, cobertura, detalle_espacial,
                  acceso, disponible))
```

| Use | Source and access |
|----|----|
| Administrative analysis | Use the July 2026 CONALI boundaries at high resolution. |
| Roads, rivers, buildings and places | OpenStreetMap via a Geofabrik extract. Supply a local PBF or let geoecu download it. |
| Hydrology | MAE level 5 units from 2022 and the 2017 INAMHI station inventories. |
| Daily rainfall and monthly climatology | CHIRPS v3 sat and NASA POWER. Specify date and product for rainfall. |
| Land cover | ESA WorldCover 2021. Select a study area for the 10 m product. |
| Susceptibility and facilities | Supply the MAG 2024 ZIP and the MSP inventory CSV. Check records outside mapped coverage. |

## Watersheds and rainfall

### Measure watershed area by canton

**GitHub 0.5.0-rc1.** The example can download the MAE watershed layer.
The H0371 results require the pilot’s own GeoPackage.

[`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md)
accepts polygons with a defined CRS and unique IDs. It returns
intersection area, total watershed area and its share for each DPA code.

``` r

library(geoecu)

basins <- geoecu_leer("cuencas_mae_n5", provincia = "Los Ríos")
areas <- geoecu_cruzar_cuencas(basins, codigo = "FID", nivel = "canton")
head(areas[c("id_cuenca", "codigo_dpa", "territorio",
             "superficie_interseccion_km2", "porcentaje_cuenca")])
```

The preliminary H0371 watershed at San Pablo en Palmar covers **1,206.3
km²** across five cantons and 13 parishes. Bolívar accounts for
**65.65%** and Los Ríos for **34.35%**. The pilot GeoPackage uses the
`estacion` column as its unique ID. [Pilot inputs and
methods](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)

View the watershed map and canton intersections

![Watersheds and hydrological stations in Ecuador, with bars showing
H0371 watershed area by
canton.](reference/figures/README-hidrografia.png)

### Compute area-weighted mean rainfall

**GitHub 0.5.0-rc1 + terra.** Run this example from the repository root
with the pilot GeoPackage and the dated CHIRPS raster.

Use the pilot GeoPackage and the December 5, 2026 preliminary CHIRPS v3
sat GeoTIFF, following the linked pilot instructions. Weight rainfall by
the part of each cell inside the watershed.

``` r

library(geoecu)

basin <- sf::st_read("data-raw/build/piloto-h0371/h0371_cuenca_preliminar.gpkg",
                     layer = "cuenca", quiet = TRUE)
file <- file.path("data-raw/insumos/piloto-h0371/chirps-diario-prelim",
                  "chirps-v3.0.prelim.2026.12.05.tif")
rain <- geoecu_leer("precipitacion_chirps", archivo = file,
                    fecha = "2026-12-05", preliminar = TRUE)
geoecu_resumir_precipitacion(rain, basin)
```

The reader checks the date and product in standard CHIRPS filenames.
`fraccion_con_datos` compares the area with valid values to the **whole
watershed**, including any part beyond the raster extent. With partial
coverage the mean describes only the observed area. Without data it is
`NA`.

The result is **50.59 mm** for the preliminary watershed, with data for
its full area. CHIRPS provides daily estimates on a 0.05-degree grid.
Use station records and subdaily products for studies of rapid rises.
[CHIRPS v3 product](https://www.chc.ucsb.edu/data/chirps3)

## National flood exposure workflow

The repository workflow intersects the MAG 2024 susceptibility map with
the 2026 MSP facility inventory and MIT state roads. It produces tables
for R and spatial layers for QGIS by province, canton, parish and
watershed.

In the **12 December 2026** run, high-susceptibility areas intersected
**32 fixed facilities**, **8 recorded mobile-unit locations** and
**454.78 km of state roads**. For 840 of 2,671 locations, the
coordinate-based parish differed from the parish recorded by MSP. Both
codes are included in the output.

Of the 2,671 locations, 625 have a susceptibility class, 2,032 are
marked “Not applicable” and 14 fall outside map coverage. Of the 840
discrepancies, 821 involve MSP codes absent from the CONALI catalogue.
Check code versions before interpreting differences as coordinate
errors.

[Inputs, coverage and reproducible
workflow](https://f-slg.github.io/geoecu/EXAMPLES.html#national-flood-exposure-workflow)

### Summarize susceptibility classes in a selected territory

**GitHub 0.5.0-rc1 + local MAG file.** The example reads a copy of the
provider’s map.

The MAG 2024 map covers mainland Ecuador at 1:25,000. Supply the
official ZIP, select a territory, and check the area and percentage for
each class, including any area without source coverage.

``` r

library(geoecu)

mag <- "path/to/shp_susceptibilidad_inundaciones_2024.zip"
areas <- geoecu_resumir_inundaciones(archivo = mag, provincia = "Los Ríos",
                                     canton = "Montalvo", nivel = "canton")
head(areas)
```

High susceptibility describes a mapped terrain class. Event extent and
depth require event observations and hydraulic modelling. The national
workflow keeps both the published MSP code and the spatial assignment so
that differences can be reviewed. [Workflow and
outputs](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

View facility and road intersections by province

![Number of fixed facilities and kilometres of state roads intersecting
high susceptibility by
province.](reference/figures/README-exposicion.png)

## Clip layers and export them to QGIS

**GitHub 0.5.0-rc1 + local OSM extract.** Clip OpenStreetMap waterways
to Montalvo using a local Geofabrik PBF. Both layers use EPSG:32717.

``` r

library(geoecu)

parishes <- read_parroquias(canton = "Montalvo", resolucion = "alta", crs = 32717)
rivers <- geoecu_leer("rios_osm", canton = "Montalvo", recortar = TRUE,
                       crs = 32717, archivo = "path/to/ecuador-latest.osm.pbf")

file <- tempfile("montalvo-", tmpdir = getwd(), fileext = ".gpkg")
sf::st_write(parishes, file, layer = "parroquias")
sf::st_write(rivers, file, layer = "rios")
print(file)
sf::st_layers(file)$name
```

Each run saves a new file in the working directory and prints its path.
Open the two layers in QGIS. The note measures **172.65 km** of mapped
waterways using `sum(sf::st_length(rivers))`. The result depends on the
OSM extract and its level of detail. [Geofabrik
extract](https://download.geofabrik.de/south-america/ecuador/index.html)
· [Source data
register](https://github.com/f-slg/geoecu/blob/main/data-raw/insumos-galeria.csv)

## Map gallery

- [Administrative
  maps](https://f-slg.github.io/geoecu/EXAMPLES.html#map-gallery) with
  full R examples linked from the gallery.
- [Thematic maps and
  analysis](https://f-slg.github.io/geoecu/EXAMPLES.html#thematic-maps-and-analysis)
  covering hydrology, climate, land cover and floods.
- [Reproduction
  commands](https://f-slg.github.io/geoecu/EXAMPLES.html#reproduce-the-same-figures-in-r)
  and the [local input
  register](https://github.com/f-slg/geoecu/blob/main/data-raw/insumos-galeria.csv).
- [Web gallery in
  Spanish](https://f-slg.github.io/geoecu/articles/galeria.html) with
  worked examples.

Open a collection to see the maps. The figures use Spanish labels. The
H0371 simulations illustrate sensitivity to rainfall assumptions.

**Provinces, cantons and parishes**

![The 24 provinces by natural region, with a Galápagos
inset](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-provincias.png)

![Parish counts per canton with provincial
boundaries](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-cantones.png)

![Parish types and a close-up of Puyango in
Loja](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-parroquias.png)

**National maps, Loja and population density**

![Ecuadorian cantons with Galápagos repositioned for
display](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-nacional.png)

![Loja’s 16 cantons and their
parishes](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-loja.png)

![Residents per square kilometre at three administrative
levels](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-densidad.png)

**Settlements, streets and land cover**

![Mainland settlements and canton
detail](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-referencias.png)

![OpenStreetMap waterways, buildings, points of interest and roads in
Loja](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-osm-loja.png)

![Land cover in the H0371 watershed from WorldCover and historical MAE
classifications](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-cobertura-suelo.png)

**Climate, rainfall and streamflow at H0371**

![Monthly temperature and humidity and daily CHIRPS rainfall
estimates](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-clima.png)

![Daily peaks in available hourly river levels and estimated rainfall
for two events in
2026](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-h0371-eventos.png)

![Observed streamflow and two simulations for 2016 with different
rainfall
inputs](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-h0371-simulacion.png)

**Flood susceptibility and access to health facilities**

![Share of each province in MAG’s high flood susceptibility
class](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-susceptibilidad.png)

![Health facilities and road E491 in the H0371 watershed, with a
close-up of
Montalvo](https://raw.githubusercontent.com/f-slg/geoecu/d12b1103470ae589b0e88875ffd2c43d50f99473/man/figures/README-h0371-exposicion.png)

## Data

The CONALI release of **17 July 2026** covers **24 provinces, 223
cantons and 1,048 parish units**, plus areas under study. Urban parishes
are part of their cantonal seats. The three administrative levels nest.

[`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md)
creates a map inset. Use the original geometries for spatial
measurements. [CONALI
source](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial)

## Citation

Use `citation("geoecu")` and report the package version from
`packageVersion("geoecu")`. Cite the underlying map sources as well.
[CRAN citation](https://doi.org/10.32614/CRAN.package.geoecu) · [BibTeX
and data credit](https://f-slg.github.io/geoecu/EXAMPLES.html#citation)

## Contributing

[Questions](https://github.com/f-slg/geoecu/discussions/categories/q-a)
· [Issues](https://github.com/f-slg/geoecu/issues/new/choose) ·
[Contributing
guide](https://github.com/f-slg/geoecu/blob/main/.github/CONTRIBUTING.md)
· [Code of
conduct](https://github.com/f-slg/geoecu/blob/main/.github/CODE_OF_CONDUCT.md)

## License

The code uses the MIT license and CONALI boundaries are published under
CC BY. Thematic layers retain their providers’ licenses. [Package
license](https://f-slg.github.io/geoecu/LICENSE.md) · [Data licenses and
attribution](https://github.com/f-slg/geoecu/blob/main/inst/COPYRIGHTS)
