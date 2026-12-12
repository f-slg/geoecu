# Cruzar cuencas con los límites administrativos de Ecuador

Mide la superficie de cada cuenca que intersecta el país, sus
provincias, cantones y parroquias. Incluye Galápagos y las zonas en
estudio de CONALI. Los resultados de los niveles superiores se suman
desde el nivel más detallado solicitado, para que las superficies sean
consistentes.

## Usage

``` r
geoecu_cruzar_cuencas(
  cuencas,
  codigo,
  nivel = c("nacional", "provincia", "canton", "parroquia"),
  resolucion = c("alta", "baja")
)
```

## Arguments

- cuencas:

  Objeto `sf` de polígonos o multipolígonos con CRS definido.

- codigo:

  Nombre de la columna con un identificador único por cuenca.

- nivel:

  Uno o más de `"nacional"`, `"provincia"`, `"canton"` o `"parroquia"`.
  Por defecto se devuelven los cuatro niveles.

- resolucion:

  Resolución de los límites CONALI, como en
  [read_dpa](https://f-slg.github.io/geoecu/reference/read_dpa.md). Por
  defecto se usa la resolución alta.

## Value

Un `data.frame` con el identificador de la cuenca (`id_cuenca`), el
nivel, el `codigo_dpa` (o `"ECU"` para el país), el nombre del
`territorio`, la `superficie_interseccion_km2`, la
`superficie_cuenca_km2` y el `porcentaje_cuenca`. Las áreas se calculan
en EPSG:6933. Solo se incluyen intersecciones con área positiva. Si hay
superficie fuera de Ecuador, los porcentajes suman menos de 100 dentro
de un nivel. Las cuencas superpuestas se computan por separado.

## See also

[`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md),
[`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md)

## Examples

``` r
# Ejemplo con un polígono de referencia
cuenca <- read_cantones(canton = "Montalvo", resolucion = "alta")
geoecu_cruzar_cuencas(cuenca, "dpa_canton")
#>   id_cuenca     nivel codigo_dpa   territorio superficie_interseccion_km2
#> 1      1203  nacional        ECU      Ecuador                   355.21596
#> 2      1203 provincia         12     LOS RÍOS                   355.21596
#> 3      1203    canton       1203     MONTALVO                   355.21596
#> 4      1203 parroquia     120350     MONTALVO                   298.43215
#> 5      1203 parroquia     120351 LA ESMERALDA                    56.78381
#>   superficie_cuenca_km2 porcentaje_cuenca
#> 1               355.216         100.00000
#> 2               355.216         100.00000
#> 3               355.216         100.00000
#> 4               355.216          84.01429
#> 5               355.216          15.98571
```
