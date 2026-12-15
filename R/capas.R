#' Consultar y leer las capas de geoecu
#'
#' `geoecu_capas()` muestra el origen, cobertura, detalle espacial, fecha,
#' licencia y disponibilidad local de cada capa. Consultar el catálogo
#' no descarga datos.
#'
#' `geoecu_leer()` devuelve capas vectoriales `sf` y rásteres `SpatRaster`.
#' Las capas de la DPA usan la
#' misma descarga y caché de [read_dpa]. La capa `"pais"` reúne los límites
#' de CONALI del continente, Galápagos y las zonas en estudio. La selección de localidades de
#' Natural Earth viene incluida en el paquete y está pensada para mapas
#' generales. Sus códigos DPA se asignaron por intersección con CONALI.
#'
#' Para establecimientos de salud, descarga el archivo del MSP desde la IEDG
#' y extrae `20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv`. Pasa la ruta en
#' `archivo` o coloca ese CSV en la carpeta de [geoecu_usar_carpeta()].
#' La capa devuelve el identificador, el nombre y los códigos DPA publicados
#' por el MSP. Por defecto se filtra por esos códigos, con los nombres y
#' códigos de consulta resueltos en el catálogo CONALI. Usa
#' \code{recortar = TRUE} para seleccionar por la coordenada y el límite
#' CONALI. En ambos casos se conservan los códigos del inventario.
#'
#' Las capas externas de Natural Earth y geoBoundaries son referencias
#' cartográficas. OpenStreetMap se lee desde un extracto compartido de
#' Geofabrik. `puntos_interes_osm` incluye nodos etiquetados como lugares de
#' interés. Los filtros territoriales seleccionan vectores por intersección
#' y recortan los rásteres con los límites de CONALI.
#' En edificios de OSM se reparan las huellas inválidas y se conservan las
#' partes con superficie y sus atributos originales.
#'
#' Las redes de estaciones del INAMHI corresponden a un inventario de 2017.
#' Se conserva el código institucional en `codigo_estacion`. Las unidades
#' hidrográficas de nivel 5 del MAE conservan su geometría y llevan el código
#' de drenaje en `codigo_pfafstetter`. Consulta las fuentes y fechas en
#' `geoecu_capas()`.
#'
#' `susceptibilidad_inundaciones` lee la cartografía del MAG de 2024 a
#' escala 1:25.000 para Ecuador continental. Usa el ZIP oficial, el
#' shapefile completo o una copia GeoPackage o GeoJSON en `archivo`.
#' La columna `clase_susceptibilidad` conserva las categorías del MAG.
#' [geoecu_resumir_inundaciones()] calcula las superficies por código DPA.
#'
#' ESA WorldCover muestra clases de cobertura del suelo de 2021. NASA POWER
#' ofrece climatologías de temperatura (°C) y humedad relativa del aire (%)
#' a 2 m, con doce capas mensuales y el período de la fuente en el atributo
#' `periodo_climatologico`. CHIRPS v3 sat estima precipitación diaria en mm
#' a 0,05 grados. Su distribución dentro de cada grupo de cinco días se
#' deriva de IMERG. Estas capas se leen con el paquete opcional `terra`.
#' [geoecu_resumir_precipitacion()] calcula la media y la cobertura de
#' una cuenca a partir de una capa de precipitación.
#'
#' Para un GeoTIFF local de CHIRPS, se reconocen los nombres
#' `chirps-v3.0.sat.AAAA.MM.DD.tif` (final) y
#' `chirps-v3.0.prelim.AAAA.MM.DD.tif` (preliminar). La fecha indicada en
#' el nombre, el GeoTIFF y los argumentos debe coincidir si se dispone de
#' varias fuentes. Un `preliminar` explícito debe concordar con el nombre.
#' Consulta la fecha con `terra::time(x)` y el producto con
#' `attr(x, "producto_chirps")` (`"prelim"` o `"final"`). Si se desconoce
#' alguno de estos datos, su valor es `NA`.
#'
#' @param capa Identificador devuelto en la columna `capa` del catálogo.
#' @param provincia,canton,parroquia Nombres o códigos DPA, como en
#'   [read_dpa]. Los filtros se aplican por atributos cuando la capa tiene
#'   el código correspondiente, o por intersección espacial. La capa
#'   `"pais"` se consulta sin filtros. Delimita edificios y puntos de
#'   interés de OSM, y WorldCover a 10 m, con al menos un filtro territorial.
#' @param resolucion Para la DPA, `"baja"` o `"alta"`. Para WorldCover en
#'   línea, `"baja"` (cerca de 100 m, por defecto) o `"alta"` (10 m).
#' @param crs Sistema de coordenadas de salida. Por defecto, EPSG:4326.
#' @param archivo Ruta opcional al archivo local de la fuente. Para OSM,
#'   indica un .osm.pbf. Para WorldCover o CHIRPS, indica un GeoTIFF.
#'   Para NASA POWER, indica el CSV regional de la variable solicitada.
#' @param fecha Fecha de precipitación CHIRPS en formato `"AAAA-MM-DD"`.
#'   Es obligatoria para la descarga.
#' @param preliminar Indica si se usa CHIRPS preliminar para fechas
#'   recientes. Por defecto se descarga la serie final. Con `archivo`, se
#'   deduce del nombre si se omite. Para archivos renombrados, indica
#'   `TRUE` si el producto es preliminar o `FALSE` si es final.
#' @param recortar Si es `TRUE`, recorta las capas vectoriales temáticas al
#'   límite de CONALI y conserva sus atributos. Sin filtros se usa el límite
#'   nacional. La selección por defecto conserva las geometrías completas.
#'   El recorte de puntos usa su ubicación. Los rásteres y las capas de
#'   límites administrativos siguen su lógica habitual.
#' @param actualizar Si es `TRUE`, descarga de nuevo la fuente del MAE,
#'   OpenStreetMap o NASA POWER, o el archivo CHIRPS de la fecha indicada.
#'   Usa esta opción sin `archivo`. La descarga validada sustituye la
#'   copia de la caché. Los archivos de la carpeta configurada se conservan.
#'   En NASA POWER se comprueban el parámetro y los datos mensuales antes
#'   de reemplazar el CSV en caché.
#' @return `geoecu_capas()` devuelve un `data.frame`. La columna `disponible`
#'   indica si la capa viene incluida o si el archivo se encuentra en caché
#'   o en la carpeta local. `fecha_cache` indica la fecha y hora de
#'   modificación UTC del archivo fijo en caché, cuando existe.
#'   `actualizacion` indica cómo se renueva la capa. Los archivos por
#'   fecha o región se consultan a través de `geoecu_leer()`.
#'   La cobertura describe dónde hay datos de la fuente, con un nivel
#'   de detalle que varía entre capas. `geoecu_leer()` devuelve un objeto
#'   `sf` o `SpatRaster`, según la capa.
#' @export
#' @examples
#' geoecu_capas()
#' geoecu_leer("localidades", provincia = "Loja")
geoecu_capas <- function() {
  niveles <- c("pais", unname(.geoecu_niveles))
  resoluciones <- rep(.geoecu_resoluciones, times = length(niveles))
  nombre <- rep(niveles, each = length(.geoecu_resoluciones))
  dpa <- data.frame(
    capa = nombre, geometria = "MULTIPOLYGON", resolucion = resoluciones,
    fuente = "CONALI", version = .geoecu_version_datos,
    fecha_datos = "2026-07-17", licencia = "CC BY",
    url = "https://www.datosabiertos.gob.ec/dataset/organizacion-territorial-parroquial",
    cobertura = .cobertura_ecuador,
    detalle_espacial = ifelse(resoluciones == "alta",
                              "Geometr\u00eda detallada", "Geometr\u00eda simplificada"),
    actualizacion = "edici\u00f3n del paquete",
    archivo = .nombre_archivo(resoluciones),
    md5 = unname(.geoecu_md5[resoluciones]), acceso = "descarga",
    disponible = vapply(resoluciones, geoecu_datos_disponibles, logical(1),
                        USE.NAMES = FALSE),
    fecha_cache = .fecha_cache(file.path(geoecu_cache_dir(), .nombre_archivo(resoluciones)))
  )

  tematicas <- data.frame(
    capa = c("localidades", "establecimientos_salud"),
    geometria = "POINT", resolucion = NA_character_,
    fuente = c("Natural Earth", "Ministerio de Salud P\u00fablica (IEDG)"),
    version = c("5.1.2", "2026-07"),
    fecha_datos = NA_character_, licencia = c("Dominio p\u00fablico", NA_character_),
    url = c("https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-populated-places/",
            "https://www.iedg.gob.ec/servicios/descargas/"),
    cobertura = c(.cobertura_ecuador, "Inventario nacional del MSP"),
    detalle_espacial = c("Selecci\u00f3n de localidades (1:10 000 000)", "Establecimientos georreferenciados"),
    actualizacion = c("edici\u00f3n del paquete", "archivo local"),
    archivo = c("localidades.csv", .geoecu_archivo_salud),
    md5 = NA_character_, acceso = c("incluida", "archivo local"),
    disponible = c(TRUE, !is.null(.archivo_local(.geoecu_archivo_salud))),
    fecha_cache = NA_character_
  )
  fuentes <- .fuentes_complementarias()
  fuentes$disponible <- vapply(seq_len(nrow(fuentes)), function(i) {
    .cache_fuente_disponible(fuentes[i, ])
  }, logical(1))
  fuentes$fecha_cache <- .fecha_cache(.ruta_fuente(fuentes))
  rbind(dpa, tematicas, fuentes[names(dpa)])
}

