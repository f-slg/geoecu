# Prepara el piloto histórico de San Pablo en Palmar. Ejecutar desde geoecu.
# Requiere Poppler (pdftotext), sf y terra.
# Rscript data-raw/08_piloto_h0371.R

anuario_url <- paste0("https://servicios.inamhi.gob.ec/wp-content/uploads/",
                      "2023/07/Ah2014-2016-EHA.pdf")
drenaje_url <- "https://data.hydrosheds.org/file/hydrosheds-v1-dir/hyd_sa_dir_15s.zip"
carpeta_insumos <- "data-raw/insumos/piloto-h0371"
carpeta_salidas <- "data-raw/build/piloto-h0371"
dir.create(carpeta_insumos, showWarnings = FALSE, recursive = TRUE)
dir.create(carpeta_salidas, showWarnings = FALSE, recursive = TRUE)

insumo <- function(url, nombre, md5 = NULL) {
  destino <- file.path(carpeta_insumos, nombre)
  valido <- function(archivo) {
    if (!file.exists(archivo) || !isTRUE(file.size(archivo) > 0)) return(FALSE)
    is.null(md5) || identical(unname(tools::md5sum(archivo)), md5)
  }
  if (valido(destino)) return(destino)
  parcial <- tempfile(tmpdir = carpeta_insumos)
  on.exit(unlink(parcial), add = TRUE)
  estado <- utils::download.file(url, parcial, mode = "wb", quiet = TRUE)
  stopifnot(estado == 0L, valido(parcial), file.rename(parcial, destino))
  destino
}

valores_tabla <- function(linea, centros, inicio) {
  linea <- substring(linea, inicio)
  m <- gregexpr("[-+]?[0-9]+(?:[.,][0-9]+)?", linea, perl = TRUE)
  tokens <- regmatches(linea, m)[[1L]]
  salida <- rep(NA_real_, 12L)
  if (!length(tokens)) return(salida)
  finales <- inicio - 2L + m[[1L]] + attr(m[[1L]], "match.length")
  meses <- findInterval(finales, (centros[-1L] + centros[-12L]) / 2) + 1L
  if (anyDuplicated(meses)) stop("Dos valores asignados al mismo mes: ", linea)
  salida[meses] <- as.numeric(sub(",", ".", tokens, fixed = TRUE))
  salida
}

leer_tabla <- function(archivo, pagina, anio, variable) {
  lineas <- system2("pdftotext", c("-layout", "-f", pagina, "-l", pagina,
                                  shQuote(archivo), "-"), stdout = TRUE)
  if (!any(grepl("H0371", lineas, fixed = TRUE)) ||
      !any(grepl(paste0("Año:\\s*", anio), lineas)) ||
      !any(grepl(variable, lineas, fixed = TRUE))) {
    stop("Encabezado inesperado en la página ", pagina, ".")
  }
  cabecera <- grep("^\\s*Día\\s+ene\\s+feb", lineas)
  stopifnot(length(cabecera) == 1L)
  etiquetas <- c("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic")
  centros <- vapply(etiquetas, function(x) as.integer(regexpr(
    x, lineas[[cabecera]], fixed = TRUE)), integer(1)) + 1L
  stopifnot(all(diff(centros) > 0L))
  tabla <- lineas[seq.int(cabecera + 1L, length(lineas))]
  # Las 31 filas están numeradas incluso si un día está en blanco.
  filas <- grep("^\\s*(?:[1-9]|[12][0-9]|3[01])(?:\\s|$)", tabla,
                perl = TRUE, value = TRUE)
  filas <- head(filas, 31L)
  dias <- as.integer(sub("^\\s*([0-9]+).*", "\\1", filas))
  stopifnot(identical(dias, seq_len(31L)))
  campos <- vapply(filas, function(linea) {
    primero <- regexpr("^\\s*[0-9]+", linea)
    valores_tabla(linea, centros, attr(primero, "match.length") + 1L)
  }, numeric(12L))
  for (serie in c("Mini", "Max")) {
    resumen <- grep(paste0("^\\s*", serie, "\\s"), tabla, value = TRUE)
    resumen <- resumen[!grepl("Instant", resumen, fixed = TRUE)]
    stopifnot(length(resumen) == 1L)
    inicio <- regexpr(serie, resumen, fixed = TRUE) + nchar(serie)
    publicado <- valores_tabla(resumen, centros, inicio)
    extremo <- if (serie == "Mini") min else max
    calculado <- apply(campos, 1L, function(x) {
      if (all(is.na(x))) NA_real_ else extremo(x, na.rm = TRUE)
    })
    if (!isTRUE(all.equal(calculado, publicado, check.attributes = FALSE))) {
      stop("El ", serie, " mensual no coincide con el PDF en la página ", pagina, ".")
    }
  }

  fechas <- as.Date(as.vector(outer(seq_len(12L), dias, function(m, d) {
    sprintf("%04d-%02d-%02d", anio, m, d)
  })), format = "%Y-%m-%d")
  x <- data.frame(fecha = fechas, valor = as.vector(campos))
  stopifnot(all(is.na(x$valor[is.na(x$fecha)])))
  x[!is.na(x$fecha), ]
}

