test_that("WorldCover y CHIRPS admiten un GeoTIFF local", {
  skip_if_not_installed("terra")
  archivo <- tempfile(fileext = ".tif")
  on.exit(unlink(archivo), add = TRUE)
  r <- terra::rast(nrows = 2, ncols = 2, xmin = -80, xmax = -79,
                   ymin = -5, ymax = -4, crs = "EPSG:4326")
  terra::values(r) <- c(10, 20, 30, 40)
  terra::writeRaster(r, archivo)

  x <- geoecu_leer("cobertura_worldcover", archivo = archivo)
  expect_s4_class(x, "SpatRaster")
  expect_equal(as.vector(terra::values(x)), c(10, 20, 30, 40))
  x <- geoecu_leer("precipitacion_chirps", archivo = archivo, fecha = "2020-12-01")
  expect_identical(names(x), "precipitacion_mm")
  expect_equal(terra::time(x), as.Date("2020-12-01"))
  expect_error(geoecu_leer("precipitacion_chirps", fecha = "2020-02-30"), "fecha")
  expect_error(geoecu_leer("rios_osm", fecha = "2020-01-01"), "fecha")
})

test_that("NASA POWER conserva los perfiles mensuales de temperatura y humedad", {
  skip_if_not_installed("terra")
  archivo <- tempfile(fileext = ".csv")
  on.exit(unlink(archivo), add = TRUE)
  cabecera <- paste(c("PARAMETER", "LAT", "LON", toupper(month.abb), "ANN"),
                    collapse = ",")
  celdas <- expand.grid(lat = c(-4.5, -4), lon = c(-80, -79.375))
  filas <- vapply(seq_len(nrow(celdas)), function(i) {
    paste(c("RH2M", celdas$lat[i], celdas$lon[i], rep(80, 13L)), collapse = ",")
  }, character(1))
  writeLines(c("-BEGIN HEADER-", "25-year Test Climatologies (2001-2025)",
               "-END HEADER-", cabecera, filas), archivo)
  x <- geoecu_leer("humedad_aire_power", archivo = archivo)
  expect_equal(terra::nlyr(x), 12L)
  expect_identical(names(x)[c(1, 12)], c("ene", "dic"))
  expect_equal(unname(terra::values(x)[1, "ene"]), 80)
  expect_match(attr(x, "periodo_climatologico"), "2001-2025")
  expect_error(geoecu_leer("clima_power", archivo = archivo), "T2M")
})

test_that("OSM usa el territorio de CONALI y sus etiquetas de hidrografia", {
  skip_if_not(geoecu_datos_disponibles("alta"))
  skip_if_not("OSM" %in% sf::st_drivers()$name)
  archivo <- tempfile(fileext = ".osm")
  on.exit(unlink(archivo), add = TRUE)
  writeLines(c(
    '<?xml version="1.0" encoding="UTF-8"?>', '<osm version="0.6">',
    '<node id="1" lat="-3.99" lon="-79.20"/>',
    '<node id="2" lat="-3.98" lon="-79.21"/>',
    '<node id="3" lat="-3.97" lon="-79.22"/>',
    '<way id="1"><nd ref="1"/><nd ref="2"/><tag k="waterway" v="river"/></way>',
    '<way id="2"><nd ref="2"/><nd ref="3"/><tag k="highway" v="residential"/></way>',
    '</osm>'
  ), archivo)
  rios <- geoecu_leer("rios_osm", canton = "Loja", archivo = archivo)
  expect_identical(rios$waterway, "river")
  expect_equal(nrow(rios), 1L)
  expect_error(geoecu_leer("edificios_osm", archivo = archivo), "provincia")
})

test_that("los inventarios INAMHI conservan el c\u00f3digo de cada estaci\u00f3n", {
  catalogo <- geoecu_capas()
  inamhi <- catalogo[catalogo$fuente == "INAMHI", ]
  expect_equal(nrow(inamhi), 4L)
  expect_true(all(inamhi$fecha_datos == "2017"))
  archivo <- tempfile(fileext = ".gpkg")
  on.exit(unlink(archivo), add = TRUE)
  estaciones <- sf::st_as_sf(
    data.frame(hrs = "H0371", nam = "SAN PABLO EN PALMAR", x = -79.3, y = -1.6),
    coords = c("x", "y"), crs = 4326
  )
  sf::st_write(estaciones, archivo, layer = "estaciones", quiet = TRUE)
  x <- geoecu_leer("estaciones_hidrologicas_automaticas_inamhi", archivo = archivo)
  expect_identical(x$codigo_estacion, "H0371")
  expect_identical(x$nombre_estacion, "SAN PABLO EN PALMAR")
  expect_error(
    geoecu_leer("estaciones_meteorologicas_automaticas_inamhi", archivo = archivo),
    "rem y nam"
  )
})

