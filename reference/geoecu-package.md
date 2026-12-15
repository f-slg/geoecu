# geoecu: capas geográficas de la DPA del Ecuador

Provincias, cantones y parroquias del Ecuador con códigos DPA, listos
para mapear y unir con datos propios. Incluye acceso a capas temáticas y
análisis espacial por territorio.

## Details

### Funciones principales

- [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md),
  [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  y
  [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  devuelven objetos `sf` con los límites de cada nivel.

- [`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md)
  une una tabla propia (por ejemplo, casos o tasas) con la capa
  correspondiente usando el código DPA.

- [`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
  muestra la cobertura y fuente de cada capa. Usa
  [`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
  para consultar límites y capas temáticas.

- [`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md)
  y
  [`geoecu_resumir_inundaciones()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_inundaciones.md)
  calculan superficies por país, provincia, cantón o parroquia.

- [`geoecu_resumir_precipitacion()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_precipitacion.md)
  mide la lluvia media y la fracción de una cuenca cubierta por datos
  válidos.

- [dpa](https://f-slg.github.io/geoecu/reference/dpa.md) es el catálogo
  de códigos y nombres;
  [`buscar_dpa()`](https://f-slg.github.io/geoecu/reference/buscar_dpa.md)
  busca en él.

- [`formatear_codigo()`](https://f-slg.github.io/geoecu/reference/formatear_codigo.md)
  y
  [`normalizar_nombre()`](https://f-slg.github.io/geoecu/reference/normalizar_nombre.md)
  limpian códigos y nombres antes de unir tablas.

- [`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md)
  y
  [dpa_equivalencias](https://f-slg.github.io/geoecu/reference/dpa_equivalencias.md)
  convierten códigos de parroquia de versiones anteriores de geoecu.

### Datos

Los límites provienen de la Organización Territorial del Estado del
Comité Nacional de Límites Internos (CONALI), Ministerio de Gobierno del
Ecuador, publicada como datos abiertos con licencia CC BY.

Las geometrías no vienen dentro del paquete: se descargan la primera vez
desde los releases del repositorio en GitHub, se verifican y se guardan
en caché
([`geoecu_cache_dir()`](https://f-slg.github.io/geoecu/reference/geoecu_cache_dir.md)).
También puedes usar archivos locales con
[`geoecu_usar_carpeta()`](https://f-slg.github.io/geoecu/reference/geoecu_usar_carpeta.md).

## See also

Useful links:

- <https://f-slg.github.io/geoecu/>

- <https://github.com/f-slg/geoecu>

- Report bugs at <https://github.com/f-slg/geoecu/issues>

## Author

**Maintainer**: Ronald Fabricio Salas Guerrero
<fabriciosalasguerrero@gmail.com>
([ORCID](https://orcid.org/0000-0001-5077-1522)) \[copyright holder\]

Authors:

- Ronald Fabricio Salas Guerrero <fabriciosalasguerrero@gmail.com>
  ([ORCID](https://orcid.org/0000-0001-5077-1522)) \[copyright holder\]
