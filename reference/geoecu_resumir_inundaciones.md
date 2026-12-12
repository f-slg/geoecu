# Resumir la susceptibilidad a inundaciones por territorio

Cruza las clases del mapa del MAG de 2024 con los límites de CONALI a
resolución alta. Incluye la superficie sin cobertura cartográfica como
una clase propia, además de las cinco clases del MAG. Las áreas se
calculan en EPSG:6933. Los filtros delimitan el área de todos los
totales devueltos, incluidos los de niveles superiores.

## Usage

``` r
geoecu_resumir_inundaciones(
  archivo = NULL,
  provincia = NULL,
  canton = NULL,
  parroquia = NULL,
  nivel = c("nacional", "provincia", "canton", "parroquia")
)
```

## Arguments

- archivo:

  ZIP con el shapefile completo de 2024, archivo SHP, GeoPackage o
  GeoJSON de la fuente. Si es NULL, busca el ZIP del MAG en la carpeta
  de
  [`geoecu_usar_carpeta()`](https://f-slg.github.io/geoecu/reference/geoecu_usar_carpeta.md).

- provincia, canton, parroquia:

  Nombres o códigos DPA, como en
  [read_dpa](https://f-slg.github.io/geoecu/reference/read_dpa.md).

- nivel:

  Uno o más de "nacional", "provincia", "canton" o "parroquia". Por
  defecto se devuelven los cuatro niveles.

## Value

Una tabla con nivel, código DPA (ECU para el total nacional),
territorio, clase, superficie por clase en km², superficie analizada del
territorio en km² y porcentaje de esa superficie. Cuando se detecta
solapamiento entre clases se emite una advertencia.

## See also

[`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
