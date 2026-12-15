.fuentes_clima <- function() {
  data.frame(
    capa = c("clima_power", "humedad_aire_power", "precipitacion_chirps"),
    geometria = "RASTER", resolucion = NA_character_,
    fuente = c("NASA POWER", "NASA POWER", "Climate Hazards Center, UC Santa Barbara"),
    version = c("climatolog\u00eda mensual", "climatolog\u00eda mensual", "CHIRPS v3 sat"),
    fecha_datos = NA_character_, licencia = "CC BY 4.0",
    url = c(rep("https://power.larc.nasa.gov/docs/services/api/temporal/climatology/", 2L),
            "https://www.chc.ucsb.edu/data/chirps3"),
    cobertura = .cobertura_ecuador,
    detalle_espacial = c(rep("0,5 x 0,625 grados", 2L), "0,05 grados, celdas terrestres"),
    actualizacion = "descarga a petici\u00f3n",
    archivo = NA_character_, md5 = NA_character_,
    acceso = c("servicio en l\u00ednea", "servicio en l\u00ednea", "descarga por fecha"),
    carpeta = NA_character_, descarga = NA_character_
  )
}

.fecha_chirps <- function(fecha) {
  if (length(fecha) != 1L ||
      !(inherits(fecha, "Date") || is.character(fecha)) || is.na(fecha) ||
      !grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", as.character(fecha))) {
    stop("Indica una fecha en formato AAAA-MM-DD para la precipitaci\u00f3n CHIRPS.",
         call. = FALSE)
  }
  dia <- as.Date(fecha, format = "%Y-%m-%d")
  if (is.na(dia) || dia < as.Date("1998-01-01") || dia > Sys.Date()) {
    stop("El producto CHIRPS sat cubre fechas desde 1998 hasta el presente.",
         call. = FALSE)
  }
  dia
}

.leer_chirps <- function(archivo, territorio, crs, fecha, preliminar, actualizar = FALSE) {
  producto <- if (is.null(preliminar)) NA_character_ else if (preliminar) "prelim" else "final"
  if (is.null(archivo)) {
    servidor <- .fuentes_clima()
    servidor <- servidor[servidor$capa == "precipitacion_chirps", ]
    tipo <- if (preliminar) "prelim" else "sat"
    servidor$carpeta <- paste0("chirps-v3-", producto, "-sat")
    servidor$archivo <- paste0("chirps-v3.0.", tipo, ".", format(fecha, "%Y.%m.%d"), ".tif")
    servidor$descarga <- paste0("https://data.chc.ucsb.edu/products/CHIRPS/v3.0/daily/",
                               producto, "/sat/", format(fecha, "%Y"), "/", servidor$archivo)
    archivo <- .fuente_local(servidor, NULL, actualizar)
  } else {
    nombre <- tolower(basename(archivo))
    patron <- "^chirps-v3[.]0[.](sat|prelim)[.]([0-9]{4}[.][0-9]{2}[.][0-9]{2})[.]tiff?$"
    campos <- regmatches(nombre, regexec(patron, nombre))[[1L]]
    if (length(campos)) {
      fecha_nombre <- .fecha_chirps(chartr(".", "-", campos[3L]))
      producto_nombre <- if (campos[2L] == "prelim") "prelim" else "final"
      if (!is.null(fecha) && fecha != fecha_nombre) {
        stop("`fecha` no coincide con el nombre del archivo CHIRPS.", call. = FALSE)
      }
      if (!is.na(producto) && producto != producto_nombre) {
        stop("`preliminar` no coincide con el nombre del archivo CHIRPS.", call. = FALSE)
      }
      fecha <- fecha_nombre
      producto <- producto_nombre
    }
  }
  x <- terra::rast(archivo)
  if (terra::nlyr(x) != 1L) {
    stop("El GeoTIFF de CHIRPS debe contener un d\u00eda de precipitaci\u00f3n.",
         call. = FALSE)
  }
  tiempo <- terra::time(x)
  if (inherits(tiempo, c("Date", "POSIXt")) && !is.na(tiempo)) {
    fecha_tif <- .fecha_chirps(as.Date(tiempo))
    if (!is.null(fecha) && fecha != fecha_tif) {
      stop("La fecha de CHIRPS no coincide con la del GeoTIFF.", call. = FALSE)
    }
    fecha <- fecha_tif
  }
  x <- .recortar_raster(x, territorio, crs, metodo = "bilinear")
  names(x) <- "precipitacion_mm"
  if (!is.null(fecha)) terra::time(x) <- fecha
  attr(x, "producto_chirps") <- producto
  x
}

