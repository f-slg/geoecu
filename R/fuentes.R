.fuentes_complementarias <- function() {
  niveles <- paste0("ADM", 0:2)
  osm <- c("vias_osm", "rios_osm", "edificios_osm", "puntos_interes_osm")
  archivos_gb <- paste0("geoBoundaries-ECU-", niveles, "_simplified.geojson")
  archivo_ne <- "ne_50m_admin_0_countries.zip"
  archivo_osm <- "ecuador-latest.osm.pbf"
  url_ne <- "https://www.naturalearthdata.com/downloads/50m-cultural-vectors/50m-admin-0-countries-2/"
  url_osm <- "https://download.geofabrik.de/south-america/ecuador/index.html"
  url_esa <- "https://esa-worldcover.org/en/data-access"
  snapshot <- "8ce2700661a28ee944350e2b329bbabb58d2ff83"
  repositorio_gb <- "/wmgeolab/geoBoundaries/"
  datos_gb <- "/releaseData/gbOpen/ECU"
  url_gb <- paste0("https://github.com", repositorio_gb, "tree/", snapshot, datos_gb)
  descarga_gb <- paste0("https://media.githubusercontent.com/media", repositorio_gb,
                        snapshot, datos_gb, "/", niveles, "/", archivos_gb)
  fuentes <- data.frame(
    capa = c("limite_naturalearth", paste0("adm", 0:2, "_geoboundaries"),
             osm, rep("cobertura_worldcover", 2L)),
    geometria = c(rep("MULTIPOLYGON", 4L), "LINESTRING", "LINESTRING",
                  "MULTIPOLYGON", "POINT", rep("RASTER", 2L)),
    resolucion = c(rep(NA_character_, 8L), "baja", "alta"),
    fuente = c("Natural Earth", rep("geoBoundaries gbOpen", 3L),
               rep("OpenStreetMap / Geofabrik", 4L), rep("ESA WorldCover", 2L)),
    version = c("1:50 000 000", rep(substr(snapshot, 1L, 12L), 3L),
                rep("extracto Geofabrik", 4L), rep("v200", 2L)),
    fecha_datos = c(NA_character_, "2011", "2011", "2019",
                    rep(NA_character_, 4L), rep("2021", 2L)),
    licencia = c("Dominio p\u00fablico", "CC0 1.0", "CC0 1.0", "CC BY 3.0 IGO",
                 rep("ODbL 1.0", 4L), rep("CC BY 4.0", 2L)),
    url = c(url_ne, rep(url_gb, 3L), rep(url_osm, 4L), rep(url_esa, 2L)),
    cobertura = .cobertura_ecuador,
    detalle_espacial = c("1:50 000 000", rep("Geometr\u00eda simplificada", 3L),
                         rep("Detalle variable seg\u00fan contribuciones", 4L),
                         "Cerca de 100 m, remuestreado", "10 m nativos"),
    actualizacion = c(rep("edici\u00f3n del paquete", 4L), rep("descarga a petici\u00f3n", 4L),
                      rep("consulta de teselas", 2L)),
    archivo = c(archivo_ne, archivos_gb, rep(archivo_osm, 4L),
                rep(.geoecu_archivo_worldcover, 2L)),
    md5 = c("a33f3bf62d90e1916ebc16fe38959165", "12ea23ea72ce6bf6bceb50ffbf0fe734",
            "e844f3e0dd4c7c8fb27ee7f6f6973073", "3191e182eb85fc0e57f6db190ab7de12",
            rep(NA_character_, 6L)),
    acceso = c(rep("descarga", 8L), "teselas en l\u00ednea", "teselas en l\u00ednea"),
    carpeta = c("naturalearth", rep(paste0("geoboundaries-", substr(snapshot, 1L, 12L)), 3L),
                rep("openstreetmap", 4L), NA, NA),
    descarga = c(paste0("https://naturalearth.s3.amazonaws.com/50m_cultural/", archivo_ne),
                 descarga_gb,
                 rep(paste0("https://download.geofabrik.de/south-america/", archivo_osm), 4L),
                 NA, NA)
  )
  rbind(fuentes, .fuentes_clima(), .fuentes_ecuador(), .fuente_inundaciones())
}

.cobertura_ecuador <- "Ecuador continental y Gal\u00e1pagos"

.ruta_fuente <- function(fuente) {
  ruta <- file.path(tools::R_user_dir("geoecu", which = "cache"), fuente$carpeta, fuente$archivo)
  ruta[is.na(fuente$carpeta) | is.na(fuente$archivo)] <- NA_character_
  ruta
}

