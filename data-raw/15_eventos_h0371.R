# Contrasta dos fechas con caudal medio publicado para H0371.
# Ejecutar desde la raíz de geoecu después de 08 y 14 (sin opciones y con --lluvia).
# Rscript data-raw/15_eventos_h0371.R

salidas <- "data-raw/build/piloto-h0371"
insumos <- "data-raw/insumos/piloto-h0371/chirps-diario-prelim"
dir.create(insumos, recursive = TRUE, showWarnings = FALSE)
zona <- "America/Guayaquil"
cuenca <- sf::st_read(file.path(salidas, "h0371_cuenca_preliminar.gpkg"),
                      layer = "cuenca", quiet = TRUE)
mascara <- terra::vect(cuenca)
b <- sf::st_bbox(cuenca)
limites <- format(c(b[["xmin"]] - .05, b[["ymax"]] + .05,
                    b[["xmax"]] + .05, b[["ymin"]] - .05),
                  scientific = FALSE, trim = TRUE, decimal.mark = ".")

dias_ref <- as.Date(c("2026-11-17", "2026-12-06"))
referencias <- data.frame(
  fecha = dias_ref,
  caudal_medio_publicado_m3_s = c(248.9, 233.6),
  boletin = paste0("https://www.inocar.mil.ec/boletin/ERFEN/erfen_",
                   c("20261119", "20261208"), ".pdf#page=4")
)
ventanas <- lapply(dias_ref, function(dia) seq(dia - 3L, dia + 3L, by = "day"))
dias <- do.call(c, ventanas)

