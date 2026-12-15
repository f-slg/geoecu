# Datos: fuente y procesamiento

``` r

library(geoecu)
library(ggplot2)
```

## Fuente

Las capas de geoecu se construyen a partir de la **Organización
Territorial del Estado** (OTE) que mantiene el **Comité Nacional de
Límites Internos (CONALI)**, a través de la Dirección de Límites
Territoriales Internos del **Ministerio de Gobierno** del Ecuador.

|  |  |
|----|----|
| **Capa** | `ORGANIZACION_TERRITORIAL_PARROQUIAL` |
| **Versión** | 17 de julio de 2026 |
| **Publicación** | [Portal de datos abiertos del Ecuador](https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial) |
| **Licencia** | Creative Commons Atribución (CC BY) |
| **Escala de origen** | 1:5.000 y 1:50.000, sobre cartografía base oficial |
| **Sistema de origen** | WGS 84 / UTM zona 17 Sur (EPSG:32717) |

Según los metadatos de la capa, el acceso es **sin restricción** y el
Directorio del CONALI autoriza su publicación por cualquier medio, con
la condición de citar la fuente:

> Límites territoriales de la Organización Territorial del Estado
> interparroquiales, aprobados por el Directorio del CONALI en sesión
> ordinaria del 24 de marzo de 2022, 17 de enero de 2023 y 13 de marzo
> de 2026.

geoecu es un paquete independiente: **no es un producto oficial** del
CONALI ni del Ministerio de Gobierno, que no lo respaldan. La
información oficial y vigente sobre límites internos es la que publica
el CONALI.

## Procesamiento

