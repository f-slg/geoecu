.worldcover_teselas <- function(bbox) {
  teselas <- data.frame(
    lon = c(-81, -78, -84, -81, -78, -81, -78, -93, -90, -93, -90),
    lat = c(  0,   0,  -3,  -3,  -3,  -6,  -6,   0,   0,  -3,  -3)
  )
  solapa <- teselas$lon < bbox[["xmax"]] & teselas$lon + 3 > bbox[["xmin"]] &
    teselas$lat < bbox[["ymax"]] & teselas$lat + 3 > bbox[["ymin"]]
  teselas <- teselas[solapa, ]
  ids <- sprintf("%s%02dW%03d", ifelse(teselas$lat < 0, "S", "N"),
                 abs(teselas$lat), abs(teselas$lon))
  if (!length(ids)) return(character())
  paste0("/vsicurl/https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/",
         "ESA_WorldCover_10m_2021_v200_", ids, "_Map.tif")
}

.leer_worldcover <- function(archivo, territorio, resolucion, crs) {
  if (is.null(archivo)) {
    bb <- sf::st_bbox(territorio)
    fuentes <- .worldcover_teselas(bb)
    if (!length(fuentes)) stop("No hay teselas de WorldCover para esa zona.", call. = FALSE)
    origen <- fuentes[[1L]]
    config <- c(GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR")
    if (length(fuentes) > 1L) {
      origen <- tempfile(fileext = ".vrt")
      on.exit(unlink(origen), add = TRUE)
      sf::gdal_utils("buildvrt", fuentes, origen, config_options = config)
    }

    archivo <- tempfile(fileext = ".tif")
    on.exit(unlink(archivo), add = TRUE)
    ventana <- format(unname(bb[c("xmin", "ymax", "xmax", "ymin")]),
                      scientific = FALSE, trim = TRUE)
    opciones <- c("-projwin", ventana, "-r", "nearest", "-co", "COMPRESS=LZW")
    if (resolucion == "baja") {
      opciones <- c(opciones, "-tr", "0.000833333333333333", "0.000833333333333333")
    }
    sf::gdal_utils("translate", origen, archivo, options = opciones,
                   config_options = config)
  }

  x <- .recortar_raster(terra::rast(archivo), territorio, crs)
  names(x) <- "cobertura_suelo"
  x
}
