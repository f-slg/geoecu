test_that("el cruce conserva áreas en los cuatro niveles y acepta Galápagos", {
  skip_if_not(geoecu_datos_disponibles("baja"))
  cuencas <- read_cantones(canton = c("Montalvo", "Isabela"))
  resultado <- geoecu_cruzar_cuencas(cuencas, "dpa_canton", resolucion = "baja")
  expect_setequal(resultado$nivel, c("nacional", "provincia", "canton", "parroquia"))
  expect_setequal(resultado$codigo_dpa[resultado$nivel == "provincia"], c("12", "20"))
  expect_true(all(resultado$superficie_interseccion_km2 > 0))
  cuotas <- stats::aggregate(porcentaje_cuenca ~ id_cuenca + nivel, resultado, sum)
  expect_equal(unname(cuotas$porcentaje_cuenca), rep(100, 8), tolerance = 1e-7)

  solo_pais <- geoecu_cruzar_cuencas(cuencas, "dpa_canton", nivel = "nacional",
                                   resolucion = "baja")
  expect_equal(solo_pais, resultado[resultado$nivel == "nacional", ], ignore_attr = TRUE)
  expect_error(
    geoecu_cruzar_cuencas(cuencas[c(1, 1), ], "dpa_canton", resolucion = "baja"),
    "identificadores"
  )
})

test_that("el cruce devuelve la misma tabla vacía para cero cuencas o cero cruces", {
  skip_if_not(geoecu_datos_disponibles("baja"))
  fuera <- sf::st_as_sfc("POLYGON((-110 0,-109 0,-109 1,-110 1,-110 0))", crs = 4326)
  cuenca <- sf::st_sf(id = "fuera", geometry = fuera)
  vacio <- geoecu_cruzar_cuencas(cuenca[0, ], "id", resolucion = "baja")
  expect_equal(nrow(vacio), 0)
  expect_identical(geoecu_cruzar_cuencas(cuenca, "id", resolucion = "baja"), vacio)
})

test_that("el catálogo ofrece el país y las capas se pueden filtrar por parroquia", {
  skip_if_not(geoecu_datos_disponibles("baja"))
  pais <- geoecu_leer("pais")
  expect_identical(pais$codigo_pais, "ECU")
  expect_true(all(sf::st_is_valid(pais)))
  expect_equal(pais$area_km2, sum(read_provincias()$area_km2))
  expect_lt(sf::st_bbox(pais)[["xmin"]], -90)
  expect_identical(geoecu_leer("parroquias", parroquia = 110150),
                   read_parroquias(parroquia = "Loja", canton = "Loja"))
  skip_if_not(geoecu_datos_disponibles("alta"))
  expect_identical(geoecu_leer("localidades", parroquia = 110150)$nombre, "Loja")
})