#' @rdname geoecu_capas
#' @export
geoecu_leer <- function(capa, provincia = NULL, canton = NULL, resolucion = NULL,
                        crs = 4326, archivo = NULL, fecha = NULL,
                        preliminar = FALSE, parroquia = NULL, recortar = FALSE,
                        actualizar = FALSE) {
  niveles <- c("pais", unname(.geoecu_niveles))
  fuentes <- .fuentes_complementarias()
  capas <- c(niveles, "localidades", "establecimientos_salud", fuentes$capa)
  if (missing(capa) || !is.character(capa) || length(capa) != 1L ||
      is.na(capa) || !capa %in% capas) {
    stop("Elige una capa de geoecu_capas().", call. = FALSE)
  }
  if (!is.logical(recortar) || length(recortar) != 1L || is.na(recortar)) {
    stop("`recortar` debe ser TRUE o FALSE.", call. = FALSE)
  }
  if (!is.logical(actualizar) || length(actualizar) != 1L || is.na(actualizar)) {
    stop("`actualizar` debe ser TRUE o FALSE.", call. = FALSE)
  }
  if (actualizar && (!is.null(archivo) ||
      !capa %in% fuentes$capa[fuentes$actualizacion == "descarga a petici\u00f3n"])) {
    stop("Usa `actualizar = TRUE` sin `archivo` en las capas con descarga a petici\u00f3n.",
         call. = FALSE)
  }
  if (capa == "pais" && !all(vapply(list(provincia, canton, parroquia), is.null, logical(1)))) {
    stop("Consulta 'pais' sin filtros o elige una capa de la DPA.", call. = FALSE)
  }
  if (capa == "provincias" && !is.null(canton)) {
    stop("Elige la capa 'cantones' para filtrar por cant\u00f3n.", call. = FALSE)
  }
  if (capa %in% c("provincias", "cantones") && !is.null(parroquia)) {
    stop("Elige la capa 'parroquias' para filtrar por parroquia.", call. = FALSE)
  }
  if (capa == "localidades" && !is.null(archivo)) {
    stop("La capa 'localidades' se lee del paquete.", call. = FALSE)
  }
  if (!is.null(archivo)) {
    if (!is.character(archivo) || length(archivo) != 1L || is.na(archivo) ||
        !file.exists(archivo) || dir.exists(archivo)) {
      stop("Indica la ruta de un archivo local existente en `archivo`.", call. = FALSE)
    }
  }
  if (!capa %in% c(niveles, "cobertura_worldcover") && !is.null(resolucion)) {
    stop("Usa `resolucion = NULL` para las capas vectoriales de fuente externa.",
         call. = FALSE)
  }

  if (capa != "precipitacion_chirps" &&
      (!is.null(fecha) || !identical(preliminar, FALSE))) {
    stop("Usa `fecha` y `preliminar` con `precipitacion_chirps`.", call. = FALSE)
  }
  if (capa == "precipitacion_chirps") {
    if (!is.logical(preliminar) || length(preliminar) != 1L || is.na(preliminar)) {
      stop("`preliminar` debe ser TRUE o FALSE.", call. = FALSE)
    }
    if (!is.null(fecha) || is.null(archivo)) fecha <- .fecha_chirps(fecha)
    if (!is.null(archivo) && missing(preliminar)) preliminar <- NULL
  }

  filtros <- .filtros_dpa(provincia, canton, parroquia)
  if (capa %in% niveles) {
    if (is.null(resolucion)) resolucion <- "baja"
    resolucion <- match.arg(resolucion, .geoecu_resoluciones)
    if (is.null(archivo)) archivo <- .ruta_datos(resolucion)
    x <- if (capa == "pais") .leer_pais(archivo) else .leer_geopackage(archivo, capa, filtros)
    return(.finalizar(x, crs))
  }

  if (capa %in% c("localidades", "establecimientos_salud")) {
    x <- switch(capa,
      localidades = .leer_localidades(),
      establecimientos_salud = .leer_establecimientos(archivo)
    )
    if (recortar) {
      return(.finalizar(.filtrar_geometrias(x, .territorio_fuente(filtros), TRUE), crs))
    }
    if (capa == "localidades" && !is.null(filtros$dpa_parroq)) {
      x <- .filtrar_geometrias(x, .territorio_fuente(filtros))
      filtros$dpa_parroq <- NULL
    }
    return(.finalizar(.filtrar_atributos(x, filtros), crs))
  }

  if (capa %in% fuentes$capa[fuentes$geometria == "RASTER"]) {
    if (!requireNamespace("terra", quietly = TRUE)) {
      stop("Instala el paquete 'terra' para leer las capas r\u00e1ster.", call. = FALSE)
    }
    if (capa == "cobertura_worldcover" && is.null(archivo)) {
      archivo <- .archivo_local(.geoecu_archivo_worldcover)
    }
    territorio <- if (is.null(archivo) || length(filtros)) .territorio_fuente(filtros)
    if (!is.null(territorio) && !nrow(territorio)) {
      stop("El filtro territorial no devuelve unidades para el r\u00e1ster.", call. = FALSE)
    }
    if (capa == "precipitacion_chirps") {
      return(.leer_chirps(archivo, territorio, crs, fecha, preliminar, actualizar))
    }
    if (capa %in% c("clima_power", "humedad_aire_power")) {
      return(.leer_power(capa, archivo, territorio, crs, actualizar))
    }
    if (!is.null(archivo) && !is.null(resolucion)) {
      stop("Usa la resoluci\u00f3n del GeoTIFF local con `resolucion = NULL`.", call. = FALSE)
    }
    if (is.null(resolucion)) resolucion <- "baja"
    resolucion <- match.arg(resolucion, .geoecu_resoluciones)
    if (resolucion == "alta" && !length(filtros)) {
      stop("Indica una provincia, cant\u00f3n o parroquia para consultar WorldCover a 10 m.",
           call. = FALSE)
    }
    return(.leer_worldcover(archivo, territorio, resolucion, crs))
  }

  if (capa == "susceptibilidad_inundaciones") {
    territorio <- if (recortar || length(filtros)) .territorio_fuente(filtros)
    x <- .con_archivo_inundaciones(archivo, function(ruta, capa_mag, origen) {
      .leer_inundaciones(ruta, capa_mag, origen, territorio)
    })
    return(.finalizar(.filtrar_geometrias(x, territorio, recortar), crs))
  }

  fuente <- fuentes[fuentes$capa == capa, ]
  osm <- fuente$carpeta == "openstreetmap"
  if (capa %in% c("edificios_osm", "puntos_interes_osm") && !length(filtros)) {
    stop("Indica una provincia, cant\u00f3n o parroquia para delimitar la consulta de OSM.",
         call. = FALSE)
  }
  territorio <- if (osm || recortar || length(filtros)) .territorio_fuente(filtros)
  ruta <- .fuente_local(fuente, archivo, actualizar)
  if (osm) {
    x <- .finalizar(.leer_osm(capa, ruta, territorio, recortar), crs)
    if (capa == "edificios_osm") x <- .reparar_edificios_osm(x)
    return(x)
  }
  x <- if (capa == "limite_naturalearth") {
    .leer_limite_ne(ruta)
  } else if (fuente$fuente == "INAMHI") {
    .leer_estaciones_inamhi(ruta, capa)
  } else if (capa == "cuencas_mae_n5") {
    .leer_cuencas_mae(ruta)
  } else {
    .leer_vector_fuente(ruta)
  }
  .finalizar(.filtrar_geometrias(x, territorio, recortar), crs)
}

