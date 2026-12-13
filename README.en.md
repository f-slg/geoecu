# geoecu <img src="man/figures/logo.png" align="right" width="115" alt="geoecu logo" />

**Mapping and territorial analysis for Ecuador in R.**

<!-- badges: start -->
[![CRAN version](https://www.r-pkg.org/badges/version/geoecu)](https://CRAN.R-project.org/package=geoecu)
[![R CMD check](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/geoecu/actions/workflows/R-CMD-check.yaml)
[![DOI](https://img.shields.io/badge/DOI-10.32614%2FCRAN.package.geoecu-0F2233.svg)](https://doi.org/10.32614/CRAN.package.geoecu)
<!-- badges: end -->

Read CONALI boundaries as `sf` objects and join them to health, population
or other indicators by Political-Administrative Division (DPA) code.
The data cover mainland Ecuador and the Galápagos Islands.

[Installation](#installation) · [First map](#first-map) ·
[Technical note](#test-the-github-version-before-cran) ·
[Thematic layers](#thematic-layers) · [Examples](EXAMPLES.md) · [Español](README.md)

![Ecuador by natural region, canton and parish, with Galápagos shown in insets.](man/figures/README-niveles.png)

## Installation

Run this in R or RStudio for boundaries, the DPA catalogue, joins and mapping.

```r
install.packages("geoecu")
```

<details>
<summary><strong>Development version and thematic layers</strong></summary>

The development version adds hydrology, climate, land cover, health facility and
flood susceptibility layers.

```r
install.packages("remotes")
remotes::install_github("f-slg/geoecu")

# Required for raster layers
install.packages("terra")
```

</details>

On first use, the selected CONALI GeoPackage is downloaded, verified and
cached. To reuse local files, point `geoecu_usar_carpeta()` to their folder.
[CONALI GeoPackages](https://github.com/f-slg/geoecu/releases/tag/datos-v0.3.0)

<details>
<summary><strong>Installing sf on Ubuntu or Debian</strong></summary>

Run `sudo apt install r-cran-sf` in your system terminal to install `sf`.
Building `sf` from source requires the GDAL, GEOS, PROJ and UDUNITS2
development libraries.

</details>

## Test the GitHub version before CRAN

The technical note for `geoecu` 0.4.2.9000 shows how to overlay the
H0371 watershed on canton boundaries and join `pobecu` population projections
to a map by DPA code. It includes R code and data sources.

<img src="man/figures/README-nota-tecnica.jpg" width="100%" alt="Map of the preliminary H0371 watershed boundary overlaid on canton boundaries in Bolívar and Los Ríos." />

[Read the technical note in Spanish (PDF)](https://github.com/f-slg/geoecu/blob/main/difusion/geoecu-nota-tecnica.pdf)

## First map

Read the cantons of Loja by name and plot them using base R.

```r
library(geoecu)

loja <- read_cantones(provincia = "Loja")
plot(sf::st_geometry(loja), col = "#DCEAF2", border = "#153346",
     main = "Cantons of Loja")
```

| Level | Function | DPA column |
| --- | --- | --- |
| Province | `read_provincias()` | `dpa_provin` |
| Canton | `read_cantones()` | `dpa_canton` |
| Parish | `read_parroquias()` | `dpa_parroq` |

Use `resolucion = "baja"` (3 MB) for maps and dashboards or
`resolucion = "alta"` (39 MB) for detailed spatial analysis. Geometry uses
WGS84 (EPSG:4326) by default. `area_km2` is calculated on the ellipsoid
from the high-resolution data.

## Queries and joining your own data

`geoecu_unir()` matches a table by DPA code and retains cantons with missing
observations. The values below are fictional.

```r
indicators <- data.frame(
  code = c("1101", "1102", "1110"),
  events = c(12, 4, 7)
)

map <- geoecu_unir(indicators, codigo = "code", nivel = "canton",
                   provincia = "Loja")
plot(map["events"], main = "Loja | Demonstration data")
```

Find codes with `buscar_dpa()`, restore leading zeros with
`formatear_codigo()`, and look up older codes with `actualizar_codigo()`
and `dpa_equivalencias`. Function names and documentation are in Spanish.
[Glossary](EXAMPLES.md#glossary) · [User guide](https://f-slg.github.io/geoecu/articles/guia.html)

## Thematic layers

In the development version, `geoecu_capas()` lists sources, dates, coverage
and local availability. `geoecu_leer()` reads the selected layer.

| Theme | Sources and tools |
| --- | --- |
| Reference boundaries and places | CONALI, Natural Earth and geoBoundaries. |
| Hydrology | MAE watersheds, INAMHI station inventories and `geoecu_cruzar_cuencas()` for intersection areas. |
| Urban mapping | OpenStreetMap roads, waterways, buildings and points of interest. |
| Climate and land cover | NASA POWER monthly climatology, CHIRPS daily rainfall and ESA WorldCover. Rasters require `terra`. |
| Health and flooding | MSP facilities and MAG flood susceptibility, both read from local source files. |

Use `archivo` for local inputs and `recortar = TRUE` to clip them against
CONALI boundaries. For the MSP inventory, the default filter uses published DPA
codes. Coordinate-based selection with `recortar = TRUE` retains those
original codes. [Data and methodology](https://f-slg.github.io/geoecu/articles/datos.html)

## National flood exposure workflow

The repository workflow intersects the MAG 2024 susceptibility map with the
2026 MSP facility inventory and MIT state roads. It produces tables for R and
spatial layers for QGIS by province, canton, parish and watershed.

In the **12 December 2026** run, high-susceptibility areas intersected **32
fixed facilities**, **8 recorded mobile-unit locations** and **454.78 km of
state roads**. For 840 of 2,671 locations, the coordinate-based parish differed
from the parish recorded by MSP. Both codes are included in the output.

[Inputs, coverage and reproducible workflow](EXAMPLES.md#national-flood-exposure-workflow)

## Map gallery

- [Administrative maps](EXAMPLES.md#map-gallery) with full R examples linked from the gallery.
- [Thematic maps and analysis](EXAMPLES.md#thematic-maps-and-analysis) covering hydrology, climate, land cover and floods.
- [Reproduction commands](EXAMPLES.md#reproduce-the-same-figures-in-r) and the [local input register](data-raw/insumos-galeria.csv).
- [Web gallery in Spanish](https://f-slg.github.io/geoecu/articles/galeria.html) with worked examples.

## Data

The CONALI release of **17 July 2026** covers **24 provinces, 223 cantons
and 1,048 parish units**, plus areas under study. Urban parishes are part
of their cantonal seats. The three administrative levels nest.

`reubicar_galapagos()` creates a map inset. Use the original geometries for
spatial measurements. [CONALI source](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial)

## Citation

Use `citation("geoecu")` and report the package version from
`packageVersion("geoecu")`. Cite the underlying map sources as well.
[CRAN citation](https://doi.org/10.32614/CRAN.package.geoecu) · [BibTeX and data credit](EXAMPLES.md#citation)

## Contributing

[Questions](https://github.com/f-slg/geoecu/discussions/categories/q-a) ·
[Issues](https://github.com/f-slg/geoecu/issues/new/choose) ·
[Contributing guide](https://github.com/f-slg/geoecu/blob/main/.github/CONTRIBUTING.md) ·
[Code of conduct](https://github.com/f-slg/geoecu/blob/main/.github/CODE_OF_CONDUCT.md)

## License

The code uses the MIT license and CONALI boundaries are published under CC BY.
Thematic layers retain their providers’ licenses.
[Package license](LICENSE.md) · [Data licenses and attribution](inst/COPYRIGHTS)
