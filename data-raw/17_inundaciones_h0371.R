# Recorta el mapa del MAG y resume las clases en la cuenca preliminar H0371.
# Ejecutar desde geoecu con el ZIP o shapefile de 2024 en archivo local.
# Rscript data-raw/17_inundaciones_h0371.R archivo

argumentos <- commandArgs(trailingOnly = TRUE)
if (length(argumentos) != 1L) stop("Indica el ZIP o SHP oficial del MAG.")
pkgload::load_all(".", quiet = TRUE)
carpeta <- "data-raw/build/piloto-h0371"
cuenca <- sf::st_read(file.path(carpeta, "h0371_cuenca_preliminar.gpkg"),
                      layer = "cuenca", quiet = TRUE)
geoecu:::.con_archivo_inundaciones(argumentos[[1L]], function(ruta, capa, crs) {
  mapa <- geoecu:::.leer_inundaciones(ruta, capa, crs, cuenca)
  x <- geoecu:::.filtrar_geometrias(mapa, cuenca, recortar = TRUE)
  temporal <- tempfile(tmpdir = carpeta, fileext = ".gpkg")
  on.exit(unlink(temporal), add = TRUE)
  sf::st_write(x, temporal, "susceptibilidad_inundaciones", quiet = TRUE)
  stopifnot(file.rename(temporal, file.path(carpeta, "h0371_inundaciones_mag_2024.gpkg")))
  y <- geoecu:::.inundaciones_por_parroquia(ruta, capa, crs, cuenca, 1L)
  y$estacion <- cuenca$estacion
  y$porcentaje_cuenca <- 100 * y$superficie_km2 / y$superficie_territorio_km2
  y <- y[c("estacion", "clase", "superficie_km2", "porcentaje_cuenca", "solape_km2")]
  utils::write.csv(y, file.path(carpeta, "h0371_inundaciones_mag_2024.csv"), row.names = FALSE)
  print(y, row.names = FALSE)
})
