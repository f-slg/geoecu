# Extrae la superficie Copernicus GLO-30 para la cuenca preliminar H0371.
# Ejecutar desde la raíz del repositorio después de 08_piloto_h0371.R.
# Rscript data-raw/13_superficie_h0371.R

preparar_superficie <- function() {
  carpeta <- "data-raw/build/piloto-h0371"
  cuenca <- sf::st_read(file.path(carpeta, "h0371_cuenca_preliminar.gpkg"),
                        layer = "cuenca", quiet = TRUE)
  stopifnot(sf::st_crs(cuenca) == sf::st_crs(4326))

  opciones <- Sys.getenv("GDAL_DISABLE_READDIR_ON_OPEN", unset = NA_character_)
  Sys.setenv(GDAL_DISABLE_READDIR_ON_OPEN = "EMPTY_DIR")
  on.exit({
    if (is.na(opciones)) Sys.unsetenv("GDAL_DISABLE_READDIR_ON_OPEN")
    else Sys.setenv(GDAL_DISABLE_READDIR_ON_OPEN = opciones)
  }, add = TRUE)

  region <- terra::vect(cuenca)
  extension <- terra::ext(region)
  ids <- paste0("Copernicus_DSM_COG_10_", c("S02", "S03"), "_00_W080_00_DEM")
  mosaicos <- lapply(ids, function(id) {
    url <- paste0("/vsicurl/https://copernicus-dem-30m.s3.amazonaws.com/", id, "/", id, ".tif")
    terra::crop(terra::rast(url), extension, snap = "out")
  })
  x <- do.call(terra::merge, mosaicos)
  # El producto usa WGS84 horizontal y alturas referidas a EGM2008.
  terra::crs(region) <- terra::crs(x)
  objetivo <- terra::rasterize(region, x, field = 1, background = NA_real_)
  superficie <- terra::mask(x, objetivo)
  celdas <- terra::global(objetivo, "notNA")[1, 1]
  validas <- terra::global(superficie, "notNA")[1, 1]
  if (celdas == 0L || validas != celdas) {
    stop("Celdas Copernicus válidas dentro de H0371: ", validas, " de ", celdas, ".")
  }

  names(superficie) <- "superficie_m_egm2008"
  archivo <- file.path(carpeta, "h0371_superficie_copernicus_glo30.tif")
  temporal <- tempfile(tmpdir = carpeta, fileext = ".tif")
  on.exit(unlink(temporal), add = TRUE)
  terra::writeRaster(superficie, temporal, datatype = "FLT4S",
                     gdal = c("COMPRESS=DEFLATE", "TILED=YES"))
  stopifnot(file.rename(temporal, archivo))
  print(terra::global(superficie, c("min", "max"), na.rm = TRUE))
  message(validas, " celdas con altura dentro de la cuenca.")
}

preparar_superficie()