leer_serie <- function(archivo) {
  partes <- lapply(2014:2016, function(anio) {
    nivel <- leer_tabla(archivo, 195L + anio - 2014L, anio, "Cotas Medias Diarias")
    caudal <- leer_tabla(archivo, 201L + anio - 2014L, anio, "Caudales Medios Diarios")
    stopifnot(identical(nivel$fecha, caudal$fecha), all(caudal$valor >= 0, na.rm = TRUE))
    data.frame(estacion = "H0371", fecha = nivel$fecha, nivel_m = nivel$valor / 100,
               caudal_m3_s = caudal$valor, pagina_nivel = 195L + anio - 2014L,
               pagina_caudal = 201L + anio - 2014L)
  })
  x <- do.call(rbind, partes)
  x <- x[order(x$fecha), ]
  calendario <- seq(as.Date("2014-01-01"), as.Date("2016-12-31"), by = "day")
  stopifnot(length(x$fecha) == length(calendario), all(x$fecha == calendario))
  x
}

delimitar_cuenca <- function(archivo, estacion, area_inamhi) {
  ruta <- paste0("/vsizip/", normalizePath(archivo, winslash = "/"), "/hyd_sa_dir_15s.tif")
  dir <- terra::crop(terra::rast(ruta), terra::ext(-80, -78.5, -2.5, -1.2))
  rumbo <- match(terra::values(dir, mat = FALSE), c(1L, 2L, 4L, 8L, 16L, 32L, 64L, 128L))
  celdas <- seq_len(terra::ncell(dir))
  pos <- terra::rowColFromCell(dir, celdas)
  fila <- pos[, 1L] + c(0L, 1L, 1L, 1L, 0L, -1L, -1L, -1L)[rumbo]
  columna <- pos[, 2L] + c(1L, 1L, 0L, -1L, -1L, -1L, 0L, 1L)[rumbo]
  destino <- terra::cellFromRowCol(dir, fila, columna)
  afluentes <- split(celdas, destino)

  aguas_arriba <- function(salida) {
    actuales <- cuenca <- salida
    while (length(actuales)) {
      actuales <- unlist(afluentes[as.character(actuales)], use.names = FALSE)
      if (any(actuales %in% cuenca)) stop("Se detectó un ciclo en la dirección de drenaje.")
      cuenca <- c(cuenca, actuales)
    }
    cuenca
  }

  # Se exploran las celdas a 2 km de la estación y se compara el área
  # resultante con la ficha del INAMHI. El área se usa para elegir la salida.
  xy <- terra::xyFromCell(dir, celdas)
  candidatos <- abs(xy[, 1L] - estacion[1L]) < 0.02 &
    abs(xy[, 2L] - estacion[2L]) < 0.02 & !is.na(rumbo)
  cerca <- celdas[candidatos]
  puntos <- sf::st_as_sf(data.frame(xy[cerca, ]), coords = 1:2, crs = 4326)
  control <- sf::st_sfc(sf::st_point(estacion), crs = 4326)
  dist_m <- as.numeric(sf::st_distance(puntos, control))
  cerca <- cerca[dist_m <= 2000]
  dist_m <- dist_m[dist_m <= 2000]
  stopifnot(length(cerca) > 0L)
  areas <- terra::values(terra::cellSize(dir, unit = "km"), mat = FALSE)
  cuencas <- lapply(cerca, aguas_arriba)
  area_km2 <- vapply(cuencas, function(i) sum(areas[i]), numeric(1))
  i <- order(abs(area_km2 - area_inamhi), dist_m)[1L]
  seleccion <- cuencas[[i]]
  toca_borde <- pos[seleccion, 1L] %in% c(1L, terra::nrow(dir)) |
    pos[seleccion, 2L] %in% c(1L, terra::ncol(dir))
  if (any(toca_borde)) stop("La cuenca alcanza el borde del recorte de trabajo.")

  mascara <- rep(NA_real_, length(celdas))
  mascara[seleccion] <- 1
  terra::values(dir) <- mascara
  poligono <- sf::st_make_valid(sf::st_as_sf(terra::as.polygons(dir)))
  cuenca <- sf::st_sf(
    estacion = "H0371", area_hydrosheds_km2 = area_km2[[i]],
    area_inamhi_km2 = area_inamhi, diferencia_pct = 100 * (area_km2[[i]] / area_inamhi - 1),
    ajuste_salida_m = dist_m[[i]], geometry = sf::st_geometry(poligono)
  )
  puntos <- sf::st_as_sf(data.frame(punto = c("INAMHI", "Salida de HydroSHEDS"),
                                    rbind(estacion, xy[cerca[[i]], ])),
                        coords = 2:3, crs = 4326)
  list(cuenca = cuenca, puntos = puntos)
}

if (!nzchar(Sys.which("pdftotext"))) stop("Instala pdftotext (Poppler).")
pdf <- insumo(anuario_url, "anuario-inamhi-2014-2016.pdf", "07ff8c9ce13be0330fe3c5fa9e5dc961")
serie <- leer_serie(pdf)
utils::write.csv(serie, file.path(carpeta_salidas, "h0371_nivel_caudal_2014_2016.csv"),
                 row.names = FALSE, na = "")
print(aggregate(cbind(nivel_m, caudal_m3_s) ~ anio,
                data = transform(serie, anio = format(fecha, "%Y")),
                FUN = function(x) sum(!is.na(x)), na.action = stats::na.pass))

drenaje <- insumo(drenaje_url, "hidrosheds-direccion-15s.zip")
recorte <- delimitar_cuenca(drenaje, c(-79.44170, -1.83547), 1185.5)
destino <- file.path(carpeta_salidas, "h0371_cuenca_preliminar.gpkg")
sf::st_write(recorte$cuenca, destino, layer = "cuenca", delete_layer = TRUE, quiet = TRUE)
sf::st_write(recorte$puntos, destino, layer = "puntos", delete_layer = TRUE, quiet = TRUE)
print(sf::st_drop_geometry(recorte$cuenca))
