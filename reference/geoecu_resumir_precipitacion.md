# Calcular la precipitación media y la cobertura de una cuenca

Pondera cada celda por su superficie dentro de la cuenca. La media
corresponde al área con datos válidos. La cobertura se refiere a la
cuenca completa, incluso cuando el archivo solo cubre parte de ella. Se
requiere el paquete opcional `terra`.

## Usage

``` r
geoecu_resumir_precipitacion(lluvia, cuenca)
```

## Arguments

- lluvia:

  `SpatRaster` de una sola capa con precipitación en mm y CRS definido,
  por ejemplo el resultado de
  [`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
  para `"precipitacion_chirps"`. Los valores negativos, ausentes o
  infinitos se tratan como datos faltantes. El cero indica ausencia de
  lluvia.

- cuenca:

  Objeto `sf` de una fila con un polígono o multipolígono válido y CRS
  definido. Se transforma al CRS de la lluvia para conservar la
  cuadrícula original.

## Value

Un `data.frame` de una fila con `lluvia_media_mm`, `fraccion_con_datos`
(entre 0 y 1), `superficie_con_datos_km2` y `superficie_cuenca_km2`. Las
diferencias relativas de hasta `1e-6` respecto de la cobertura completa
se consideran redondeo. Se emite una advertencia si falta cobertura. Si
no hay datos válidos, la media es `NA` y la cobertura es cero.

## Details

La superficie de la cuenca se mide con
[`terra::expanse()`](https://rspatial.github.io/terra/reference/expanse.html).
En la parte que intersecta el ráster, el peso de cada celda es su
superficie en km² por la fracción de intersección calculada con
`terra::extract(exact = TRUE)`. La proporción de peso con datos válidos
se aplica a la superficie de esa parte de la cuenca.

## See also

[`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md),
[`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md)

## Examples

``` r
# Cuenca rectangular y lluvia de ejemplo en cuatro celdas
lluvia <- terra::rast(nrows = 2, ncols = 2, xmin = -79.4, xmax = -79.3,
                      ymin = -1.9, ymax = -1.8, crs = "EPSG:4326")
terra::values(lluvia) <- c(0, 10, 15, 20)
limites <- sf::st_bbox(c(xmin = -79.39, xmax = -79.32,
                         ymin = -1.88, ymax = -1.81), crs = 4326)
cuenca <- sf::st_sf(geometry = sf::st_as_sfc(limites))
geoecu_resumir_precipitacion(lluvia, cuenca)
#>   lluvia_media_mm fraccion_con_datos superficie_con_datos_km2
#> 1        9.795858                  1                 60.28403
#>   superficie_cuenca_km2
#> 1              60.28403
```
