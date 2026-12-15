.lluvia_ejemplo <- function() {
  x <- terra::rast(nrows = 2, ncols = 2, xmin = -79.4, xmax = -79.3,
                   ymin = -0.05, ymax = 0.05, crs = "EPSG:4326")
  terra::values(x) <- c(0, 10, 20, 30)
  x
}

.cuenca_ejemplo <- function(xmin = -79.4, xmax = -79.3) {
  limites <- sf::st_bbox(c(xmin = xmin, xmax = xmax, ymin = -0.05, ymax = 0.05),
                         crs = 4326)
  sf::st_sf(geometry = sf::st_as_sfc(limites))
}

test_that("CHIRPS reconoce el nombre original y comprueba los argumentos", {
  skip_if_not_installed("terra")
  carpeta <- tempfile()
  dir.create(carpeta)
  on.exit(unlink(carpeta, recursive = TRUE), add = TRUE)
  archivo <- file.path(carpeta, "chirps-v3.0.prelim.2020.12.05.tif")
  terra::writeRaster(.lluvia_ejemplo(), archivo)
  x <- geoecu_leer("precipitacion_chirps", archivo = archivo)
  expect_identical(attr(x, "producto_chirps"), "prelim")
  expect_equal(terra::time(x), as.Date("2020-12-05"))
  expect_error(geoecu_leer("precipitacion_chirps", archivo = archivo,
                           fecha = "2020-12-04"), "fecha")
  expect_error(geoecu_leer("precipitacion_chirps", archivo = archivo,
                           preliminar = FALSE), "preliminar")

  final <- file.path(carpeta, "chirps-v3.0.sat.2020.12.05.tif")
  file.copy(archivo, final)
  y <- geoecu_leer("precipitacion_chirps", archivo = final, fecha = "2020-12-05")
  expect_identical(attr(y, "producto_chirps"), "final")
  expect_error(geoecu_leer("precipitacion_chirps", archivo = final,
                           preliminar = TRUE), "preliminar")

  otro <- file.path(carpeta, "lluvia.tif")
  file.copy(archivo, otro)
  z <- geoecu_leer("precipitacion_chirps", archivo = otro)
  expect_identical(attr(z, "producto_chirps"), NA_character_)
  expect_true(is.na(terra::time(z)))
  z <- geoecu_leer("precipitacion_chirps", archivo = otro, preliminar = FALSE)
  expect_identical(attr(z, "producto_chirps"), "final")
})

test_that("CHIRPS respeta la fecha del propio GeoTIFF", {
  skip_if_not_installed("terra")
  archivo <- tempfile(fileext = ".tif")
  on.exit(unlink(archivo), add = TRUE)
  x <- .lluvia_ejemplo()
  terra::time(x) <- as.Date("2020-12-05")
  terra::writeRaster(x, archivo)
  skip_if(is.na(terra::time(terra::rast(archivo))), "GDAL no conserva la fecha")
  z <- geoecu_leer("precipitacion_chirps", archivo = archivo)
  expect_equal(terra::time(z), as.Date("2020-12-05"))
  expect_error(geoecu_leer("precipitacion_chirps", archivo = archivo,
                           fecha = "2020-12-04"), "GeoTIFF")
})

test_that("la media pondera fracciones de celda y conserva los ceros", {
  skip_if_not_installed("terra")
  lluvia <- .lluvia_ejemplo()
  cuenca <- .cuenca_ejemplo()
  x <- geoecu_resumir_precipitacion(lluvia, cuenca)
  expect_equal(x$lluvia_media_mm, 15)
  expect_identical(x$fraccion_con_datos, 1)
  expect_equal(x$superficie_con_datos_km2, x$superficie_cuenca_km2)
  # La cuenca incluye la primera columna y media columna de la segunda.
  porcion <- .cuenca_ejemplo(xmax = -79.325)
  z <- geoecu_resumir_precipitacion(lluvia, sf::st_transform(porcion, 32717))
  expect_equal(z$lluvia_media_mm, (0 + 20 + 0.5 * (10 + 30)) / 3, tolerance = 1e-6)
  expect_identical(z$fraccion_con_datos, 1)
})

test_that("la cobertura usa el área completa, incluso con un archivo recortado", {
  skip_if_not_installed("terra")
  lluvia <- .lluvia_ejemplo()
  cuenca <- .cuenca_ejemplo()
  izquierda <- lluvia[, 1, drop = FALSE]
  expect_warning(x <- geoecu_resumir_precipitacion(izquierda, cuenca), "parcial")
  expect_equal(x$fraccion_con_datos, 0.5, tolerance = 1e-6)
  expect_equal(x$lluvia_media_mm, 10)

  terra::values(izquierda) <- c(NA, 20)
  expect_warning(y <- geoecu_resumir_precipitacion(izquierda, cuenca), "parcial")
  expect_equal(y$fraccion_con_datos, 0.25, tolerance = 1e-6)
  expect_equal(y$lluvia_media_mm, 20)
  expect_equal(y$superficie_con_datos_km2, x$superficie_con_datos_km2 / 2)

  fuera <- .cuenca_ejemplo(xmin = -78, xmax = -77.9)
  expect_warning(z <- geoecu_resumir_precipitacion(lluvia, fuera), "no tiene datos")
  expect_identical(z$fraccion_con_datos, 0)
  expect_identical(z$lluvia_media_mm, NA_real_)

  terra::values(lluvia) <- c(NA, -9999, Inf, NaN)
  expect_warning(u <- geoecu_resumir_precipitacion(lluvia, cuenca), "no tiene datos")
  expect_identical(u$superficie_con_datos_km2, 0)
  expect_identical(u$lluvia_media_mm, NA_real_)
})

test_that("se comprueban la cuadrícula y el polígono antes de calcular", {
  skip_if_not_installed("terra")
  lluvia <- .lluvia_ejemplo()
  cuenca <- .cuenca_ejemplo()
  expect_error(geoecu_resumir_precipitacion(c(lluvia, lluvia), cuenca), "una capa")
  expect_error(geoecu_resumir_precipitacion(lluvia, rbind(cuenca, cuenca)), "una sola")
  expect_error(geoecu_resumir_precipitacion(lluvia, sf::st_set_crs(cuenca, NA)), "CRS")
  terra::crs(lluvia) <- ""
  expect_error(geoecu_resumir_precipitacion(lluvia, cuenca), "CRS")
})
