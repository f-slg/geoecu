# Galería cartográfica del Ecuador

La galería muestra **mapas generados directamente con las capas de
geoecu**. Los ejemplos son ejecutables: las geometrías provienen de los
GeoPackages publicados con el paquete y se descargan la primera vez que
se utilizan. No se emplean territorios ni datos inventados.

``` r

library(geoecu)
library(ggplot2)
```

## 1. Provincias: límites y clasificación territorial

La capa provincial incluye **24 provincias** más **una zona en
estudio**. El código DPA provincial se encuentra en `dpa_provin`.

``` r

prov <- reubicar_galapagos(read_provincias(crs = 32717))
ggplot(prov) +
  geom_sf(aes(fill = provincia), color = "white", linewidth = 0.25) +
  geom_sf(data = marco_galapagos(prov), fill = NA, color = "grey65") +
  guides(fill = "none") +
  labs(title = "Provincias del Ecuador",
       subtitle = "Límites provinciales · CONALI / DPA") +
  theme_void()
```

![](galeria_files/figure-html/provincias-1.png)

Para filtrar una provincia concreta sin reubicar las islas:

``` r

loja <- read_provincias(provincia = "Loja", resolucion = "alta")
ggplot(loja) +
  geom_sf(fill = "#DCEAF2", color = "#0F2233", linewidth = 0.4) +
  labs(title = "Provincia de Loja · alta resolución") +
  theme_void()
```

![](galeria_files/figure-html/loja-provincias-1.png)

## 2. Cantones: mapa temático nacional

**223 cantones y dos zonas en estudio**. Como indicador real de ejemplo,
contamos las parroquias del catálogo DPA para cada cantón; se conservan
también las zonas en estudio para la continuidad cartográfica.

``` r

conteo <- as.data.frame(table(dpa$dpa_canton), stringsAsFactors = FALSE)
names(conteo) <- c("codigo", "n_parroquias")
conteo$n_parroquias <- as.integer(conteo$n_parroquias)

cant <- geoecu_unir(conteo, codigo = "codigo", nivel = "canton", crs = 32717)
cant <- reubicar_galapagos(cant)

ggplot() +
  geom_sf(data = cant, aes(fill = n_parroquias),
          color = "white", linewidth = 0.08) +
  geom_sf(data = prov, fill = NA, color = "#0F2233", linewidth = 0.35) +
  geom_sf(data = marco_galapagos(prov),
          fill = NA, color = "grey65") +
  scale_fill_gradient(low = "#FFF4D2", high = "#8C3B12",
                      name = "N.º parroquias") +
  labs(title = "Cantones del Ecuador",
       subtitle = "Número de parroquias por cantón · conteo DPA") +
  theme_void() +
  theme(legend.position = "bottom")
```

![](galeria_files/figure-html/cantones-1.png)