.leer_pais <- function(archivo) {
  provincias <- .leer_geopackage(archivo, "provincias")
  geometrias <- sf::st_transform(sf::st_geometry(provincias), 6933)
  pais <- sf::st_union(sf::st_make_valid(geometrias))
  sf::st_sf(codigo_pais = "ECU", pais = "Ecuador", area_km2 = sum(provincias$area_km2),
            geometry = sf::st_transform(pais, sf::st_crs(provincias)))
}

.geoecu_archivo_worldcover <- "esa_worldcover_ecu_2021.tif"

.geoecu_archivo_salud <- "20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv"

.archivo_local <- function(nombre) {
  carpeta <- .carpeta_usuario()
  if (is.null(carpeta)) return(NULL)
  ruta <- file.path(carpeta, nombre)
  if (file.exists(ruta) && !dir.exists(ruta)) ruta else NULL
}

.leer_localidades <- function() {
  archivo <- system.file("extdata", "localidades.csv", package = "geoecu")
  x <- utils::read.csv(archivo, encoding = "UTF-8",
                       colClasses = c(id = "character", dpa_provin = "character",
                                      dpa_canton = "character"))
  sf::st_as_sf(x, coords = c("longitud", "latitud"), crs = 4326)
}

.leer_establecimientos <- function(archivo) {
  if (is.null(archivo)) archivo <- .archivo_local(.geoecu_archivo_salud)
  if (is.null(archivo)) {
    stop("Extrae ", .geoecu_archivo_salud,
         " de la descarga de la IEDG e indica su ruta en `archivo`.",
         call. = FALSE)
  }

  lineas <- readLines(archivo, encoding = "UTF-8", warn = FALSE)
  if (!all(validUTF8(lineas))) lineas <- iconv(lineas, "CP1252", "UTF-8")
  campos <- c("UNI_CODIGO", "NOMBRE_OFICIAL", "DPA_PROVIN", "DPA_CANTON",
              "DPA_PARROQ", "LONGITUD", "LATITUD")
  datos <- utils::read.csv2(text = lineas, colClasses = "character",
                            strip.white = TRUE, na.strings = c("", "NA"))
  if (!all(campos %in% names(datos))) {
    stop("El CSV del MSP debe incluir: ", paste(campos, collapse = ", "), ".",
         call. = FALSE)
  }

  longitud <- suppressWarnings(as.numeric(sub(",", ".", datos$LONGITUD, fixed = TRUE)))
  latitud <- suppressWarnings(as.numeric(sub(",", ".", datos$LATITUD, fixed = TRUE)))
  if (any(!is.finite(longitud) | !is.finite(latitud) |
          abs(longitud) > 180 | abs(latitud) > 90)) {
    stop("El CSV del MSP contiene coordenadas ausentes o inv\u00e1lidas.", call. = FALSE)
  }
  x <- data.frame(id = datos$UNI_CODIGO, nombre = datos$NOMBRE_OFICIAL,
                  dpa_provin = formatear_codigo(datos$DPA_PROVIN, "provincia"),
                  dpa_canton = formatear_codigo(datos$DPA_CANTON, "canton"),
                  dpa_parroq = formatear_codigo(datos$DPA_PARROQ, "parroquia"),
                  longitud = longitud, latitud = latitud)
  sf::st_as_sf(x, coords = c("longitud", "latitud"), crs = 4326)
}
