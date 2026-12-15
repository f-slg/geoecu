# Changelog

## geoecu 0.4.99.1

Primera candidata a 0.5.0, etiqueta `v0.5.0-rc1`. La versión estable de
CRAN sigue siendo 0.4.2. Los gráficos exclusivos de la web y de las
guías externas se conservan en GitHub y se excluyen del archivo fuente
para R.

- [`geoecu_resumir_precipitacion()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_precipitacion.md)
  calcula la precipitación media ponderada por superficie e informa la
  fracción de la cuenca completa con datos. Avisa si el ráster solo
  cubre parte de la cuenca o si faltan valores.

- [`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
  reconoce la fecha y el producto de los archivos locales CHIRPS v3 sat
  con nombre original, comprueba la fecha del GeoTIFF cuando está
  disponible y rechaza argumentos contradictorios. Si se desconoce el
  producto local, el atributo `producto_chirps` queda en `NA`.

- Se reparan las huellas inválidas de los edificios de OpenStreetMap
  conservando sus atributos y las partes con superficie.

- Los README ofrecen una introducción y ejemplos de inicio en español e
  inglés. Las galerías con código reproducible se enlazan por separado.

- Las descargas de NASA POWER se comprueban antes de sustituir el CSV en
  caché. Se verifica la variable, los datos mensuales y que puedan
  leerse como ráster.

- El generador de figuras temáticas puede comprobar las huellas de sus
  insumos locales. El registro incluye el corte de Geofabrik y el
  período de NASA POWER. Se documenta la asignación DPA en el cruce del
  MSP.

- Las páginas de ejemplos y la galería web incluyen diez figuras
  temáticas reproducibles de hidrografía, OpenStreetMap, clima,
  cobertura del suelo, susceptibilidad, exposición y análisis de
  crecidas. El artículo de datos enumera los insumos. El generador
  permite elegir figuras y carpeta de salida desde R o Rscript.

- El repositorio incorpora un flujo reproducible de exposición a
  inundaciones con datos MAG, MSP, MIT y MAE. Genera tablas nacionales,
  por provincia, cantón, parroquia y cuenca, y un GeoPackage con el
  detalle espacial. El proyecto QGIS abre el resultado con leyendas y
  vistas guardadas.

- Los README en español e inglés, la guía y el artículo de datos
  documentan los nuevos usos, los requisitos de cada fuente y la
  cobertura del análisis.

- Se incorpora la susceptibilidad a inundaciones del MAG de 2024 como
  capa local.
  [`geoecu_resumir_inundaciones()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_inundaciones.md)
  calcula las superficies y porcentajes por clase y código DPA.

- `geoecu_leer("pais")` devuelve el límite terrestre de CONALI y
  [`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
  admite filtros por nombre o código de parroquia.

- [`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md)
  mide cuánta superficie de cada cuenca queda en el país, las
  provincias, los cantones y las parroquias.

- Se agregan los inventarios de estaciones hidrológicas y meteorológicas
  automáticas y convencionales del INAMHI (2017), y las unidades
  hidrográficas de nivel 5 del MAE (noviembre de 2022).

- El catálogo incorpora el límite de Natural Earth, los niveles
  ADM0–ADM2 de geoBoundaries, cuatro capas de OpenStreetMap y cobertura
  del suelo de ESA WorldCover. Las capas usan el archivo local o una
  consulta bajo demanda.

- Se incluyen lectores de climatología mensual de temperatura y humedad
  del aire de NASA POWER y precipitación diaria CHIRPS v3 sat. Los
  rásteres devuelven objetos `SpatRaster` y requieren `terra`.

- [`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
  informa cobertura, detalle espacial y política de actualización.
  `geoecu_leer(recortar = TRUE)` corta las geometrías temáticas en los
  límites CONALI, y `actualizar = TRUE` renueva las descargas de fuentes
  dinámicas sin modificar los archivos del usuario.

- geoBoundaries usa descargas con huellas verificadas de un commit fijo
  del repositorio del proveedor.

- Los filtros DPA se aplican al leer el GeoPackage. El generador de
  datos añade índices por código de provincia y cantón.

- [`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md)
  acepta una referencia común para alinear capas temáticas con límites
  administrativos.

## geoecu 0.4.2

CRAN release: 2026-11-14

### Correcciones

- [`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md)
  ya no elimina sin aviso las columnas de `datos` que se llaman igual
  que una de la capa (por ejemplo, `tipo`, `canton` o `area_km2`): se
  conservan con el sufijo `_datos` y se avisa con una advertencia.
  Tampoco sobrescribe una columna de `datos` que se llame como la clave
  de la capa (por ejemplo, `dpa_canton`) cuando el código está en otra
  columna: se conserva como `dpa_canton_datos`.
- [`normalizar_nombre()`](https://f-slg.github.io/geoecu/reference/normalizar_nombre.md)
  y las búsquedas por nombre reconocen los textos con tildes como
  caracteres combinados (Unicode NFD), habituales al copiar de algunos
  sistemas: “Cañar” ya no se convierte en `CAN AR`. También se conserva
  la letra base de otras vocales acentuadas y de la cedilla (`à`, `ê`,
  `ã`, `ç`…), que antes se convertían en espacios.
- [`formatear_codigo()`](https://f-slg.github.io/geoecu/reference/formatear_codigo.md)
  devuelve `NA`, con advertencia, en lugar de inventar la provincia
  `"00"`: `"01"` como cantón ya no se convierte en `"0001"`. Además, los
  números grandes ya no pasan por notación científica (`100000` se
  mostraba como `1e+05`).
- Los filtros de
  [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md),
  [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  y
  [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  explican el error cuando reciben `NA` o un texto vacío, y
  `buscar_dpa(NA)` devuelve una tabla sin filas.
- [`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md),
  [`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md)
  y
  [`marco_galapagos()`](https://f-slg.github.io/geoecu/reference/marco_galapagos.md)
  validan `codigo`, `separacion` y `margen` y explican el error.
- [`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md)
  avisa cuando conserva un código vigente cuya parroquia anterior quedó
  en su mayor parte en otra parroquia actual (`"030157"`, `"160162"` y
  `"170250"`). El resultado no cambia.
- Caché más robusta: la descarga se guarda con un nombre temporal y se
  renombra al terminar, y la huella del archivo en caché se comprueba la
  primera vez que se usa en cada sesión; si no coincide, se descarga de
  nuevo. Los archivos de
  [`geoecu_usar_carpeta()`](https://f-slg.github.io/geoecu/reference/geoecu_usar_carpeta.md)
  no se verifican.

### Documentación

- [`sf::st_area()`](https://r-spatial.github.io/sf/reference/geos_measures.html)
  sobre las capas en WGS84 calcula sobre una esfera y da superficies un
  0,45 % mayores que `area_km2`; se advierte en
  [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md),
  en el README y en el artículo **Datos y fuente**.
- `citation("geoecu")` incluye el DOI del paquete en CRAN
  (<https://doi.org/10.32614/CRAN.package.geoecu>) y el ORCID del autor,
  que también figura en `DESCRIPTION`. Nuevo `CITATION.cff` en el
  repositorio.
- README en español e inglés con los cambios de esta versión.

## geoecu 0.4.1

CRAN release: 2026-10-29

### Datos

- Se corrige `area_km2` (nuevo release de datos `datos-v0.3.0`). La
  superficie se calculaba en UTM 17S, que no conserva áreas: Galápagos,
  en el huso 15, salía inflada en un 3 % (unos 240 km²) y las provincias
  de la Amazonía oriental entre 0,2 % y 0,6 %. Ahora se calcula sobre el
  elipsoide WGS84 con una proyección de igual área (EPSG:6933). La
  superficie total del Ecuador pasa de 257 205 a 256 505 km². Las
  geometrías y los códigos no cambian.

### Documentación

- El artículo **Datos y fuente** tiene una nueva sección *Superficie*
  con un gráfico del error de UTM 17S por provincia.
- La documentación de `crs` en
  [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  y la Guía de uso ya no recomiendan UTM 17S para medir áreas.
- Nuevo ejemplo en la galería del README: densidad poblacional por
  provincia, cantón y parroquia, con `area_km2` y la población 2026 del
  INEC (paquete pobecu).

## geoecu 0.4.0

CRAN release: 2026-10-22

### Datos

- Las capas se reconstruyen a partir de la **Organización Territorial
  del Estado** del Comité Nacional de Límites Internos (CONALI),
  Ministerio de Gobierno del Ecuador, versión del 17 de julio de 2026,
  publicada como datos abiertos con licencia CC BY (nuevo release de
  datos `datos-v0.2.0`).
- Se corrige la atribución de la fuente: las versiones 0.2.1 a 0.3.0
  atribuían los datos al Instituto Geográfico Militar (IGM), lo que no
  era correcto. Los datos anteriores (`datos-v0.1.0`) quedan
  reemplazados.
- Cobertura: 24 provincias, 223 cantones (incluye los nuevos cantones
  Borbón y Sevilla Don Bosco) y 1048 parroquias (223 cabeceras
  cantonales y 825 rurales, incluidas Sosote, Shuar Pastaza, Juan
  Montalvo, La Magdalena, La Primavera y Miss Ecuador), más 3 zonas en
  estudio.
- **Cambio incompatible:** el CONALI no subdivide las cabeceras
  cantonales en parroquias urbanas; ahora forman parte de su cabecera.
  La columna `area_dpa` (`"urbana"`/`"rural"`) se reemplaza por `tipo`
  (`"cabecera cantonal"`, `"parroquia rural"`, `"zona en estudio"`),
  presente también en provincias y cantones.
- Nuevo catálogo `dpa_equivalencias` y nueva función
  [`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md)
  para convertir códigos de parroquia de versiones anteriores.

### Funciones

- [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  tiene el nuevo argumento `tipo` (`"cabecera"`, `"rural"`, `"zona"`).
  El argumento `area` queda obsoleto: sigue funcionando con una
  advertencia.
- Las descargas se verifican con una huella MD5 antes de guardarse en
  caché.
- El ejemplo de
  [`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md)
  solo se ejecuta si ggplot2 está instalado.

### Documentación

- `inst/COPYRIGHTS` y `inst/CITATION` con la fuente de los datos y cómo
  citarla; `LICENSE.md` aclara que el catálogo `dpa` va dentro del
  paquete.
- Las pruebas que necesitan las capas se ejecutan en GitHub Actions.
- Nuevos artículos en el sitio web: una **Guía de uso** detallada (leer,
  filtrar, unir, mapear, Galápagos, agregar, códigos anteriores, uso sin
  conexión) y **Datos y fuente** (origen, licencia, procesamiento, zonas
  en estudio y cambios).
- Logo, favicons y figuras del README regenerados con los datos nuevos
  (`data-raw/05_logo.R`).
- README con más detalle y guía de contribución con el procedimiento
  para actualizar los datos y publicar en CRAN.

## geoecu 0.3.0

CRAN release: 2026-10-22

- Primera versión enviada a CRAN.
- `DESCRIPTION` en inglés, con el título también en español.
- Los ejemplos ya no usan `\dontrun{}`.

## geoecu 0.2.1

- Se documenta la fuente de las geometrías: cartografía de libre acceso
  del Geoportal del Instituto Geográfico Militar (IGM) del Ecuador.
- README: aclaración de que geoecu es un paquete independiente.

## geoecu 0.2.0

- Nuevas funciones
  [`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md)
  y
  [`marco_galapagos()`](https://f-slg.github.io/geoecu/reference/marco_galapagos.md)
  para mapas nacionales: trasladan Galápagos a la esquina superior
  izquierda, junto al continente, y devuelven un recuadro para
  dibujarlo. Funcionan con los tres niveles y con capas unidas con
  [`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md).
- README: instrucciones para instalar `sf` rápidamente en Linux.

## geoecu 0.1.0

- Primera versión.
- [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md),
  [`read_cantones()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  y
  [`read_parroquias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  con filtros por nombre o código, resolución `"baja"`/`"alta"` y cambio
  de sistema de coordenadas.
- [`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md)
  para unir datos propios con las capas por código DPA.
- Catálogo `dpa` (1262 parroquias, 221 cantones, 24 provincias) y
  utilidades
  [`buscar_dpa()`](https://f-slg.github.io/geoecu/reference/buscar_dpa.md),
  [`formatear_codigo()`](https://f-slg.github.io/geoecu/reference/formatear_codigo.md)
  y
  [`normalizar_nombre()`](https://f-slg.github.io/geoecu/reference/normalizar_nombre.md).
- Descarga con caché desde los releases de GitHub (`datos-v0.1.0`) y uso
  de archivos locales con
  [`geoecu_usar_carpeta()`](https://f-slg.github.io/geoecu/reference/geoecu_usar_carpeta.md).
