# Cruza lluvia CHIRPS y caudales publicados en pentadas completas de H0371.
# Ejecutar después de data-raw/08_piloto_h0371.R, desde la raíz de geoecu.
# Rscript data-raw/09_lluvia_h0371.R

salidas <- "data-raw/build/piloto-h0371"
recortes <- "data-raw/insumos/piloto-h0371/chirps-pentadas"
dir.create(recortes, recursive = TRUE, showWarnings = FALSE)
serie <- utils::read.csv(file.path(salidas, "h0371_nivel_caudal_2014_2016.csv"),
                        colClasses = c(fecha = "Date"))
caudal <- serie[serie$fecha >= as.Date("2015-01-01") &
                   serie$fecha <= max(serie$fecha[is.finite(serie$caudal_m3_s)]), ]
caudal$periodo <- paste(format(caudal$fecha, "%Y.%m"),
                       pmin((as.integer(format(caudal$fecha, "%d")) - 1L) %/% 5L + 1L, 6L),
                       sep = ".")
cuenca_sf <- sf::st_read(file.path(salidas, "h0371_cuenca_preliminar.gpkg"),
                        layer = "cuenca", quiet = TRUE)
cuenca <- terra::vect(cuenca_sf)
bb <- sf::st_bbox(cuenca_sf)
ventana <- format(c(bb[["xmin"]] - .05, bb[["ymax"]] + .05,
                    bb[["xmax"]] + .05, bb[["ymin"]] - .05),
                  scientific = FALSE, trim = TRUE, decimal.mark = ".")

lluvia_pentada <- function(periodo, limites, carpeta, area) {
  nombre <- paste0("chirps-v3.0.", periodo)
  ruta <- file.path(carpeta, paste0(nombre, ".tif"))
  if (!file.exists(ruta)) {
    geo <- paste0("/vsicurl/https://data.chc.ucsb.edu/products/CHIRPS/",
                  "v3.0/pentads/global/cogs/", nombre, ".cog")
    tmp <- tempfile(tmpdir = carpeta, fileext = ".tif")
    on.exit(unlink(tmp), add = TRUE)
    sf::gdal_utils("translate", geo, tmp, options = c("-projwin", limites),
                   config_options = c(GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR",
                                      GDAL_HTTP_MAX_RETRY = "2", GDAL_HTTP_TIMEOUT = "20"))
    stopifnot(file.rename(tmp, ruta))
  }
  x <- terra::rast(ruta)
  names(x) <- "mm"
  a <- terra::cellSize(x, unit = "km")
  names(a) <- "km2"
  celdas <- terra::extract(c(x, a), area, exact = TRUE)
  pesos <- celdas$km2 * celdas$fraction
  if (!length(pesos) || any(!is.finite(celdas$mm) | celdas$mm < 0)) {
    stop("CHIRPS no cubre toda la cuenca en ", periodo)
  }
  stats::weighted.mean(celdas$mm, pesos)
}

periodos <- unique(caudal$periodo)
consulta <- function(periodo) {
  tryCatch(lluvia_pentada(periodo, ventana, recortes, cuenca), error = function(e) {
    message(periodo, " ", conditionMessage(e))
    NA_real_
  })
}
if (.Platform$OS.type == "windows") {
  lluvia <- lapply(periodos, consulta)
} else {
  lluvia <- parallel::mclapply(periodos, consulta, mc.cores = 6L)
}
lluvia <- unlist(lluvia, use.names = FALSE)
stopifnot(length(lluvia) == length(periodos), all(is.finite(lluvia)))

partes <- split(caudal, caudal$periodo)
x <- do.call(rbind, lapply(partes, function(z) {
  mes <- as.Date(format(z$fecha[[1L]], "%Y-%m-01"))
  inicio <- min(z$fecha)
  fin <- min(inicio + 4L, seq(mes, by = "month", length.out = 2L)[[2L]] - 1L)
  if (as.integer(format(inicio, "%d")) == 26L) {
    fin <- seq(mes, by = "month", length.out = 2L)[[2L]] - 1L
  }
  n <- as.integer(fin - inicio) + 1L
  n_obs <- sum(is.finite(z$caudal_m3_s))
  data.frame(periodo = z$periodo[[1L]], inicio = inicio, fin = fin, dias = n,
             dias_caudal = n_obs,
             caudal_medio_m3_s = if (n_obs == n) mean(z$caudal_m3_s) else NA_real_)
}))
x$precipitacion_chirps_mm <- lluvia[match(x$periodo, periodos)]
x$escorrentia_equivalente_mm <- x$caudal_medio_m3_s * x$dias * 86.4 /
  cuenca_sf$area_hydrosheds_km2
utils::write.csv(x, file.path(salidas, "h0371_lluvia_caudal_pentadas.csv"),
                 row.names = FALSE, na = "")
message(nrow(x), " pentadas, ", sum(!is.na(x$caudal_medio_m3_s)), " con caudal completo.")