leer_horario <- function(nombre, columna) {
  ruta <- file.path(salidas, paste0(nombre, ".csv"))
  if (!file.exists(ruta)) stop("Falta la captura del visor para estos eventos: ", ruta, ".")
  x <- utils::read.csv(ruta)
  x$utc <- as.POSIXct(x$fecha_utc, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  stopifnot(!anyNA(x$utc), !anyDuplicated(x$utc), columna %in% names(x))
  message(basename(ruta))
  stats::setNames(x[[columna]], as.character(as.numeric(x$utc)))
}

inicio_local <- function(fecha) as.POSIXct(paste(fecha, "00:00:00"), tz = zona)
horas <- do.call(c, lapply(dias, function(dia) inicio_local(dia) + (0:23) * 3600))
llaves <- as.character(as.numeric(horas))
x <- data.frame(
  hora_utc = format(horas, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
  hora_ecuador = format(horas, "%Y-%m-%dT%H:%M:%S%z", tz = zona),
  nivel_h0371_m = unname(leer_horario("h0371_nivel_horario_20261211T2300Z", "nivel_m")[llaves]),
  lluvia_m0391_mm = unname(leer_horario("m0391_lluvia_horaria_20261211T1900Z", "precipitacion_mm")[llaves]),
  lluvia_m1107_mm = unname(leer_horario("m1107_lluvia_horaria_20261210T1900Z", "precipitacion_mm")[llaves])
)

lluvia_chirps <- function(dia) {
  nombre <- paste0("chirps-v3.0.prelim.", format(dia, "%Y.%m.%d"), ".tif")
  ruta <- file.path(insumos, nombre)
  if (!file.exists(ruta)) {
    url <- paste0("https://data.chc.ucsb.edu/products/CHIRPS/v3.0/daily/prelim/sat/",
                  format(dia, "%Y"), "/", nombre)
    h <- curl::new_handle(nobody = TRUE, http_version = 2L, timeout = 20L)
    estado <- curl::curl_fetch_memory(url, handle = h)$status_code
    if (estado == 404L) {
      message("CHIRPS preliminar sin archivo el ", dia, ".")
      return(NA_real_)
    }
    if (estado != 200L) stop("CHIRPS devolvió HTTP ", estado, " el ", dia, ".")
    temporal <- tempfile(tmpdir = insumos, fileext = ".tif")
    on.exit(unlink(temporal), add = TRUE)
    sf::gdal_utils("translate", paste0("/vsicurl/", url), temporal,
                   options = c("-projwin", limites),
                   config_options = c(GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR",
                                      GDAL_HTTP_MAX_RETRY = "2", GDAL_HTTP_TIMEOUT = "20"))
    stopifnot(file.rename(temporal, ruta))
  }
  r <- terra::rast(ruta)
  names(r) <- "mm"
  area <- terra::cellSize(r, unit = "km")
  names(area) <- "km2"
  celdas <- terra::extract(c(r, area), mascara, exact = TRUE)
  if (!nrow(celdas) || any(!is.finite(celdas$mm) | celdas$mm < 0)) {
    stop("Valores CHIRPS inválidos dentro de la cuenca el ", dia, ".")
  }
  stats::weighted.mean(celdas$mm, celdas$km2 * celdas$fraction)
}

n_validos <- function(z) sum(is.finite(z))
lluvia_completa <- function(z) if (n_validos(z) == 24L) sum(z) else NA_real_
fechas_horas <- as.Date(horas, tz = zona)
resumen <- do.call(rbind, lapply(dias, function(dia) {
  h <- x[fechas_horas == dia, ]
  n_nivel <- n_validos(h$nivel_h0371_m)
  n0391 <- n_validos(h$lluvia_m0391_mm)
  n1107 <- n_validos(h$lluvia_m1107_mm)
  data.frame(
    fecha = dia, horas_nivel = n_nivel,
    nivel_max_horario_obs_m = if (n_nivel) max(h$nivel_h0371_m, na.rm = TRUE) else NA_real_,
    horas_lluvia_m0391 = n0391, lluvia_m0391_mm = lluvia_completa(h$lluvia_m0391_mm),
    horas_lluvia_m1107 = n1107, lluvia_m1107_mm = lluvia_completa(h$lluvia_m1107_mm),
    lluvia_chirps_cuenca_mm = lluvia_chirps(dia)
  )
}))
resumen <- merge(resumen, referencias, by = "fecha", all.x = TRUE, sort = TRUE)
utils::write.csv(x, file.path(salidas, "h0371_eventos_2026_horario.csv"), row.names = FALSE, na = "")
utils::write.csv(resumen, file.path(salidas, "h0371_eventos_2026_diario.csv"),
                 row.names = FALSE, na = "")

graficar <- function() {
  grDevices::png(file.path(salidas, "h0371_eventos_2026.png"),
                 width = 1600, height = 950, res = 145)
  on.exit(grDevices::dev.off(), add = TRUE)
  graphics::par(mfcol = c(2, 2), mar = c(3.6, 4.1, 2.8, 0.9), oma = c(2, 0, 2, 0))
  colores <- c("#2278A2", "#D39539")
  niveles <- range(x$nivel_h0371_m, na.rm = TRUE)
  techo_lluvia <- max(resumen$lluvia_chirps_cuenca_mm, resumen$lluvia_m1107_mm, 1, na.rm = TRUE)
  for (i in seq_along(ventanas)) {
    dias_evento <- ventanas[[i]]
    ref <- referencias[i, ]
    ok <- fechas_horas %in% dias_evento
    graphics::plot(horas[ok], x$nivel_h0371_m[ok], type = "n", xaxt = "n",
                   xlab = "", ylab = "Nivel horario medio (m)", ylim = niveles,
                   main = paste(format(ref$fecha, "%d/%m/%Y"), "·", ref$caudal_medio_publicado_m3_s,
                                "m³/s diarios (ERFEN)"))
    graphics::rect(inicio_local(ref$fecha), niveles[1L], inicio_local(ref$fecha + 1L),
                   niveles[2L], col = "#EAEFF2", border = NA)
    graphics::lines(horas[ok], x$nivel_h0371_m[ok], lwd = 2, col = "#173C52")
    graphics::axis(1, at = inicio_local(dias_evento), labels = format(dias_evento, "%d/%m"),
                   cex.axis = .8)

    y <- resumen[resumen$fecha %in% dias_evento, ]
    barras <- rbind(y$lluvia_chirps_cuenca_mm, y$lluvia_m1107_mm)
    pos <- graphics::barplot(barras, beside = TRUE, col = colores, border = NA,
                             names.arg = format(y$fecha, "%d/%m"), cex.names = .8,
                             ylab = "Precipitación diaria (mm)", ylim = c(0, techo_lluvia * 1.36))
    sin_chirps <- is.na(y$lluvia_chirps_cuenca_mm)
    graphics::points(pos[1L, sin_chirps], rep(1, sum(sin_chirps)), pch = 4, col = colores[1L])
    graphics::legend("topright", legend = c("CHIRPS sobre la cuenca", "M1107 fuera de la cuenca"),
                     fill = colores, border = NA, cex = .78, bty = "n")
  }
  graphics::mtext("San Pablo en Palmar (H0371) · noviembre y diciembre de 2026",
                   outer = TRUE, cex = 1.16, font = 2)
  graphics::mtext("Nivel y pluviómetro en hora continental. CHIRPS por fecha del producto. × Día sin archivo CHIRPS.",
                   side = 1, outer = TRUE, line = .35, cex = .8)
}
graficar()
print(resumen, row.names = FALSE)