Los scripts están en
[`data-raw/`](https://github.com/f-slg/geoecu/tree/main/data-raw) del
repositorio y se ejecutan en este orden:

1.  **`01_simplificar.sh`** (con
    [mapshaper](https://github.com/mbloch/mapshaper)):
    - Lee la capa parroquial y excluye el polígono sin código numérico
      (`"ISLA"`, un islote de 11 km² frente a la costa de Manabí).
    - Limpia la topología y simplifica las geometrías conservando la
      forma de todos los polígonos: tolerancia de **10 m** (resolución
      alta) y **250 m** (resolución baja).
    - Construye cantones y provincias **disolviendo las parroquias** por
      código DPA. Por eso los tres niveles encajan exactamente.
    - Reproyecta a WGS84 (EPSG:4326).
2.  **`02_construir_datos.R`**: renombra columnas, asigna el `tipo` de
    cada unidad, calcula `area_km2` sobre el elipsoide WGS84 (ver
    [Superficie](#superficie)) con la resolución alta y escribe los
    GeoPackages `geoecu_dpa_baja.gpkg` y `geoecu_dpa_alta.gpkg` y el
    catálogo `dpa`.
3.  **`03_figuras_readme.R`**: figuras del README.
4.  **`04_equivalencias.R`**: tabla `dpa_equivalencias` con la versión
    anterior.
5.  **`05_logo.R`**: logo y favicons del sitio.

Los GeoPackages se publican en el release
[`datos-v0.3.0`](https://github.com/f-slg/geoecu/releases/tag/datos-v0.3.0).
geoecu verifica la huella MD5 de cada descarga antes de guardarla en
caché.

## Cobertura

``` r

table(dpa$tipo)
#> 
#> cabecera cantonal   parroquia rural   zona en estudio 
#>               223               825                 3
length(unique(dpa$dpa_canton[dpa$tipo != "zona en estudio"]))   # cantones
#> [1] 223
length(unique(dpa$dpa_provin[dpa$tipo != "zona en estudio"]))   # provincias
#> [1] 24
```

``` r

prov <- reubicar_galapagos(read_provincias(crs = 32717))
parr <- reubicar_galapagos(read_parroquias(crs = 32717))

ggplot() +
  geom_sf(data = parr, aes(fill = tipo), color = "white", linewidth = 0.04) +
  geom_sf(data = prov, fill = NA, color = "#0F2233", linewidth = 0.25) +
  geom_sf(data = marco_galapagos(prov), fill = NA, color = "grey75") +
  scale_fill_manual(values = c("cabecera cantonal" = "#C2410C",
                               "parroquia rural" = "#F6E7C8",
                               "zona en estudio" = "grey60"), name = NULL) +
  theme_void() +
  theme(legend.position = "right")
```

![](datos_files/figure-html/niveles-1.png)

### Parroquias urbanas

La OTE del CONALI delimita las **parroquias rurales** y la **cabecera
cantonal** de cada cantón. Las parroquias urbanas, que cada municipio
define dentro de su cabecera, no se publican como polígonos separados.
En geoecu, por tanto, cada cabecera cantonal es un único polígono
(código terminado en `50`).

### Zonas en estudio

Son territorios cuyos límites internos aún no se han resuelto. La capa
de origen los incluye con códigos propios y geoecu los conserva, para
que el mapa no tenga huecos, con `tipo = "zona en estudio"`:

``` r

subset(dpa, tipo == "zona en estudio",
       c(dpa_parroq, parroquia, dpa_canton, dpa_provin))
#>      dpa_parroq                                 parroquia dpa_canton dpa_provin
#> 689      139090          ZONA EN ESTUDIO "JARAMIJO-MANTA"       1390         13
#> 698      140190        ZONA EN ESTUDIO "SINAÍ-CUCHAENTZA"       1401         14
#> 1051     900651 ZONA EN ESTUDIO: JUVAL (CAÑAR-CHIMBORAZO)       9006         90
```

- **Jaramijó-Manta** (Manabí): zona de nivel cantonal, código de cantón
  `"1390"`.
- **Sinaí-Cuchaentza** (Morona Santiago): zona de nivel parroquial
  dentro del cantón Morona.
- **Juval** (Cañar-Chimborazo): zona entre provincias, con código de
  provincia `"90"`. Por eso
  [`read_provincias()`](https://f-slg.github.io/geoecu/reference/read_dpa.md)
  devuelve 25 filas.

## Superficie

La columna `area_km2` es la superficie de cada unidad en km², calculada
sobre la **resolución alta** y con una proyección de **igual área**
sobre el elipsoide WGS84 (EPSG:6933). Es el mismo valor en las dos
resoluciones y en la suma de los niveles: la superficie de un cantón es
la suma de la de sus parroquias.

``` r

prov <- read_provincias()
sum(prov$area_km2)                                  # Ecuador, km²
#> [1] 256505.4
prov[prov$provincia == "GALÁPAGOS", "area_km2", drop = TRUE]
#> [1] 7993.597
```

¿Por qué no UTM 17S, el sistema de origen de la capa? UTM conserva
formas, no áreas, y la distorsión crece con la distancia al meridiano
central del huso (81° O). El continente queda cerca de ese meridiano y
el error es pequeño, pero **Galápagos está en el huso 15**, a unos 10°
del meridiano central, y su superficie sale inflada en un 3 % (unos 240
km²). Hasta la versión 0.4.0 de geoecu, `area_km2` se calculaba en UTM
17S y arrastraba este error.

``` r

elipsoide <- as.numeric(sf::st_area(sf::st_transform(prov, 6933)))
utm17s    <- as.numeric(sf::st_area(sf::st_transform(prov, 32717)))

d <- data.frame(provincia = prov$provincia, tipo = prov$tipo,
                dif = 100 * (utm17s / elipsoide - 1),
                km2 = (utm17s - elipsoide) / 1e6)
d <- d[d$tipo == "provincia", ]
d$provincia <- factor(d$provincia, levels = d$provincia[order(d$dif)])
d$signo <- ifelse(d$dif > 0, "UTM 17S sobreestima", "UTM 17S subestima")

coma <- function(x) paste0(format(x, decimal.mark = ",", trim = TRUE), " %")
gal <- d[d$provincia == "GALÁPAGOS", ]

ggplot(d, aes(x = dif, y = provincia, color = signo)) +
  geom_vline(xintercept = 0, color = "grey60", linewidth = 0.4) +
  geom_segment(aes(x = 0, xend = dif, yend = provincia), linewidth = 0.6) +
  geom_point(size = 2.4) +
  annotate("text", x = gal$dif, y = "GALÁPAGOS", hjust = 1, vjust = 2,
           size = 3.3, color = "grey20",
           label = sprintf("+%s %% (%s km² de más)",
                           formatC(gal$dif, format = "f", digits = 1, decimal.mark = ","),
                           format(round(gal$km2), big.mark = ".", decimal.mark = ","))) +
  scale_color_manual(values = c("UTM 17S sobreestima" = "#C2410C",
                                "UTM 17S subestima" = "#2a78d6"),
                     name = NULL) +
  scale_x_continuous(labels = coma, expand = expansion(mult = c(0.02, 0.05))) +
  labs(x = "Diferencia del área en UTM 17S respecto al área sobre el elipsoide",
       y = NULL,
       title = "Error de superficie al calcular áreas en UTM 17S",
       subtitle = "Galápagos (huso 15) es la única provincia con un error relevante") +
  theme_minimal(base_size = 11) +
  theme(legend.position = "top", legend.justification = "left",
        panel.grid.major.y = element_blank(),
        panel.grid.minor = element_blank(),
        plot.title.position = "plot")
```

![](datos_files/figure-html/utm-error-1.png)

En el continente la diferencia es menor al 0,6 % y crece hacia el
oriente amazónico, lejos del meridiano central. Si calculas áreas por tu
cuenta, por ejemplo de polígonos propios, transforma a EPSG:6933 en
lugar de UTM 17S:

``` r

sf::st_area(sf::st_transform(mis_poligonos, 6933))
```

Tampoco conviene aplicar
[`sf::st_area()`](https://r-spatial.github.io/sf/reference/geos_measures.html)
directamente a la capa en WGS84, que es como la devuelve geoecu por
defecto: sf calcula entonces sobre una esfera (su motor s2) y no sobre
el elipsoide, y todas las superficies salen un 0,45 % mayores (unos 1
150 km² de más en todo el país).

## Cambios respecto a versiones anteriores

geoecu 0.3.0 y anteriores usaban otra capa de origen (release
`datos-v0.1.0`), con 1262 parroquias, incluidas las urbanas, y 221
cantones. La tabla `dpa_equivalencias` relaciona cada parroquia anterior
con las actuales según la superposición de sus áreas:

``` r

princ <- subset(dpa_equivalencias, principal)
table(princ$cambio)
#> 
#>                   código distinto integrada en la cabecera cantonal 
#>                                20                               238 
#>                        sin cambio 
#>                              1004
```

Las parroquias con **código distinto** corresponden a la creación del
cantón Borbón (antes parte de Eloy Alfaro), a la cantonización de
Sevilla Don Bosco, a la recodificación de Bella Vista en Santa Cruz
(Galápagos) y a cambios de límites:

``` r

subset(princ, cambio == "código distinto",
       c(dpa_parroq_anterior, parroquia_anterior, dpa_parroq, parroquia, proporcion))
#>      dpa_parroq_anterior                        parroquia_anterior dpa_parroq
#> 124               030157                                    RIVERA     900651
#> 357               071203              BALNEARIO JAMBELI (SATELITE)     071252
#> 399               080251                                 ANCHAYACU     080951
#> 400               080252             ATAHUALPA (CAB. EN CAMARONES)     080952
#> 401               080253                                    BORBON     080950
#> 403               080255 LUIS VARGAS TORRES (CAB. EN PLAYA DE ORO)     080953
#> 404               080256                                 MALDONADO     080954
#> 406               080258                   SAN FRANCISCO DE ONZOLE     080955
#> 407               080259                   SANTO DOMINGO DE ONZOLE     080956
#> 408               080260                              SELVA ALEGRE     080957
#> 409               080261                                   TELEMBI     080958
#> 410               080262                      COLON ELOY DEL MARIA     080959
#> 411               080263                       SAN JOSE DE CAYAPAS     080960
#> 412               080264                                   TIMBIRE     080961
#> 860               140157                         SEVILLA DON BOSCO     141350
#> 951               160162       SIMON BOLIVAR (CAB. EN MUSHULLACTA)     160167
#> 1035              170203                             JUAN MONTALVO     170257
#> 1036              170250                                   CAYAMBE     170257
#> 1180              200353                               BELLA VISTA     200351
#> 1240              220254                                  TIPUTINI     220250
#>                                      parroquia proporcion
#> 124  ZONA EN ESTUDIO: JUVAL (CAÑAR-CHIMBORAZO)      0.591
#> 357                                    JAMBELÍ      0.999
#> 399                                  ANCHAYACU      1.000
#> 400                                  ATAHUALPA      1.000
#> 401                                     BORBÓN      0.999
#> 403                         LUIS VARGAS TORRES      0.999
#> 404                                  MALDONADO      1.000
#> 406                    SAN FRANCISCO DE ONZOLE      1.000
#> 407                    SANTO DOMINGO DE ONZOLE      1.000
#> 408                               SELVA ALEGRE      1.000
#> 409                                    TELEMBÍ      1.000
#> 410                       COLÓN ELOY DEL MARÍA      1.000
#> 411                        SAN JOSÉ DE CAYAPAS      1.000
#> 412                                    TIMBIRÉ      1.000
#> 860                          SEVILLA DON BOSCO      0.991
#> 951                              SHUAR PASTAZA      0.724
#> 1035                             JUAN MONTALVO      0.997
#> 1036                             JUAN MONTALVO      0.864
#> 1180                               BELLA VISTA      0.998
#> 1240                          NUEVO ROCAFUERTE      0.820
```

Para convertir tus tablas, usa
[`actualizar_codigo()`](https://f-slg.github.io/geoecu/reference/actualizar_codigo.md)
(ver la [Guía de
uso](https://f-slg.github.io/geoecu/articles/guia.html#tablas-con-c%C3%B3digos-de-versiones-anteriores)).

Por otro lado, las versiones 0.2.1 a 0.3.0 atribuían los datos al
Instituto Geográfico Militar (IGM), lo que no era correcto. Desde la
versión 0.4.0 la fuente es la OTE del CONALI.

En la versión 0.4.1 (release de datos `datos-v0.3.0`) solo cambia
`area_km2`, que ahora se calcula sobre el elipsoide (ver
[Superficie](#superficie)). Las geometrías y los códigos son los mismos
que en `datos-v0.2.0`.

## Capas temáticas y fuentes complementarias

[`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
indica qué capas vienen incluidas, cuáles se descargan y cuáles
requieren un archivo local. Las localidades de Natural Earth (Populated
Places Simple 5.1.2) son una selección para mapas nacionales. El lector
del MSP utiliza los códigos que vienen en el CSV de la IEDG.

| Paquete o fuente | Qué aporta | Licencia o condición |
|----|----|----|
| [rnaturalearth](https://cran.r-project.org/package=rnaturalearth) | Cartografía base y capas de referencia a escalas pequeñas | [Datos Natural Earth de dominio público](https://www.naturalearthdata.com/about/terms-of-use/) |
| [osmextract](https://cran.r-project.org/package=osmextract) y [osmdata](https://cran.r-project.org/package=osmdata) | Vías, edificios, ríos y puntos de interés de OpenStreetMap. [Geofabrik publica un extracto de Ecuador](https://download.geofabrik.de/south-america/ecuador/index.html). | [ODbL con atribución y condiciones para bases adaptadas](https://www.openstreetmap.org/copyright) |
| [geobounds](https://cran.r-project.org/package=geobounds) | Límites internacionales comparables. En Ecuador, el catálogo abierto ofrece ADM0–ADM2. | [CC0 en ADM0/ADM1 y CC BY 3.0 IGO en ADM2](https://github.com/wmgeolab/geoBoundaries/tree/8ce2700661a28ee944350e2b329bbabb58d2ff83/releaseData/gbOpen/ECU) |
| [geodata](https://cran.r-project.org/package=geodata) | Rásteres de cobertura del suelo, clima y elevación. La licencia depende de cada producto. | [Las fracciones de cobertura derivadas de ESA WorldCover son CC BY 4.0](https://cran.r-project.org/web/packages/geodata/refman/geodata.html) |

Las condiciones de [GADM](https://www.gadm.org/license.html) exigen
autorización para la redistribución y el uso comercial. Para sectores o
manzanas del Censo 2022, el INEC facilita
[descargas](https://www.ecuadorencifras.gob.ec/documentos/web-inec/Geografia_Estadistica/Micrositio_geoportal/descargas.html)
sujetas a su [política de uso y
distribución](https://www.ecuadorencifras.gob.ec/documentos/web-inec/Geografia_Estadistica/Micrositio_geoportal/assets/acuerdousopoliticasmgn.pdf).

Las capas de referencia se leen con
`geoecu_leer("limite_naturalearth")`, `"adm0_geoboundaries"`,
`"adm1_geoboundaries"` o `"adm2_geoboundaries"`. Para OSM están
disponibles `"vias_osm"`, `"rios_osm"`, `"edificios_osm"` y
`"puntos_interes_osm"`. Comparten una descarga de Ecuador de Geofabrik
(aproximadamente 120 MB). Para reutilizar un extracto histórico, usa
`archivo = "ruta/ecuador.osm.pbf"`. Atribuye a OpenStreetMap y sus
colaboradores al publicar mapas.

### Cobertura de las capas, recorte y actualización

``` r

catalogo <- geoecu_capas()
catalogo[catalogo$capa %in% c("rios_osm", "cuencas_mae_n5", "precipitacion_chirps"),
         c("capa", "cobertura", "detalle_espacial", "fecha_datos",
           "licencia", "actualizacion", "fecha_cache")]
```

El catálogo describe el alcance de la fuente y el detalle de cada capa.
Por ejemplo, el inventario hidrológico del INAMHI de 2017 es continental
y el meteorológico incluye Galápagos. Las unidades de nivel 5 del MAE
representan Galápagos en una sola unidad hidrográfica. Los metadatos de
cobertura no hacen una auditoría de completitud por parroquia.

`recortar = TRUE` corta geometrías temáticas con los límites CONALI de
resolución alta. El recorte usa Ecuador si omites los filtros. Puedes
seleccionar varios territorios y cortar una sola vez contra su unión.
Los atributos originales conservan sus valores, incluidas las áreas o
longitudes de la fuente. Para medir el recorte, calcula las métricas
sobre la geometría resultante en un CRS adecuado al lugar.

``` r

rios <- geoecu_leer("rios_osm", parroquia = 120350, recortar = TRUE, crs = 32717)
km_de_rio <- sum(as.numeric(sf::st_length(rios))) / 1000
```

Para renovar OpenStreetMap, la consulta a la réplica del MAE o las
climatologías de NASA POWER, usa `actualizar = TRUE`. Con CHIRPS la
actualización se aplica a la fecha y modalidad indicadas. Las capas
versionadas siguen la edición registrada por geoecu, y los archivos
locales se gestionan desde su carpeta o con `archivo`.

### Estaciones y cuencas de Ecuador

El [inventario geográfico del
INAMHI](https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/)
tiene cuatro capas de 2017. Los nombres en el catálogo son
`estaciones_hidrologicas_automaticas_inamhi`,
`estaciones_hidrologicas_convencionales_inamhi`,
`estaciones_meteorologicas_automaticas_inamhi` y
`estaciones_meteorologicas_convencionales_inamhi`. La columna
`codigo_estacion` conserva el identificador de la fuente. Para verificar
operación, observa el [visor del INAMHI](https://inamhi.gob.ec/visor/).
Consulta sus [anuarios](https://servicios.inamhi.gob.ec/Anuarios-/) y
[curvas de
descarga](https://servicios.inamhi.gob.ec/curvas-de-descarga/) para
series observadas y calibración.

`cuencas_mae_n5` consulta una réplica pública en ArcGIS de las unidades
hidrográficas de nivel 5 del Ministerio del Ambiente y Energía, con
corte de noviembre de 2022. Cada unidad conserva su geometría completa y
el código de drenaje `codigo_pfafstetter`. Para delimitar el área
aportante a una estación concreta, usa su punto de control y la
topología del drenaje. Cita al Ministerio en mapas y análisis según [las
condiciones publicadas con el
servicio](https://www.arcgis.com/home/item.html?id=5c24bfc422e84d1aacc8c988a0a768b6).

``` r

# Consultas que descargan datos públicos
# estaciones <- geoecu_leer("estaciones_hidrologicas_automaticas_inamhi")
# cuencas <- geoecu_leer("cuencas_mae_n5", provincia = "Los Ríos")
```

### Susceptibilidad a inundaciones

El [mapa del MAG de
2024](https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000)
cubre Ecuador continental a escala 1:25.000. La ficha de datos indica
condiciones de uso no comercial. Descarga el [ZIP
oficial](http://geoportal.agricultura.gob.ec/descargar/zip/shp_susceptibilidad_inundaciones_2024.zip)
y pasa su ruta como archivo local. Para consultas repetidas puedes
extraerlo una vez y pasar el archivo SHP conservando sus componentes en
la misma carpeta, o trabajar con una copia GeoPackage.

``` r

archivo <- "ruta/al/shp_susceptibilidad_inundaciones_2024.zip"
amenaza <- geoecu_leer("susceptibilidad_inundaciones", archivo = archivo,
                       parroquia = 120350, recortar = TRUE)
tabla <- geoecu_resumir_inundaciones(archivo, provincia = "Los Ríos",
                                    nivel = c("provincia", "canton", "parroquia"))
```

La salida conserva las clases originales y calcula por separado la
superficie sin cobertura del mapa. Galápagos queda en esa categoría. El
porcentaje usa como denominador el área del territorio seleccionado.
Puedes omitir los filtros para generar el resumen nacional y su
desagregación. El script `data-raw/17_inundaciones_h0371.R` genera un
GeoPackage y un resumen sobre la cuenca preliminar de H0371.

### Clima y crecidas

| Capa | Variable | Alcance |
|----|----|----|
| `clima_power` | Temperatura media mensual cerca de la superficie, °C | Climatología regional de [NASA POWER](https://power.larc.nasa.gov/docs/services/api/temporal/climatology/), con el período informado en el objeto |
| `humedad_aire_power` | Humedad relativa del aire a 2 m, % | Misma climatología. Para el estado previo del suelo, busca una medición de [humedad del suelo](https://nsidc.org/data/smap/data). |
| `precipitacion_chirps` | Lluvia diaria estimada, mm, en una malla de 0,05° | [CHIRPS v3 sat](https://www.chc.ucsb.edu/data/chirps3). El modo preliminar permite consultar fechas recientes conforme se publiquen. |
| `cobertura_worldcover` | Clase de cobertura del suelo | [ESA WorldCover, 2021](https://esa-worldcover.org/en/data-access). El modo bajo remuestrea a cerca de 100 m. El modo alto utiliza 10 m. |

``` r

library(geoecu)
# Consultas que descargan datos públicos
# rios <- geoecu_leer("rios_osm", provincia = "Esmeraldas")
# lluvia <- geoecu_leer("precipitacion_chirps", provincia = "Esmeraldas",
#                       fecha = "2026-12-05", preliminar = TRUE)
# humedad <- geoecu_leer("humedad_aire_power", provincia = "Esmeraldas")
# suelo <- geoecu_leer("cobertura_worldcover", provincia = "Esmeraldas")
```

Para estudiar cuánto sube un río, delimita primero la cuenca aguas
arriba de una estación. Un modelo lluvia–escorrentía como
[HEC-HMS](https://www.hec.usace.army.mil/software/hec-hms/features.aspx)
estima el caudal a lo largo del tiempo a partir de la lluvia, las
condiciones iniciales y las propiedades de la cuenca. Calibra y valida
el modelo con eventos y caudales medidos. Con una [curva de descarga
vigente del INAMHI](https://servicios.inamhi.gob.ec/curvas-de-descarga/)
puedes estimar niveles en la estación dentro de su rango validado. Para
estimar profundidad y extensión de inundación, usa un modelo hidráulico
con terreno y geometría del cauce, como
[HEC-RAS](https://www.hec.usace.army.mil/software/hec-ras/documentation/HEC-RAS_6.0%202DModelingUsersManual.pdf).

Los ríos de OSM dan contexto cartográfico. Para crecidas rápidas, usa
lluvia subdiaria de estaciones, radar o productos satelitales
apropiados. Con nombres estándar de CHIRPS,
[`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md)
identifica la fecha y el producto y comprueba su coherencia con los
argumentos explícitos. `geoecu_resumir_precipitacion(lluvia, cuenca)`
pondera cada celda por la superficie que comparte con la cuenca. El
denominador de la cobertura incluye las zonas sin datos y las que quedan
fuera de la extensión del ráster. Compara `fraccion_con_datos` entre
fechas antes de interpretar la serie.

Los valores diarios de CHIRPS se desagregan desde acumulados de cinco
días. Para decisiones de seguridad, usa las [advertencias oficiales del
INAMHI](https://servicios.inamhi.gob.ec/fenomeno-el-nino/).

### Alcance territorial

Los límites CONALI incluyen las 24 provincias. El extracto ecuatoriano
de
[Geofabrik](https://download.geofabrik.de/south-america/ecuador/index.html)
abarca el continente y Galápagos.
[WorldCover](https://esa-worldcover.org/en/data-access),
[CHIRPS](https://www.chc.ucsb.edu/data/chirps3) y [NASA
POWER](https://power.larc.nasa.gov/docs/services/api/temporal/climatology/)
permiten consultas en ambas regiones. La malla y el tipo de producto
determinan el detalle útil para un territorio y un período.

La serie histórica de cobertura MAE del [Sistema Nacional de Monitoreo
de Bosques](https://snmb.ambiente.gob.ec/snmb/?page_id=713) cubre
Ecuador continental. Los archivos locales de ríos, vías, curvas de nivel
y poblados usados en H0371 tienen registros en las 23 provincias
continentales. Los establecimientos MSP de 2022 y distritos de 2018
tienen registros en las 24 provincias. La presencia en una provincia
indica que hay geometrías disponibles y la completitud requiere una
evaluación por tema.

Para elegir la escala se pueden usar los límites de CONALI y filtrar las
capas temáticas con el mismo catálogo DPA.

``` r

library(geoecu)
ecuador <- geoecu_leer("pais")
provincia <- geoecu_leer("provincias", provincia = "Los Ríos")
canton <- geoecu_leer("cantones", canton = "Montalvo")
parroquia <- geoecu_leer("parroquias", parroquia = 120350)
rios <- geoecu_leer("rios_osm", parroquia = 120350)
```

Con
[`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md)
se mide la intersección entre una capa hidrográfica y los cuatro
niveles. La salida sirve para enlazar indicadores por código DPA. La
superficie de intersección describe el área de la cuenca en cada
territorio. La estimación de área inundable requiere un modelo
hidráulico del evento.

``` r

cuencas <- geoecu_leer("cuencas_mae_n5")
# El FID distingue registros de una misma unidad con código Pfafstetter repetido.
cruce <- geoecu_cruzar_cuencas(cuencas, codigo = "FID")
```

El script `data-raw/16_cruce_dpa.R` genera las tablas
`cuencas_mae_n5_cruce_dpa.csv` y `h0371_cruce_dpa.csv`. Para H0371 se
cruzan 1.206,3 km² con 2 provincias, 5 cantones y 13 parroquias,
incluidos Bolívar y Los Ríos.

### Piloto histórico en San Pablo en Palmar (H0371)

El [Anuario Hidrológico 2014–2016 del
INAMHI](https://servicios.inamhi.gob.ec/wp-content/uploads/2023/07/Ah2014-2016-EHA.pdf)
publica nivel diario (páginas PDF 195–197) y caudal medio diario
(páginas PDF 201–203). Se recuperaron 630 días con ambos datos. La
extracción verifica los extremos mensuales contra el original. Para
revisar las marcas gráficas de calidad, como los valores reconstituidos
o dudosos, consulta las tablas del PDF.

Se reconstruyó una cuenca preliminar con las direcciones de drenaje
[HydroSHEDS a 15 segundos de
arco](https://www.hydrosheds.org/hydrosheds-core-downloads). Entre las
celdas a 2 km de la estación se eligió la que más se acerca al área
publicada por el INAMHI. La salida elegida está a 1,87 km del punto de
la estación y el área resultante es de 1.206,3 km², frente a los 1.185,5
km² publicados. El área oficial orientó esa elección.

La lluvia de [CHIRPS v3 por
pentadas](https://data.chc.ucsb.edu/products/CHIRPS/v3.0/pentads/global/cogs/)
se promedió espacialmente sobre la cuenca. El reservorio lineal se
ajustó con febrero–diciembre de 2015, tras usar enero como arranque. La
evaluación usó 29 pentadas completas de 2016. El RMSE fue de 45,6 m³/s
para el reservorio y de 44,0 m³/s al repetir el caudal de la pentada
anterior. El pico medio publicado fue de 257,8 m³/s en la pentada del 6
de marzo. El prototipo lo situó en la pentada del 11 de marzo, con 233,8
m³/s. Al aumentar 20 % la lluvia en cada pentada de evaluación, el pico
simulado subió a 280,3 m³/s. Es un ejercicio retrospectivo de
sensibilidad a escala de pentadas.

Los scripts se ejecutan desde la raíz del repositorio. Los insumos y las
salidas quedan en carpetas locales ignoradas por git.

``` sh
Rscript data-raw/08_piloto_h0371.R
Rscript data-raw/09_lluvia_h0371.R
Rscript data-raw/10_simular_h0371.R
Rscript data-raw/11_cobertura_h0371.R
Rscript data-raw/12_capas_h0371.R
Rscript data-raw/13_superficie_h0371.R
python3 data-raw/14_nivel_horario_h0371.py
python3 data-raw/14_nivel_horario_h0371.py --lluvia
```

Las salidas incluyen las series CSV, la cuenca GeoPackage, las métricas,
el gráfico y el GeoTIFF de [WorldCover
2021](https://esa-worldcover.org/en/data-access). El script de capas
consulta por extensión la cobertura vectorial de 2014 y 2016 a escala
1:100.000 del [Sistema Nacional de Monitoreo de
Bosques](https://snmb.ambiente.gob.ec/snmb/?page_id=713) en el servicio
WFS del MAE, puerto 8080. Guarda el GeoPackage
`h0371_cobertura_mae.gpkg` y el CSV de superficies por clase y subclase.
Ambos mapas cubren la cuenca preliminar. La desagregación agropecuaria
es distinta entre años, por lo que las superficies por subclase
requieren revisar la equivalencia de las leyendas antes de interpretar
cambios. Las coberturas se usan como referencia cartográfica del piloto.
El reservorio se ajustó con lluvia y caudal.

Para preparar `h0371_contexto_local.gpkg`, pasa las rutas de las dos
carpetas de insumos locales a `12_capas_h0371.R` en este orden, `CAPAS`
y `10_GIS`. El recorte incluye ríos, vías, curvas de nivel y poblados
del IGM, además de establecimientos MSP de 2022 y distritos de 2018. Los
archivos de origen y las salidas se mantienen en el entorno local.

`13_superficie_h0371.R` descarga el mosaico en la extensión de la cuenca
y produce `h0371_superficie_copernicus_glo30.tif`. El producto
[Copernicus GLO-30](https://registry.opendata.aws/copernicus-dem/) da
elevaciones de superficie a un segundo de arco con alturas referidas a
EGM2008. Sirve para revisar el relieve y el drenaje. La modelación
hidráulica del tramo requiere cotas del terreno y del fondo del cauce,
estructuras y crecidas observadas para validación.

El [visor horario del INAMHI](https://inamhi.gob.ec/visor/) publica
nivel del agua para H0371. El script 14 guarda la ventana reciente que
ofrece el visor en un CSV con horas UTC. El 11 de diciembre de 2026 se
recuperaron 720 valores horarios dentro de una ventana de 765 horas. La
serie se conserva con sus huecos. La lluvia de la cuenca y el caudal
observado de los mismos eventos siguen siendo insumos para validar el
modelo.

La última curva de H0371 que figura en el [catálogo público del
INAMHI](https://servicios.inamhi.gob.ec/curvas-de-descarga/) es válida
del 8 de agosto de 2002 al 3 de julio de 2024, para niveles entre −0,25
y 6,86 m. El episodio descrito en el [boletín del ERFEN de diciembre de
2026](https://www.inocar.mil.ec/boletin/ERFEN/erfen_20261208.pdf)
requiere confirmar con el INAMHI una curva que cubra ese período y
reunir registros subdiarios de nivel, caudal y lluvia.

### Dos episodios observados de 2026

`Rscript data-raw/15_eventos_h0371.R` reproduce los recortes del 14 al
20 de noviembre y del 3 al 9 de diciembre a partir de las capturas del
visor del 10 y 11 de diciembre de 2026. Genera dos CSV, con detalle
horario y resumen diario, y una figura. Conserva las horas sin
observación.

Los boletines ERFEN dan dos caudales medios diarios para H0371, [248,9
m³/s al 17 de
noviembre](https://www.inocar.mil.ec/boletin/ERFEN/erfen_20261119.pdf#page=4)
y [233,6 m³/s al 6 de
diciembre](https://www.inocar.mil.ec/boletin/ERFEN/erfen_20261208.pdf#page=4).
El nivel máximo entre los promedios horarios disponibles fue de 6,08 m y
5,66 m, respectivamente. Se cruzan por fecha como referencias de
distinta resolución temporal.

El visor ofreció lluvia horaria de M0391 y M1107, a 11,7 y 13,7 km del
límite de la cuenca preliminar. M0391 presentó días incompletos en ambas
ventanas. Se suma lluvia por día local cuando hay 24 horas registradas.
La precipitación preliminar CHIRPS se promedia sobre la cuenca
ponderando las áreas de intersección y se conserva la fecha del
producto. Para validar los picos faltan series de lluvia subdiaria
dentro de la cuenca y caudal continuo para los mismos eventos.

### Exposición nacional de servicios de salud y vías a inundaciones

El [flujo reproducible de
geoecu](https://github.com/f-slg/geoecu/blob/main/data-raw/19_exposicion_inundaciones_ecuador.py)
lleva el cruce del piloto H0371 a los cuatro niveles DPA y a las
unidades hidrográficas de nivel 5. Usa los inventarios MSP de julio de
2026 y MIT de 2026 de la
[IEDG](https://www.iedg.gob.ec/servicios/descargas/), el mapa MAG de
2024 y los límites CONALI en alta resolución. Registra el unicódigo MSP,
el identificador original del tramo y el FID de la cuenca. Algunas
geometrías comparten un código Pfafstetter, que se conserva como una
columna adicional.

Usa el shapefile original del MAG, los shapefiles del MSP y MIT y el CSV
MSP de la IEDG, el GeoPackage CONALI en alta resolución y el GeoJSON del
MAE. La opción `--help` muestra las rutas predeterminadas. El script
requiere Python con GDAL y GEOS. Desde el repositorio, genera primero el
resumen de superficies si aún falta y ejecuta el cruce con las rutas
locales. Los argumentos `--poblados-igm` y `--vias-igm` aceptan las
capas de referencia del IGM.

``` sh
Rscript -e 'pkgload::load_all(quiet = TRUE); geoecu_usar_carpeta("data-raw/release"); write.csv(geoecu_resumir_inundaciones(archivo = "data-raw/insumos/shp_susceptibilidad_inundaciones_2024.zip"), "data-raw/build/mag_inundaciones_2024_resumen_dpa.csv", row.names = FALSE)'
python3 data-raw/19_exposicion_inundaciones_ecuador.py
# En Linux, con los bindings Python de QGIS instalados:
QT_QPA_PLATFORM=offscreen /usr/bin/python3 data-raw/20_proyecto_qgis.py
```

Abre
`data-raw/build/exposicion-inundaciones-ecuador/exposicion_inundaciones_ecuador.qgz`.
Conserva el proyecto y el GeoPackage en la misma carpeta para moverlos
juntos. El proyecto incluye vistas guardadas de Ecuador, el continente y
Galápagos.

El GeoPackage tiene capas de provincia, cantón, parroquia y cuenca con
sus indicadores, los puntos MSP, la clase alta del MAG y los tramos
recortados. En R se puede leer `resumen_dpa.csv` con
`read.csv(archivo, colClasses = c(codigo_dpa = "character"))` para
conservar los ceros iniciales de los códigos.

- La asignación territorial utiliza la geometría del punto y conserva el
  DPA informado por el MSP para contrastarlo. Se distinguen las
  ubicaciones de unidades móviles de los establecimientos fijos.
  `establecimientos_msp.csv` guarda `dpa_parroquia_msp`, `dpa_parroq`
  (asignada con CONALI) y `asignacion_dpa`. Usa `msp_dpa_discrepa` en
  `resumen_dpa.csv` para contar las diferencias de parroquia por
  territorio asignado. En el corte del 12 de diciembre de 2026 hubo 840
  diferencias entre 2.671 ubicaciones. Para 821 de esas ubicaciones, el
  código del MSP no figuraba en el catálogo CONALI utilizado.
- `msp_no_aplicable` cuenta ubicaciones donde el MAG marca «No
  aplicable». `msp_sin_cobertura` cuenta ubicaciones fuera del mapa. En
  Galápagos el MAG carece de cobertura y la superficie alta y los
  kilómetros altos quedan sin valor.
- Los kilómetros se miden en UTM 17S y se calculan por tramo fuente. Al
  repartir el mismo tramo, los códigos CONALI y los FID hidrográficos se
  procesan en orden ascendente para contar una sola vez las porciones en
  límites compartidos. Las longitudes del MIT y del IGM se interpretan
  por separado por la coincidencia entre sus redes. El IGM aporta
  referencia histórica.
- Las intersecciones sirven para planificación territorial. La
  susceptibilidad cartográfica por sí sola no determina inundación
  actual ni transitabilidad vial.

### Insumos de las figuras temáticas

El [generador de figuras
temáticas](https://github.com/f-slg/geoecu/blob/main/data-raw/21_figuras_tematicas.R)
usa `geoecu`, `sf`, `terra`, `ggplot2`, `patchwork` y `scales`. Ejecuta
los scripts de insumos desde la raíz del repositorio. Usa
`GEOECU_CARPETA=data-raw/release` si ya tienes allí los dos GeoPackage
CONALI.

El [registro de
insumos](https://github.com/f-slg/geoecu/blob/main/data-raw/insumos-galeria.csv)
identifica las ediciones y huellas MD5 de los archivos locales usados
para las figuras publicadas. Incluye el corte de Geofabrik del 11 de
diciembre de 2026 a las 21:21:20 UTC y la climatología NASA POWER de
2001 a 2025. Los límites CONALI, Natural Earth y geoBoundaries se
identifican en
[`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md).
La verificación se limita a los archivos del registro.

| Carpeta o archivo | Preparación |
|----|----|
| Referencias Natural Earth y geoBoundaries | El generador las obtiene mediante [`geoecu_leer()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md) y reutiliza su copia en caché. |
| `data-raw/build/piloto-h0371/ficha_msp_h0371/h0371_exposicion_msp.gpkg` | GeoPackage de la ficha MSP del piloto. Prepáralo con el [script 18](https://github.com/f-slg/geoecu/blob/main/data-raw/18_ficha_msp_h0371.py), después de generar el recorte de susceptibilidad y el contexto local. |
| `data-raw/insumos/cuencas_mae_n5.geojson` | Guarda la copia del servicio de nivel 5 referenciado en [`geoecu_capas()`](https://f-slg.github.io/geoecu/reference/geoecu_capas.md). El cruce nacional usa el campo `FID` de esa fuente. |
| `data-raw/insumos/galeria/red_est*.zip` | Descarga las cuatro capas INAMHI de 2017 indicadas en el catálogo. Conserva los nombres del proveedor. |
| `data-raw/insumos/galeria/ecuador-latest.osm.pbf` | Descarga el [extracto de Ecuador](https://download.geofabrik.de/south-america/ecuador/index.html). El dibujo refleja el corte usado al generar la imagen. |
| `data-raw/insumos/galeria/T2M.csv` y `RH2M.csv` | Respuestas CSV regionales de climatología de [NASA POWER](https://power.larc.nasa.gov/docs/services/api/temporal/climatology/), una por variable, comunidad `AG` y extensión de -81° a -78° de longitud y de -3° a -1° de latitud. La figura utiliza la celda de H0371 y el período informado por el servicio. |
| `data-raw/insumos/piloto-h0371/chirps-diario-prelim/` | GeoTIFF CHIRPS v3 sat preliminar del 5 de diciembre de 2026 utilizado por el piloto. Conserva su nombre `chirps-v3.0.prelim.2026.12.05.tif`. Consulta las fuentes del episodio en la sección anterior. |
| `data-raw/build/piloto-h0371/` | Cuenca, cobertura WorldCover, coberturas históricas MAE, series de simulación y series de los episodios recientes. Se generan con los [scripts del piloto](#piloto-h0371). |
| `data-raw/build/exposicion-inundaciones-ecuador/` | Genera el resumen DPA con el [cruce nacional](#exposicion-nacional). |

En la consola de R, desde la raíz del repositorio:

``` r

source("data-raw/21_figuras_tematicas.R", encoding = "UTF-8")
figuras_tematicas()
figuras_tematicas("h0371-exposicion", salida = "mis_mapas", verificar_insumos = TRUE)
```

El generador escribe diez PNG en `man/figures/` de forma predeterminada.
Las otras imágenes del README se generan con
`data-raw/03_figuras_readme.R`. Consulta las condiciones de atribución
de cada fuente al reutilizar las figuras.

En una terminal, `--verificar-insumos` activa la misma comprobación.

## Actualizaciones

El CONALI actualiza la OTE cuando se crean cantones o parroquias por ley
u ordenanza publicada en el Registro Oficial. Las circunscripciones
creadas después del 17 de julio de 2026 no aparecen hasta la siguiente
versión de datos de geoecu. Si notas una diferencia, abre un
[issue](https://github.com/f-slg/geoecu/issues/new/choose) indicando el
Registro Oficial correspondiente.
