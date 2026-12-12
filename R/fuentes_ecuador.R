.fuentes_ecuador <- function() {
  tipos <- rep(c("hidrologicas", "meteorologicas"), each = 2L)
  redes <- rep(c("automaticas", "convencionales"), times = 2L)
  archivos <- c("red_est_hid_autom.zip", "red_est-Hid_convencional.zip",
                "red_est_autom.zip", "red_est_convencio.zip")
  directorios <- paste0("RED_ESTACIONES_", toupper(tipos), "_", toupper(redes), "_2017")
  descargas <- paste0("https://www.inamhi.gob.ec/gisweb/", directorios, "/SHP/", archivos)
  cuencas <- paste0("https://services7.arcgis.com/rxsqAG0ztOQO48WN/ArcGIS/rest/services/",
                    "Unidad_Hidrogr%C3%A1fica_Nivel_5/FeatureServer/0")
  data.frame(
    capa = c(paste("estaciones", tipos, redes, "inamhi", sep = "_"), "cuencas_mae_n5"),
    geometria = c(rep("POINT", 4L), "MULTIPOLYGON"), resolucion = NA_character_,
    fuente = c(rep("INAMHI", 4L), "Ministerio del Ambiente y Energ\u00eda (r\u00e9plica ArcGIS)"),
    version = c(rep("2017", 4L), "Pfafstetter nivel 5"),
    fecha_datos = c(rep("2017", 4L), "2022-11"),
    licencia = c(rep(NA_character_, 4L), "Uso t\u00e9cnico con atribuci\u00f3n al MAE"),
    url = c(rep("https://www.inamhi.gob.ec/geoinformacion-hidrometeorologica/", 4L),
            "https://www.arcgis.com/home/item.html?id=5c24bfc422e84d1aacc8c988a0a768b6"),
    cobertura = c(rep("Ecuador continental", 2L), rep(.cobertura_ecuador, 3L)),
    detalle_espacial = c(rep("Ubicaciones del inventario de estaciones", 4L),
                         "Pfafstetter nivel 5. Gal\u00e1pagos en una unidad"),
    actualizacion = c(rep("edici\u00f3n del paquete", 4L), "descarga a petici\u00f3n"),
    archivo = c(archivos, "cuencas_mae_n5.geojson"),
    md5 = c("bcb72a72a78ac083cec29eb42c887eb0", "02df1fedade19429689c590ef591407d",
            "94144d3bfbb7ca2709ec38f95a9f7829", "5bd9c790cab43923b8d54a92bc7f4357",
            NA_character_),
    acceso = "descarga",
    carpeta = c(rep("inamhi-2017", 4L), "mae-cuencas-2022-11"),
    descarga = c(descargas, paste0(cuencas, "/query?where=1%3D1&outFields=%2A",
                                   "&outSR=4326&f=geojson"))
  )
}

.leer_estaciones_inamhi <- function(ruta, capa) {
  x <- .leer_vector_fuente(ruta)
  codigo <- if (startsWith(capa, "estaciones_hidrologicas_")) "hrs" else "rem"
  campos <- match(c(codigo, "nam"), tolower(names(x)))
  if (anyNA(campos) || any(sf::st_geometry_type(x) != "POINT")) {
    stop("El inventario INAMHI debe contener puntos y los campos ", codigo, " y nam.",
         call. = FALSE)
  }
  x$codigo_estacion <- trimws(as.character(x[[campos[1L]]]))
  x$nombre_estacion <- trimws(as.character(x[[campos[2L]]]))
  x
}

.leer_cuencas_mae <- function(ruta) {
  x <- .leer_vector_fuente(ruta)
  codigo <- match("cod_pfs", tolower(names(x)))
  tipos <- sf::st_geometry_type(x)
  if (is.na(codigo) || any(!tipos %in% c("POLYGON", "MULTIPOLYGON"))) {
    stop("La capa de unidades hidrogr\u00e1ficas debe contener pol\u00edgonos y cod_pfs.",
         call. = FALSE)
  }
  x$codigo_pfafstetter <- trimws(as.character(x[[codigo]]))
  sf::st_cast(x, "MULTIPOLYGON")
}
