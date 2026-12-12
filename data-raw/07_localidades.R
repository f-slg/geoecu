# Genera el extracto ecuatoriano de Natural Earth Populated Places Simple 5.1.2.
# Uso: Rscript data-raw/07_localidades.R [ruta_al_zip]
# Utiliza los GeoPackages oficiales de CONALI para asignar los códigos DPA.

archivo <- commandArgs(trailingOnly = TRUE)
construir_localidades <- function(archivo) {
  capa <- "ne_10m_populated_places_simple"
  if (!length(archivo)) {
    archivo <- tempfile(fileext = ".zip")
    on.exit(unlink(archivo), add = TRUE)
    url <- paste0("https://naturalearth.s3.amazonaws.com/10m_cultural/", capa, ".zip")
    utils::download.file(url, archivo, mode = "wb", quiet = TRUE)
  }
  version <- readLines(unz(archivo, paste0(capa, ".VERSION.txt")), warn = FALSE)
  stopifnot(identical(trimws(version), "5.1.2"))
  ruta <- paste0("/vsizip/", normalizePath(archivo, winslash = "/", mustWork = TRUE))
  puntos <- sf::st_read(ruta, capa, quiet = TRUE)
  puntos <- puntos[puntos$adm0_a3 == "ECU", ]
  stopifnot(nrow(puntos) == 37L, !anyDuplicated(puntos$ne_id))
  cantones <- geoecu::read_cantones(resolucion = "alta")
  cruces <- sf::st_intersects(puntos, cantones)
  indice <- vapply(cruces, function(i) if (length(i) == 1L) i else NA_integer_,
                   integer(1))
  coords <- sf::st_coordinates(puntos)
  datos <- data.frame(id = format(puntos$ne_id, scientific = FALSE, trim = TRUE),
                      nombre = puntos$name, dpa_provin = cantones$dpa_provin[indice],
                      dpa_canton = cantones$dpa_canton[indice],
                      longitud = coords[, "X"], latitud = coords[, "Y"])
  datos <- datos[order(datos$id), ]
  dir.create("inst/extdata", showWarnings = FALSE)
  utils::write.csv(datos, "inst/extdata/localidades.csv", row.names = FALSE,
                   na = "", fileEncoding = "UTF-8")
  message(nrow(datos), " localidades, ", sum(is.na(indice)), " sin asignación DPA.")
}

pkgload::load_all(".", quiet = TRUE)
construir_localidades(archivo)