.fecha_cache <- function(rutas) {
  fecha <- rep(NA_character_, length(rutas))
  info <- file.info(rutas)
  existe <- !is.na(info$isdir) & !info$isdir
  fecha[existe] <- format(info$mtime[existe], "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  fecha
}

.cache_fuente_disponible <- function(fuente) {
  !is.na(fuente$archivo) &&
    (!is.null(.archivo_local(fuente$archivo)) ||
       (!is.na(fuente$carpeta) && file.exists(.ruta_fuente(fuente))))
}

.fuente_local <- function(fuente, archivo, actualizar = FALSE) {
  if (!is.null(archivo)) return(archivo)
  local <- .archivo_local(fuente$archivo)
  if (!actualizar && !is.null(local)) return(local)
  destino <- .ruta_fuente(fuente)
  es_valido <- function(ruta) {
    if (!file.exists(ruta) || !isTRUE(file.size(ruta) > 0)) return(FALSE)
    if (!is.na(fuente$md5)) {
      return(identical(unname(tools::md5sum(ruta)), fuente$md5))
    }
    extension <- tolower(tools::file_ext(fuente$archivo))
    if (extension == "geojson") {
      # ArcGIS puede responder con HTTP 200 y un objeto de error.
      cabecera <- readChar(ruta, nchars = 512L, useBytes = TRUE)
      return(grepl('"FeatureCollection"', cabecera, fixed = TRUE))
    }
    if (extension == "pbf") {
      cabecera <- readBin(ruta, "raw", n = 15L)
      return(identical(cabecera[5:15], c(as.raw(c(10L, 9L)), charToRaw("OSMHeader"))))
    }
    if (extension == "tif") {
      cabecera <- readBin(ruta, "raw", n = 4L)
      firmas <- list(c(73L, 73L, 42L, 0L), c(77L, 77L, 0L, 42L),
                     c(73L, 73L, 43L, 0L), c(77L, 77L, 0L, 43L))
      return(any(vapply(firmas, function(firma) identical(cabecera, as.raw(firma)), logical(1))))
    }
    if (extension == "csv") {
      return(tryCatch({
        datos <- .power_csv(ruta, .power_parametro(fuente$capa))$datos
        .power_raster(datos)
        TRUE
      }, error = function(e) FALSE, warning = function(w) FALSE))
    }
    TRUE
  }
  if (!actualizar && es_valido(destino)) return(destino)

  dir.create(dirname(destino), recursive = TRUE, showWarnings = FALSE)
  parcial <- tempfile(tmpdir = dirname(destino))
  anterior <- options(timeout = max(600, getOption("timeout")))
  on.exit({ options(anterior); unlink(parcial) }, add = TRUE)
  message("Descargando capa desde ", fuente$fuente, "...\n  ", fuente$descarga)
  estado <- utils::download.file(fuente$descarga, parcial, mode = "wb", quiet = TRUE)
  if (estado != 0L || !es_valido(parcial)) {
    stop("La descarga no coincide con el archivo esperado de ", fuente$fuente, ".",
         call. = FALSE)
  }
  if (!suppressWarnings(file.rename(parcial, destino)) &&
      (actualizar || !es_valido(destino))) {
    stop("No se pudo guardar el archivo en la cach\u00e9: ", destino, call. = FALSE)
  }
  destino
}

.territorio_fuente <- function(filtros) {
  campos <- c("dpa_provin", "dpa_canton", "dpa_parroq")
  nivel <- .geoecu_niveles[[max(1L, which(campos %in% names(filtros)))]]
  .finalizar(.leer_capa(nivel, "alta", filtros), 4326)
}

.filtrar_geometrias <- function(x, territorio, recortar = FALSE) {
  if (is.null(territorio)) return(x)
  if (!nrow(x) || !nrow(territorio)) return(x[0, ])
  # La proyección común permite evaluar y cortar las geometrías con GEOS.
  candidatos <- sf::st_transform(sf::st_geometry(x), 6933)
  zona <- sf::st_transform(sf::st_geometry(territorio), 6933)
  if (recortar) {
    candidatos <- sf::st_make_valid(candidatos)
    zona <- sf::st_make_valid(zona)
  }
  dentro <- lengths(sf::st_intersects(candidatos, zona)) > 0L
  x <- x[dentro, ]
  if (!recortar || !nrow(x) || all(sf::st_geometry_type(x) == "POINT")) return(x)

  dimension <- sf::st_dimension(sf::st_geometry(x))
  trozos <- sf::st_intersection(candidatos[dentro], sf::st_union(zona))
  if (!length(trozos)) return(x[0, ])
  indices <- attr(trozos, "idx")[, 1L]
  conservar <- which(sf::st_dimension(trozos) == dimension[indices])
  if (!length(conservar)) return(x[0, ])
  trozos <- trozos[conservar]
  indices <- indices[conservar]
  # Una colección puede incluir líneas o puntos que solo tocan el límite.
  tipos <- c("POINT", "LINESTRING", "POLYGON")
  mixtas <- which(sf::st_geometry_type(trozos) == "GEOMETRYCOLLECTION")
  for (i in mixtas) {
    trozos[i] <- sf::st_collection_extract(trozos[i], tipos[dimension[indices[i]] + 1L])
  }
  sf::st_set_geometry(x[indices, ], sf::st_transform(trozos, sf::st_crs(x)))
}

.leer_vector_fuente <- function(ruta) {
  if (tolower(tools::file_ext(ruta)) == "zip") {
    ruta <- paste0("/vsizip/", normalizePath(ruta, winslash = "/", mustWork = TRUE))
  }
  sf::st_read(ruta, quiet = TRUE, stringsAsFactors = FALSE)
}

.leer_limite_ne <- function(ruta) {
  x <- .leer_vector_fuente(ruta)
  codigos <- names(x)[tolower(names(x)) == "adm0_a3"]
  if (length(codigos) != 1L || !"ECU" %in% x[[codigos]]) {
    stop("El archivo de Natural Earth debe incluir ADM0_A3 y el c\u00f3digo ECU.",
         call. = FALSE)
  }
  x[x[[codigos]] == "ECU" & !is.na(x[[codigos]]), ]
}

.leer_osm <- function(capa, ruta, territorio, recortar = FALSE) {
  origen <- switch(capa, vias_osm = "lines", rios_osm = "lines",
                   edificios_osm = "multipolygons", puntos_interes_osm = "points")
  condicion <- switch(capa,
    vias_osm = "highway IS NOT NULL",
    rios_osm = "waterway IN ('river', 'stream', 'canal', 'drain', 'ditch', 'tidal_channel')",
    edificios_osm = "building IS NOT NULL AND building <> 'no'",
    puntos_interes_osm = paste(
      "amenity IS NOT NULL OR tourism IS NOT NULL OR shop IS NOT NULL",
      "OR leisure IS NOT NULL OR healthcare IS NOT NULL OR historic IS NOT NULL"
    )
  )
  destino <- tempfile(fileext = ".gpkg")
  on.exit(unlink(destino), add = TRUE)
  opciones <- c("-f", "GPKG", "-nln", capa, "-where", condicion)
  ventana <- character()
  if (!nrow(territorio)) {
    opciones <- c("-f", "GPKG", "-nln", capa, "-where", "1 = 0")
  } else {
    bb <- sf::st_bbox(territorio)
    if (recortar) {
      # Filtrar los nodos en el PBF puede truncar líneas y polígonos.
      ventana <- sf::st_as_text(sf::st_as_sfc(bb))
    } else {
      opciones <- c(opciones, "-spat", format(as.numeric(bb), scientific = FALSE, trim = TRUE))
    }
  }
  config <- system.file("extdata", "osmconf.ini", package = "geoecu")
  sf::gdal_utils("vectortranslate", source = ruta, destination = destino,
                 options = c(opciones, origen), config_options = c(OSM_CONFIG_FILE = config))
  x <- sf::st_read(destino, layer = capa, quiet = TRUE, stringsAsFactors = FALSE,
                   wkt_filter = ventana)
  .filtrar_geometrias(x, territorio, recortar)
}

.reparar_edificios_osm <- function(x) {
  huellas <- sf::st_geometry(x)
  planas <- if (isTRUE(sf::st_is_longlat(huellas))) sf::st_transform(huellas, 6933) else huellas
  validas <- sf::st_is_valid(planas)
  invalidas <- which(is.na(validas) | !validas)
  if (!length(invalidas)) return(x)

  reparadas <- lapply(sf::st_make_valid(planas[invalidas]), function(huella) {
    if (inherits(huella, "GEOMETRYCOLLECTION")) {
      partes <- suppressWarnings(sf::st_collection_extract(sf::st_sfc(huella), "POLYGON"))
      if (!length(partes)) return(sf::st_multipolygon())
      huella <- sf::st_combine(partes)[[1L]]
    }
    if (!inherits(huella, c("POLYGON", "MULTIPOLYGON"))) return(sf::st_multipolygon())
    sf::st_cast(huella, "MULTIPOLYGON")
  })
  reparadas <- sf::st_sfc(reparadas, crs = sf::st_crs(planas))
  huellas[invalidas] <- sf::st_transform(reparadas, sf::st_crs(huellas))
  con_superficie <- !sf::st_is_empty(huellas)
  sf::st_set_geometry(x, huellas)[con_superficie, ]
}