.power_parametro <- function(capa) {
  switch(capa, clima_power = "T2M", humedad_aire_power = "RH2M")
}

.power_archivo <- function(capa, region, bbox, actualizar = FALSE) {
  fuente <- .fuentes_clima()
  fuente <- fuente[fuente$capa == capa, ]
  parametro <- .power_parametro(capa)
  fuente$carpeta <- "nasa-power-climatologia"
  fuente$archivo <- paste0(parametro, "-", region, ".csv")
  fuente$descarga <- paste0(
    "https://power.larc.nasa.gov/api/temporal/climatology/regional?",
    "parameters=", parametro, "&community=AG&format=CSV",
    "&latitude-min=", bbox[["ymin"]], "&latitude-max=", bbox[["ymax"]],
    "&longitude-min=", bbox[["xmin"]], "&longitude-max=", bbox[["xmax"]]
  )
  .fuente_local(fuente, NULL, actualizar)
}

.power_csv <- function(archivo, parametro) {
  lineas <- readLines(archivo, warn = FALSE)
  fin <- match("-END HEADER-", trimws(lineas))
  if (is.na(fin) || fin >= length(lineas)) {
    stop("El archivo de NASA POWER debe ser un CSV regional de climatolog\u00eda.",
         call. = FALSE)
  }
  cabecera <- grep("^[0-9]+-year.*Climatolog", lineas, value = TRUE)
  datos <- utils::read.csv(archivo, skip = fin, na.strings = "-999", fill = FALSE)
  coordenadas <- c("LON", "LAT")
  meses <- toupper(month.abb)
  if (!all(c("PARAMETER", coordenadas, meses) %in% names(datos)) ||
      !nrow(datos) || anyNA(datos$PARAMETER) || any(datos$PARAMETER != parametro)) {
    stop("El CSV de NASA POWER debe incluir ", parametro,
         " y los doce meses de climatolog\u00eda regional.", call. = FALSE)
  }
  valores_validos <- function(x) {
    (is.numeric(x) || all(is.na(x))) && all(is.na(x) | is.finite(x))
  }
  if (!all(vapply(datos[coordenadas], function(x) is.numeric(x) && all(is.finite(x)),
                  logical(1))) ||
      !all(vapply(datos[meses], valores_validos, logical(1)))) {
    stop("El CSV de NASA POWER contiene coordenadas o valores mensuales inv\u00e1lidos.",
         call. = FALSE)
  }
  list(datos = datos,
       periodo = if (length(cabecera)) trimws(cabecera[[1L]]) else NA_character_)
}

.power_raster <- function(datos) {
  campos <- c("LON", "LAT", toupper(month.abb))
  terra::rast(datos[campos], type = "xyz", crs = "EPSG:4326")
}

.leer_power <- function(capa, archivo, territorio, crs, actualizar = FALSE) {
  if (is.null(archivo)) {
    continente <- c(xmin = -82, ymin = -6, xmax = -74, ymax = 3)
    galapagos <- c(xmin = -93, ymin = -3, xmax = -88, ymax = 2)
    archivo <- character()
    if (any(territorio$dpa_provin != "20")) {
      archivo <- c(archivo, .power_archivo(capa, "continente", continente, actualizar))
    }
    if (any(territorio$dpa_provin == "20")) {
      archivo <- c(archivo, .power_archivo(capa, "galapagos", galapagos, actualizar))
    }
  }

  resultados <- lapply(archivo, .power_csv, parametro = .power_parametro(capa))
  datos <- do.call(rbind, lapply(resultados, "[[", "datos"))
  periodos <- unique(vapply(resultados, "[[", character(1), "periodo"))
  if (length(periodos) != 1L) {
    stop("Los CSV de NASA POWER deben corresponder al mismo per\u00edodo.", call. = FALSE)
  }
  x <- .power_raster(datos)
  x <- .recortar_raster(x, territorio, crs, metodo = "bilinear")
  names(x) <- c("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic")
  attr(x, "periodo_climatologico") <- periodos[[1L]]
  x
}

.recortar_raster <- function(x, territorio, crs, metodo = "near") {
  if (!is.null(territorio)) {
    region <- terra::project(terra::vect(territorio), terra::crs(x))
    x <- terra::crop(x, region, mask = TRUE, snap = "out")
  }
  if (!is.null(crs) && !isTRUE(sf::st_crs(terra::crs(x)) == sf::st_crs(crs))) {
    x <- terra::project(x, sf::st_crs(crs)$wkt, method = metodo)
  }
  x
}
