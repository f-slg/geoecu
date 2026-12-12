test_that("el catálogo anuncia todas las capas y las localidades están incluidas", {
  catalogo <- geoecu_capas()
  expect_true(all(c("adm2_geoboundaries", "limite_naturalearth", "rios_osm",
                    "cobertura_worldcover", "humedad_aire_power",
                    "precipitacion_chirps") %in% catalogo$capa))
  expect_false(anyDuplicated(catalogo[c("capa", "resolucion")]) > 0)
  expect_true(catalogo$disponible[catalogo$capa == "localidades"])

  x <- geoecu_leer("localidades")
  expect_s3_class(x, "sf")
  expect_equal(nrow(x), 37L)
  expect_equal(sf::st_crs(x)$epsg, 4326L)
  expect_true(all(x$dpa_canton %in% dpa$dpa_canton))
  loja <- geoecu_leer("localidades", provincia = "Loja", canton = "Loja",
                     crs = 32717)
  expect_true(nrow(loja) > 0L)
  expect_true(all(loja$dpa_canton == "1101"))
  expect_equal(sf::st_crs(loja)$epsg, 32717L)
  expect_error(geoecu_leer("vial"), "geoecu_capas", fixed = TRUE)
})

test_that("el CSV del MSP funciona por ruta o desde la carpeta local", {
  carpeta <- tempfile("geoecu-salud-")
  dir.create(carpeta)
  on.exit(unlink(carpeta, recursive = TRUE), add = TRUE)
  anterior <- geoecu_usar_carpeta(carpeta)
  on.exit(geoecu_usar_carpeta(anterior), add = TRUE)
  expect_error(geoecu_leer("establecimientos_salud"), "IEDG")

  archivo <- file.path(carpeta, "20260709_ESTABLECIMIENTOS_MSP_CONAGE.csv")
  writeLines(enc2utf8(c(
    "UNI_CODIGO;NOMBRE_OFICIAL;DPA_PROVIN;DPA_CANTON;DPA_PARROQ;LONGITUD;LATITUD",
    "001;Centro Loja;11;1101;110150;-79.2;-4.0",
    "002;Centro Ca\u00f1ar;3;304;30450;-78,9;-2,6"
  )), archivo, useBytes = TRUE)
  expect_true(geoecu_capas()$disponible[geoecu_capas()$capa == "establecimientos_salud"])
  x <- geoecu_leer("establecimientos_salud", archivo = archivo, provincia = "Ca\u00f1ar")
  expect_identical(x$id, "002")
  expect_identical(x$nombre, "Centro Ca\u00f1ar")
  expect_identical(x$dpa_parroq, "030450")
  expect_equal(unname(sf::st_coordinates(x)[1, ]), c(-78.9, -2.6))
  expect_identical(geoecu_leer("establecimientos_salud", canton = 1101)$id, "001")
})

test_that("el filtro en el GeoPackage conserva los resultados y el esquema", {
  skip_if_not(geoecu_datos_disponibles("alta"))
  nacional <- read_parroquias(resolucion = "alta")
  esperado <- nacional[nacional$dpa_canton == "1110", ]
  rownames(esperado) <- NULL
  expect_identical(
    geoecu_leer("parroquias", provincia = "Loja", canton = "Puyango", resolucion = "alta"),
    esperado
  )
  expect_identical(read_parroquias(canton = "Puyango", tipo = "zona", resolucion = "alta"),
                   esperado[0, ])
  expect_identical(read_parroquias(provincia = character(), resolucion = "alta"),
                   esperado[0, ])
})

test_that("el desplazamiento común sirve para una capa con puntos solo en Galápagos", {
  referencia <- sf::st_as_sf(
    data.frame(dpa_provin = c("11", "11", "20", "20"),
               x = c(-80, -75, -92, -90), y = c(-4, 1, -2, 0)),
    coords = c("x", "y"), crs = 4326
  )
  puntos <- referencia[c(3, 4), ]
  mov <- reubicar_galapagos(referencia)
  expect_equal(sf::st_coordinates(reubicar_galapagos(puntos, referencia = referencia)),
               sf::st_coordinates(mov[c(3, 4), ]))
  expect_error(reubicar_galapagos(puntos, referencia = mov), "referencia")
})