test_that("el lector de cuencas conserva pol\u00edgonos y c\u00f3digos de drenaje", {
  archivo <- tempfile(fileext = ".geojson")
  on.exit(unlink(archivo), add = TRUE)
  cuenca <- sf::st_as_sf(
    data.frame(cod_pfs = 14223L, geometrias = "POLYGON((-80 -1,-79 -1,-79 0,-80 0,-80 -1))"),
    wkt = "geometrias", crs = 4326
  )
  sf::st_write(cuenca, archivo, quiet = TRUE)
  x <- geoecu_leer("cuencas_mae_n5", archivo = archivo)
  expect_identical(x$codigo_pfafstetter, "14223")
  expect_identical(unname(as.character(sf::st_geometry_type(x))), "MULTIPOLYGON")
  expect_equal(as.numeric(sf::st_bbox(x)), c(-80, -1, -79, 0))
})

test_that("el catálogo incluye cobertura, detalle y forma de actualización", {
  x <- geoecu_capas()
  expect_true(all(nzchar(x$cobertura)))
  expect_true(all(nzchar(x$detalle_espacial)))
  expect_true(all(nzchar(x$actualizacion)))
  expect_identical(x$cobertura[x$capa == "estaciones_hidrologicas_automaticas_inamhi"],
                   "Ecuador continental")
  expect_match(x$cobertura[x$capa == "estaciones_meteorologicas_convencionales_inamhi"],
               "Gal\u00e1pagos", fixed = TRUE)
  expect_true(all(is.na(x$fecha_cache) |
                    grepl("^[0-9]{4}-.+Z$", x$fecha_cache)))
  expect_error(geoecu_leer("pais", actualizar = TRUE), "actualizar")
  expect_error(geoecu_leer("rios_osm", recortar = NA), "recortar")
})

test_that("el recorte une territorios y descarta cruces sin la dimensión de la fuente", {
  territorio <- sf::st_as_sf(data.frame(
    id = 1:2, wkt = c("POLYGON((0 0,10 0,10 10,0 10,0 0))",
                      "POLYGON((10 0,20 0,20 10,10 10,10 0))")),
    wkt = "wkt", crs = 6933)
  lineas <- sf::st_as_sf(data.frame(
    id = c("cruza", "toca", "mixta", "fuera"),
    wkt = c("LINESTRING(-5 5,25 5)", "LINESTRING(-2 12,0 10)",
            "MULTILINESTRING((-5 5,25 5),(-2 12,0 10))",
            "LINESTRING(23 4,25 5)")), wkt = "wkt", crs = 6933)
  seleccion <- .filtrar_geometrias(lineas, territorio)
  expect_identical(seleccion$id, c("cruza", "toca", "mixta"))
  expect_equal(as.numeric(sf::st_length(seleccion))[1L], 30)
  recorte <- .filtrar_geometrias(lineas, territorio, recortar = TRUE)
  expect_identical(recorte$id, c("cruza", "mixta"))
  expect_equal(as.numeric(sf::st_length(recorte)), c(20, 20))
  expect_true(all(sf::st_dimension(recorte) == 1L))
  expect_true(all(sf::st_geometry_type(recorte) %in% c("LINESTRING", "MULTILINESTRING")))
  toca <- lineas[2, ]
  expect_identical(.filtrar_geometrias(toca, territorio, TRUE), toca[0, ])
  puntos <- sf::st_as_sf(data.frame(id = 1L, wkt = "MULTIPOINT((1 5),(25 5))"),
                          wkt = "wkt", crs = 6933)
  expect_equal(nrow(sf::st_coordinates(.filtrar_geometrias(puntos, territorio, TRUE))), 1L)
})