Para representar **casos epidemiológicos o coberturas** reemplaza
`conteo` por tu tabla agregada a nivel cantonal y utiliza
[`geoecu_unir()`](https://f-slg.github.io/geoecu/reference/geoecu_unir.md).
Los códigos que vienen de Excel se normalizan automáticamente.

## 3. Parroquias: cabeceras cantonales y parroquias rurales

**1048 unidades parroquiales** más **tres zonas en estudio**. La columna
`tipo` distingue cabeceras cantonales, parroquias rurales y zonas en
estudio.

``` r

parr <- reubicar_galapagos(read_parroquias(crs = 32717))
ggplot() +
  geom_sf(data = parr, aes(fill = tipo),
          color = "white", linewidth = 0.04) +
  geom_sf(data = prov, fill = NA, color = "#0F2233", linewidth = 0.3) +
  geom_sf(data = marco_galapagos(prov),
          fill = NA, color = "grey65") +
  scale_fill_manual(
    values = c("cabecera cantonal" = "#C2410C",
               "parroquia rural" = "#F6E7C8",
               "zona en estudio" = "grey80"),
    name = "Tipo de unidad"
  ) +
  labs(title = "Parroquias del Ecuador",
       subtitle = "Clasificación administrativa · datos CONALI") +
  theme_void() +
  theme(legend.position = "bottom")
```

![](galeria_files/figure-html/parroquias-1.png)

### Detalle ampliado: parroquias de Puyango, Loja

En el acercamiento se usa `resolucion = "alta"` para conservar el
detalle cartográfico, con nombres y límites parroquiales.

``` r

puyango <- read_parroquias(provincia = "Loja",
                           canton = "Puyango", resolucion = "alta")
ggplot(puyango) +
  geom_sf(aes(fill = tipo), color = "#0F2233", linewidth = 0.45) +
  geom_sf_text(aes(label = parroquia), size = 3,
               color = "#0F2233", check_overlap = TRUE) +
  scale_fill_manual(values = c("cabecera cantonal" = "#C2410C",
                               "parroquia rural" = "#F6E7C8"),
                    name = "Tipo") +
  labs(title = "Cantón Puyango: detalle parroquial",
       subtitle = "Geometrías de alta resolución") +
  theme_void() +
  theme(legend.position = "bottom")
```

![](galeria_files/figure-html/detalle-puyango-1.png)

Las antiguas parroquias urbanas se incluyen en su **cabecera cantonal**
y no aparecen como polígonos separados en la versión 0.4.0.

## 4. Superposición y sistema de coordenadas

Para superponer niveles en un mismo mapa usa el **mismo CRS**. El
ejemplo siguiente muestra límites cantonales y parroquiales de Loja sin
trasladar coordenadas.

``` r

loja_c <- read_cantones(provincia = "Loja", crs = 32717)
loja_p <- read_parroquias(provincia = "Loja", crs = 32717)

ggplot() +
  geom_sf(data = loja_p, fill = "#F6E7C8",
          color = "white", linewidth = 0.13) +
  geom_sf(data = loja_c, fill = NA,
          color = "#0F2233", linewidth = 0.5) +
  labs(title = "Loja: límites cantonales y parroquiales",
       subtitle = "Superposición de capas en EPSG:32717") +
  theme_void()
```

![](galeria_files/figure-html/capas-loja-1.png)

El EPSG:4326 se utiliza por defecto para visualización general. Para
análisis de distancias o áreas se requiere elegir un CRS proyectado
adecuado al ámbito de estudio. **No calcules medidas sobre geometrías
reubicadas** mediante
[`reubicar_galapagos()`](https://f-slg.github.io/geoecu/reference/reubicar_galapagos.md).

## Galería de capas y análisis temáticos

Diez figuras generadas con datos de Ecuador, desde el detalle urbano
hasta el análisis nacional y por cuenca. Cada figura conserva sus
fuentes, unidades y fecha. [Generador de las
figuras](https://github.com/f-slg/geoecu/blob/main/data-raw/21_figuras_tematicas.R)
· [Insumos y pasos de
reproducción](https://f-slg.github.io/geoecu/articles/datos.html#figuras-tematicas)

### Límites de referencia, localidades y detalle cantonal

![Mapa de Ecuador continental con localidades y contornos de referencia.
Acercamiento a Puyango con parroquias CONALI y el contorno ADM2 de
geoBoundaries.](../reference/figures/README-referencias.png)

CONALI proporciona las geometrías y códigos para uniones DPA. Natural
Earth aporta un contorno general y 37 localidades de referencia.
geoBoundaries ofrece ADM0, ADM1 y ADM2 con versiones y niveles de
detalle propios. El acercamiento a Puyango muestra cómo superponer estas
fuentes cuando necesitas contexto para un mapa a distintas escalas.
[Natural Earth](https://www.naturalearthdata.com/) · [geoBoundaries
gbOpen
Ecuador](https://github.com/wmgeolab/geoBoundaries/tree/8ce2700661a28ee944350e2b329bbabb58d2ff83/releaseData/gbOpen/ECU)

### Hidrografía, estaciones y cuencas

![Mapa continental con cuencas MAE y estaciones INAMHI. Barras de
superficie de H0371 en cinco
cantones.](../reference/figures/README-hidrografia.png)

Las unidades MAE son polígonos de nivel 5 y las estaciones corresponden
al inventario INAMHI **2017**. El recuadro de barras mide cuántos km² de
la cuenca preliminar H0371 se encuentran dentro de cada cantón.
[`geoecu_cruzar_cuencas()`](https://f-slg.github.io/geoecu/reference/geoecu_cruzar_cuencas.md)
calcula también el total nacional y los cruces provincial y parroquial.
Para un cauce concreto, delimita el área aportante al punto de control.
[INAMHI](https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/) ·
[Unidades hidrográficas del
MAE](https://www.arcgis.com/home/item.html?id=5c24bfc422e84d1aacc8c988a0a768b6)

### Ríos, vías, edificios y puntos de interés

![Mapa de Loja con cursos de agua en azul, vías en ocre, edificios en
gris y puntos de interés en
verde.](../reference/figures/README-osm-loja.png)

Cuatro capas de OpenStreetMap provienen del mismo extracto de Ecuador,
lo que permite superponerlas con un solo insumo. El mapa amplía la
cabecera cantonal de Loja. Las vías y los ríos se pueden filtrar por
DPA. Los edificios y puntos de interés requieren indicar al menos una
provincia, cantón o parroquia. [Datos © OpenStreetMap y sus
colaboradores](https://www.openstreetmap.org/copyright) · [Extracto de
Geofabrik](https://download.geofabrik.de/south-america/ecuador/index.html)

### Temperatura, humedad relativa y precipitación

![Series mensuales de temperatura y humedad cerca de H0371 y mapa CHIRPS
de lluvia estimada el 5 de diciembre de
2026.](../reference/figures/README-clima.png)

NASA POWER aporta doce capas por variable, con el período 2001–2025 para
las curvas mostradas. `humedad_aire_power` mide humedad relativa del
**aire** a 2 m. El mapa combina un corte diario de CHIRPS v3 sat
preliminar con la cuenca H0371. Para series diarias, puedes iterar sobre
fechas y conservar la modalidad preliminar o final en tus metadatos.
[NASA
POWER](https://power.larc.nasa.gov/docs/services/api/temporal/climatology/)
· [CHIRPS v3](https://www.chc.ucsb.edu/data/chirps3)

### Cobertura del suelo y mapas históricos

![Mapa WorldCover 2021 de H0371 y barras de clases generales de
cobertura de MAE 2014 y
2016.](../reference/figures/README-cobertura-suelo.png)

El piloto recorta WorldCover 2021 a la cuenca y lo remuestrea a cerca de
**100 m**. Puedes consultar el producto de **10 m** delimitando un
territorio. Las barras resumen las clases generales que figuran en los
mapas históricos MAE a **1:100.000**. Para medir cambios entre fechas,
hace falta homologar leyendas, métodos y escalas. [ESA
WorldCover](https://esa-worldcover.org/en/data-access) · [Monitoreo de
Bosques del MAE](https://snmb.ambiente.gob.ec/snmb/?page_id=713)

### Susceptibilidad a inundaciones por territorio

![Mapa del porcentaje de cada provincia en clase alta, Galápagos en
gris, y barras de superficie alta por
provincia.](../reference/figures/README-susceptibilidad.png)

El color del mapa se calcula sobre la **superficie total de cada
provincia**. Las barras muestran área absoluta en km². Con el ZIP MAG,
[`geoecu_resumir_inundaciones()`](https://f-slg.github.io/geoecu/reference/geoecu_resumir_inundaciones.md)
devuelve las clases originales y la superficie sin cobertura. Galápagos
entra en esa última categoría. La escala 1:25.000 orienta el análisis
territorial. [Cartografía MAG
2024](https://www.datosabiertos.gob.ec/dataset/mapa-susceptibilidad-a-inundaciones-escala-1-25-000)

### Establecimientos de salud y red vial estatal

![Barras provinciales de establecimientos fijos y kilómetros de vías
estatales en clase alta.](../reference/figures/README-exposicion.png)

El panel de salud cuenta establecimientos **fijos**. El cruce conserva
también las **8 ubicaciones registradas de unidades móviles** en clase
alta y los registros con «No aplicable» o «Sin cobertura». El panel vial
mide únicamente los segmentos intersectados de la red MIT. Los
resultados incluyen tablas DPA, unidades MAE y capas para QGIS. Las
capas históricas IGM se pueden añadir como insumo local. [Inventarios
MSP y MIT](https://www.iedg.gob.ec/servicios/descargas/) · [Reproducir
el cruce
nacional](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

### Mapa de establecimientos y accesos en H0371

![Cuenca H0371 con polígonos de susceptibilidad alta, puntos del MSP y
la E491. El segundo panel amplía el sector de 24 de Mayo en
Montalvo.](../reference/figures/README-h0371-exposicion.png)

El mapa ubica los puntos de **24 de Mayo** y **Estero de la Plata** en
la cuenca y amplía el tramo de la **E491** alrededor de Montalvo. El
registro de Estero de la Plata requiere verificar la coordenada con el
distrito. El cruce ayuda a priorizar la revisión de accesos y la
continuidad de servicios. Datos de operación y transitabilidad se
verifican con las instituciones responsables. [Inventarios MSP y
MIT](https://www.iedg.gob.ec/servicios/descargas/) · [Cruce y productos
para
QGIS](https://f-slg.github.io/geoecu/articles/datos.html#exposicion-nacional)

### Nivel observado y lluvia estimada en H0371

![Nivel máximo horario disponible por día y lluvia CHIRPS para dos
episodios de 2026 en la estación
H0371.](../reference/figures/README-h0371-eventos.png)

Los máximos diarios se calculan con las horas disponibles del INAMHI. La
lluvia diaria es una estimación media de CHIRPS sobre la cuenca. El
signo × indica un día sin dato de lluvia. En el piloto puedes revisar
qué horas faltan, comparar las series con estaciones cercanas y
consultar los caudales medios diarios de los boletines ERFEN. [Visor
INAMHI](https://inamhi.gob.ec/visor/) · [Series y episodios del
piloto](https://f-slg.github.io/geoecu/articles/datos.html#dos-episodios-observados-de-2026)

### Simulación de crecidas y sensibilidad a la lluvia

![Caudal observado en H0371 y dos curvas simuladas para 2016, con lluvia
de referencia y con 20 por ciento
adicional.](../reference/figures/README-h0371-simulacion.png)

El reservorio lineal usa totales de cinco días. En la evaluación de 2016
el error RMSE fue **45,6 m³/s** frente a **44,0 m³/s** al repetir el
caudal anterior. Con +20 % de lluvia, el pico simulado pasó de **233,8 a
280,3 m³/s**. Sirve para explorar sensibilidad histórica al caudal. Una
alerta, una estimación de nivel o un mapa de profundidad requieren datos
y calibración específicos de la cuenca, el evento y el cauce. [Método y
resultados del
piloto](https://f-slg.github.io/geoecu/articles/datos.html#piloto-h0371)

## Reproducir las imágenes de la página principal

Para generar las ilustraciones a alta resolución incluidas en el README,
usa una copia del repositorio y ejecuta:

``` r

# Desde la raíz del repositorio, en la consola de R:
source("data-raw/03_figuras_readme.R")
source("data-raw/21_figuras_tematicas.R", encoding = "UTF-8")
figuras_tematicas(c("referencias", "h0371-exposicion"), salida = "mis_mapas")
```

Este script utiliza `ggplot2`, `patchwork` y `scales`. Las figuras
`README-provincias.png`, `README-cantones.png` y `README-parroquias.png`
se guardan en `man/figures/` y son independientes de los gráficos
generados automáticamente en este artículo.

**Fuente cartográfica:** Organización Territorial del Estado, CONALI,
Ministerio de Gobierno del Ecuador, datos abiertos CC BY.
