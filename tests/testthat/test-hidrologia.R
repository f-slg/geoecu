# Cuadrícula sintética de celdas de 1 km² en una proyección equivalente.
.lluvia_km <- function(valores) {
  x <- terra::rast(ncols = 3, nrows = 3, xmin = 0, xmax = 3000,
                   ymin = 0, ymax = 3000, crs = "EPSG:6933")
  terra::values(x) <- valores
  x
}

.zona_km <- function(wkt) {
  sf::st_sf(geometry = sf::st_as_sfc(wkt, crs = 6933))
}

test_that("una exclusión interior no aporta lluvia ni reduce la cobertura", {
  skip_if_not_installed("terra")
  anillo <- .zona_km(paste0(
    "POLYGON ((0 0,3000 0,3000 3000,0 3000,0 0),",
    "(1000 1000,1000 2000,2000 2000,2000 1000,1000 1000))"))
  # El centro queda fuera de la cuenca, aunque el píxel tenga un valor extremo.
  x <- .lluvia_km(c(0, 2, 4, 6, 999, 8, 10, 12, 14))
  a <- geoecu_resumir_precipitacion(x, anillo)
  expect_equal(a$superficie_cuenca_km2, 8, tolerance = 1e-5)
  expect_equal(a$fraccion_con_datos, 1)
  expect_equal(a$lluvia_media_mm, 7, tolerance = 1e-5)
  terra::values(x) <- c(0, 2, 4, 6, NA, 8, 10, 12, 14)
  expect_equal(geoecu_resumir_precipitacion(x, anillo), a, tolerance = 1e-5)
})

test_that("se ponderan las partes por área y se detectan faltantes en una de ellas", {
  skip_if_not_installed("terra")
  partes <- .zona_km(paste0("MULTIPOLYGON (",
    "((0 0,1000 0,1000 2000,0 2000,0 0)),",
    "((2000 2000,3000 2000,3000 3000,2000 3000,2000 2000)))"))
  x <- .lluvia_km(c(NA, NA, 30, 3, NA, NA, 0, NA, NA))
  a <- geoecu_resumir_precipitacion(x, partes)
  expect_equal(a$superficie_con_datos_km2, 3, tolerance = 1e-5)
  expect_equal(a$fraccion_con_datos, 1)
  expect_equal(a$lluvia_media_mm, 11, tolerance = 1e-5)
  terra::values(x) <- c(NA, NA, -9999, 3, NA, NA, 0, NA, NA)
  expect_warning(b <- geoecu_resumir_precipitacion(x, partes), "Cobertura parcial")
  expect_equal(b$fraccion_con_datos, 2 / 3, tolerance = 1e-5)
  expect_equal(b$superficie_con_datos_km2, 2, tolerance = 1e-5)
  expect_equal(b$lluvia_media_mm, 1.5, tolerance = 1e-5)
})

test_that("la media en una ladera triangular se conserva al refinar la malla", {
  skip_if_not_installed("terra")
  triangulo <- .zona_km("POLYGON ((0 0,3000 0,0 3000,0 0))")
  x <- .lluvia_km(c(12, NA, NA, 6, 6, NA, 0, 0, 0))
  # De norte a sur se incluyen 0.5, 1.5 y 2.5 km².
  a <- geoecu_resumir_precipitacion(x, triangulo)
  expect_equal(a$lluvia_media_mm, (12 * 0.5 + 6 * 1.5) / 4.5, tolerance = 1e-5)
  expect_equal(a$superficie_cuenca_km2, 4.5, tolerance = 1e-5)
  expect_equal(a$fraccion_con_datos, 1)
  fina <- terra::disagg(x, fact = 2, method = "near")
  expect_equal(geoecu_resumir_precipitacion(fina, triangulo), a, tolerance = 1e-5)
})
