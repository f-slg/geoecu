# Caracterización cartográfica de la cuenca con ESA WorldCover 2021.
# Ejecutar después de data-raw/08_piloto_h0371.R, desde la raíz de geoecu.
# Rscript data-raw/11_cobertura_h0371.R

carpeta <- "data-raw/build/piloto-h0371"
cuenca <- sf::st_read(file.path(carpeta, "h0371_cuenca_preliminar.gpkg"),
                      layer = "cuenca", quiet = TRUE)
pkgload::load_all(".", quiet = TRUE)
worldcover <- getFromNamespace(".leer_worldcover", "geoecu")
cobertura <- worldcover(archivo = NULL, territorio = cuenca, resolucion = "baja", crs = 4326)
terra::writeRaster(cobertura, file.path(carpeta, "h0371_cobertura_worldcover_2021.tif"),
                   overwrite = TRUE, wopt = list(datatype = "INT1U"))
areas <- terra::cellSize(cobertura, unit = "km")
names(areas) <- "km2"
pesos <- terra::extract(c(cobertura, areas), terra::vect(cuenca), exact = TRUE, raw = TRUE)
stopifnot(all(!is.na(pesos[, "cobertura_suelo"])))
totales <- aggregate(pesos[, "km2"] * pesos[, "fraction"],
                     list(clase_worldcover = as.integer(pesos[, "cobertura_suelo"])), sum)
names(totales)[2L] <- "superficie_km2"
totales$porcentaje <- 100 * totales$superficie_km2 / sum(totales$superficie_km2)
totales <- totales[order(-totales$superficie_km2), ]
utils::write.csv(totales, file.path(carpeta, "h0371_cobertura_worldcover_2021.csv"),
                 row.names = FALSE)
print(totales, row.names = FALSE)
