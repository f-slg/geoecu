test_that("el catálogo anuncia la fuente continental de inundaciones", {
  fuente <- subset(geoecu_capas(), capa == "susceptibilidad_inundaciones")
  expect_equal(nrow(fuente), 1L)
  expect_identical(fuente$fecha_datos, "2024")
  expect_identical(fuente$cobertura, "Ecuador continental")
  expect_identical(fuente$actualizacion, "archivo local")
  expect_error(geoecu_leer("susceptibilidad_inundaciones", actualizar = TRUE), "actualizar")
})

test_that("la lectura del MAG conserva los atributos y valida la clase", {
  x <- sf::st_as_sf(data.frame(
    id = "A", SUI = " sin susceptibilidad ",
    wkt = "POLYGON((-80 -1,-79 -1,-79 0,-80 0,-80 -1))"
  ), wkt = "wkt", crs = 4326)
  archivo <- tempfile(fileext = ".geojson")
  on.exit(unlink(archivo), add = TRUE)
  sf::st_write(x, archivo, quiet = TRUE)
  leido <- geoecu_leer("susceptibilidad_inundaciones", archivo = archivo)
  expect_identical(leido$id, "A")
  expect_identical(leido$clase_susceptibilidad, "SIN SUSCEPTIBILIDAD")
  x$SUI <- "sin dato de otra fuente"
  sf::st_write(x, archivo, delete_dsn = TRUE, quiet = TRUE)
  expect_error(geoecu_leer("susceptibilidad_inundaciones", archivo = archivo), "no reconocidas")
})

test_that("el resumen suma los cuatro niveles y distingue la cobertura del mapa", {
  skip_if_not(geoecu_datos_disponibles("alta"))
  parroquia <- read_parroquias(parroquia = 120350, resolucion = "alta", crs = 6933)
  bb <- sf::st_bbox(parroquia)
  bb[["xmax"]] <- mean(bb[c("xmin", "xmax")])
  poligono <- sf::st_as_sfc(bb)
  archivo <- tempfile(fileext = ".gpkg")
  on.exit(unlink(archivo), add = TRUE)
  # Se duplica una clase en el insumo para comprobar que su superficie cuenta una sola vez.
  x <- sf::st_sf(sui = c("ALTA", "ALTA"), geometry = c(poligono, poligono))
  sf::st_write(x, archivo, layer = "susceptibilidad_inundaciones", quiet = TRUE)
  leido <- geoecu_leer("susceptibilidad_inundaciones", archivo = archivo,
                        parroquia = 120350, recortar = TRUE, crs = 6933)
  expect_identical(leido$clase_susceptibilidad, c("ALTA", "ALTA"))
  superficie <- as.numeric(sf::st_area(sf::st_geometry(leido)[1])) / 1e6
  area <- as.numeric(sf::st_area(parroquia)) / 1e6
  res <- geoecu_resumir_inundaciones(archivo, parroquia = 120350)
  expect_equal(nrow(res), 24L)
  expect_setequal(res$codigo_dpa, c("ECU", "12", "1203", "120350"))
  expect_equal(res$superficie_km2[res$clase == "ALTA"], rep(superficie, 4), tolerance = 1e-8)
  expect_equal(res$superficie_km2[res$clase == "SIN COBERTURA"], rep(area - superficie, 4),
               tolerance = 1e-8)
  expect_true(all(res$porcentaje_territorio[res$clase == "SIN SUSCEPTIBILIDAD"] == 0))
  galapagos <- geoecu_resumir_inundaciones(archivo, provincia = 20, nivel = "provincia")
  expect_equal(galapagos$porcentaje_territorio[galapagos$clase == "SIN COBERTURA"], 100)
})

test_that("el lector abre el ZIP de la capa geográfica completa", {
  skip_if(Sys.which("zip") == "")
  carpeta <- tempfile("geoecu-zip-")
  dir.create(carpeta)
  on.exit(unlink(carpeta, recursive = TRUE), add = TRUE)
  archivo <- file.path(carpeta, "ma000_susceptibilidad_inundaciones_2024.shp")
  x <- sf::st_as_sf(data.frame(
    sui = "NO APLICABLE", wkt = "POLYGON((-80 -1,-79 -1,-79 0,-80 0,-80 -1))"
  ), wkt = "wkt", crs = 4326)
  sf::st_write(x, archivo, quiet = TRUE)
  ruta <- file.path(carpeta, "mag.zip")
  utils::zip(ruta, list.files(carpeta, full.names = TRUE), flags = "-q -j")
  expect_identical(geoecu_leer("susceptibilidad_inundaciones", archivo = ruta)$clase_susceptibilidad,
                   "NO APLICABLE")
})