test_that("geoecu_leer corta un polígono temático en el límite de una parroquia", {
  skip_if_not(geoecu_datos_disponibles("alta"))
  area <- read_parroquias(parroquia = 110150, resolucion = "alta", crs = 6933)
  bbox <- sf::st_bbox(area) + c(-1000, -1000, 1000, 1000)
  x <- sf::st_sf(id = "cuenca", cod_pfs = 1234L, geometry = sf::st_as_sfc(bbox))
  archivo <- tempfile(fileext = ".gpkg")
  on.exit(unlink(archivo), add = TRUE)
  sf::st_write(x, archivo, layer = "cuenca", quiet = TRUE)
  completa <- geoecu_leer("cuencas_mae_n5", parroquia = 110150, archivo = archivo, crs = 6933)
  recorte <- geoecu_leer("cuencas_mae_n5", parroquia = 110150, archivo = archivo,
                        crs = 6933, recortar = TRUE)
  expect_identical(recorte$id, completa$id)
  expect_identical(recorte$codigo_pfafstetter, "1234")
  expect_lt(as.numeric(sf::st_area(recorte)), as.numeric(sf::st_area(completa)))
  expect_equal(as.numeric(sf::st_area(recorte)), as.numeric(sf::st_area(area)), tolerance = 1e-8)
})

test_that("actualizar valida la descarga antes de reemplazar la caché", {
  carpeta <- tempfile("geoecu-fuente-")
  dir.create(carpeta)
  anterior <- Sys.getenv("R_USER_CACHE_DIR", unset = NA_character_)
  Sys.setenv(R_USER_CACHE_DIR = carpeta)
  on.exit({
    if (is.na(anterior)) Sys.unsetenv("R_USER_CACHE_DIR")
    else Sys.setenv(R_USER_CACHE_DIR = anterior)
    unlink(carpeta, recursive = TRUE)
  }, add = TRUE)
  url <- function(ruta) {
    ruta <- normalizePath(ruta, winslash = "/", mustWork = TRUE)
    if (startsWith(ruta, "/")) paste0("file://", utils::URLencode(ruta))
    else paste0("file:///", utils::URLencode(ruta))
  }
  origen <- file.path(carpeta, "fuente.geojson")
  edicion_1 <- '{"type":"FeatureCollection","features":[],"name":"edicion1"}'
  edicion_2 <- '{"type":"FeatureCollection","features":[],"name":"edicion2"}'
  writeLines(edicion_1, origen)
  fuente <- data.frame(archivo = "cuenca.geojson", carpeta = "prueba",
                       fuente = "prueba", descarga = url(origen), md5 = NA_character_)
  destino <- suppressMessages(.fuente_local(fuente, NULL))
  expect_identical(readLines(destino), edicion_1)
  writeLines(edicion_2, origen)
  expect_identical(readLines(.fuente_local(fuente, NULL)), edicion_1)
  expect_identical(readLines(suppressMessages(.fuente_local(fuente, NULL, TRUE))), edicion_2)
  writeLines("<html>error del servidor</html>", origen)
  expect_error(suppressMessages(.fuente_local(fuente, NULL, TRUE)), "no coincide")
  expect_identical(readLines(destino), edicion_2)
  expect_match(.fecha_cache(destino), "Z$")
})

test_that("NASA POWER conserva la caché si falla la validación de la nueva climatología", {
  skip_if_not_installed("terra")
  carpeta <- tempfile("geoecu-power-")
  dir.create(carpeta)
  anterior <- Sys.getenv("R_USER_CACHE_DIR", unset = NA_character_)
  Sys.setenv(R_USER_CACHE_DIR = carpeta)
  on.exit({
    if (is.na(anterior)) Sys.unsetenv("R_USER_CACHE_DIR")
    else Sys.setenv(R_USER_CACHE_DIR = anterior)
    unlink(carpeta, recursive = TRUE)
  }, add = TRUE)
  origen <- file.path(carpeta, "power.csv")
  fuente <- subset(.fuentes_clima(), capa == "humedad_aire_power")
  fuente$archivo <- "RH2M-continente.csv"
  fuente$carpeta <- "nasa-power-climatologia"
  prefijo <- if (.Platform$OS.type == "windows") "file:///" else "file://"
  fuente$descarga <- paste0(prefijo, utils::URLencode(normalizePath(carpeta, winslash = "/")),
                            "/power.csv")
  cabecera <- c("-BEGIN HEADER-", "-END HEADER-",
                paste(c("PARAMETER", "LAT", "LON", toupper(month.abb)), collapse = ","))
  celdas <- expand.grid(lat = c(-4.5, -4), lon = c(-80, -79.375))
  filas <- vapply(seq_len(nrow(celdas)), function(i) {
    paste(c("RH2M", celdas$lat[i], celdas$lon[i], rep(80, 12)), collapse = ",")
  }, character(1))
  completo <- c(cabecera, filas)
  writeLines(completo, origen)
  destino <- suppressMessages(.fuente_local(fuente, NULL))
  expect_identical(readLines(destino), completo)

  incompletos <- list(cabecera[1L], cabecera, c(cabecera, sub("RH2M", "T2M", filas)),
                       c(cabecera, sub("80$", "dato", filas)),
                       c(cabecera, filas[-1L], sub(",80$", "", filas[1L])))
  for (invalido in incompletos) {
    writeLines(invalido, origen)
    expect_error(suppressMessages(.fuente_local(fuente, NULL, TRUE)), "no coincide")
    expect_identical(readLines(destino), completo)
  }

  writeLines(cabecera[1L], destino)
  actualizado <- c(cabecera, sub("80$", "-999", filas))
  writeLines(actualizado, origen)
  expect_identical(suppressMessages(.fuente_local(fuente, NULL)), destino)
  expect_identical(readLines(destino), actualizado)
})

test_that("el recorte OSM conserva un río que entra y sale entre nodos exteriores", {
  skip_if_not(geoecu_datos_disponibles("alta"))
  skip_if_not("OSM" %in% sf::st_drivers()$name)
  parroquia <- read_parroquias(parroquia = 110150, resolucion = "alta", crs = 6933)
  centro <- sf::st_transform(sf::st_point_on_surface(sf::st_geometry(parroquia)), 4326)
  latitud <- sf::st_coordinates(centro)[1, "Y"]
  bb <- sf::st_bbox(sf::st_transform(parroquia, 4326))
  archivo <- tempfile(fileext = ".osm")
  on.exit(unlink(archivo), add = TRUE)
  writeLines(c(
    '<?xml version="1.0" encoding="UTF-8"?>', '<osm version="0.6">',
    sprintf('<node id="1" lat="%.8f" lon="%.8f"/>', latitud, bb[["xmin"]] - .25),
    sprintf('<node id="2" lat="%.8f" lon="%.8f"/>', latitud, bb[["xmax"]] + .25),
    '<way id="1"><nd ref="1"/><nd ref="2"/><tag k="waterway" v="river"/></way>', '</osm>'
  ), archivo)
  rios <- geoecu_leer("rios_osm", parroquia = 110150, archivo = archivo,
                      recortar = TRUE, crs = 6933)
  expect_identical(rios$waterway, "river")
  expect_gt(as.numeric(sf::st_length(rios)), 0)
  expect_lt(as.numeric(sf::st_length(rios)), 50000)
})

test_that("el lector de edificios OSM repara huellas con cruces y conserva sus atributos", {
  skip_if_not(geoecu_datos_disponibles("alta"))
  skip_if_not("OSM" %in% sf::st_drivers()$name)
  archivo <- tempfile(fileext = ".osm")
  on.exit(unlink(archivo), add = TRUE)
  writeLines(c(
    '<?xml version="1.0" encoding="UTF-8"?>', '<osm version="0.6">',
    '<node id="1" lat="-4.001" lon="-79.201"/>',
    '<node id="2" lat="-4.000" lon="-79.200"/>',
    '<node id="3" lat="-4.001" lon="-79.200"/>',
    '<node id="4" lat="-4.000" lon="-79.201"/>',
    '<way id="5"><nd ref="1"/><nd ref="2"/><nd ref="3"/><nd ref="4"/><nd ref="1"/>',
    '<tag k="building" v="yes"/><tag k="name" v="Edificio de prueba"/></way>', '</osm>'
  ), archivo)
  edificios <- geoecu_leer("edificios_osm", canton = 1101, archivo = archivo, crs = 32717)
  expect_identical(edificios$name, "Edificio de prueba")
  expect_true(all(sf::st_is_valid(edificios)))
  expect_identical(as.character(sf::st_geometry_type(edificios)), "MULTIPOLYGON")
  expect_gt(as.numeric(sf::st_area(edificios)), 0)
})
