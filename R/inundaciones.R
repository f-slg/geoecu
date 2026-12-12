.geoecu_archivo_inundaciones <- "shp_susceptibilidad_inundaciones_2024.zip"
.geoecu_capa_mag <- "ma000_susceptibilidad_inundaciones_2024"
.geoecu_clases_inundaciones <- c("ALTA", "MEDIA", "BAJA", "SIN SUSCEPTIBILIDAD", "NO APLICABLE")

.fuente_inundaciones <- function() {
  data.frame(
    capa = "susceptibilidad_inundaciones", geometria = "MULTIPOLYGON",
    resolucion = NA_character_, fuente = "Ministerio de Agricultura y Ganader\u00eda (MAG)",
    version = "2024", fecha_datos = "2024",
    licencia = "Creative Commons, uso no comercial (cat\u00e1logo MAG)",
    url = paste0("https://www.datosabiertos.gob.ec/dataset/",
                 "mapa-susceptibilidad-a-inundaciones-escala-1-25-000"),
    cobertura = "Ecuador continental", detalle_espacial = "1:25 000",
    actualizacion = "archivo local", archivo = .geoecu_archivo_inundaciones,
    md5 = NA_character_, acceso = "archivo local", carpeta = NA_character_,
    descarga = NA_character_
  )
}

.con_archivo_inundaciones <- function(archivo, leer) {
  if (is.null(archivo)) archivo <- .archivo_local(.geoecu_archivo_inundaciones)
  if (is.null(archivo)) {
    stop("Descarga el ZIP del MAG de geoecu_capas() e indica su ruta en el argumento archivo.",
         call. = FALSE)
  }
  if (!is.character(archivo) || length(archivo) != 1L || is.na(archivo) ||
      !file.exists(archivo) || dir.exists(archivo)) {
    stop("Indica un archivo local existente en ", sQuote("archivo"), ".", call. = FALSE)
  }
  extension <- tolower(tools::file_ext(archivo))
  if (!extension %in% c("zip", "shp", "gpkg", "geojson")) {
    stop("Indica un ZIP con el shapefile completo, un SHP, un GeoPackage o un GeoJSON.",
         call. = FALSE)
  }
  if (extension == "zip") {
    archivo <- normalizePath(archivo, winslash = "/", mustWork = TRUE)
    contenido <- utils::unzip(archivo, list = TRUE)
    capa <- grepl("[.]shp$", contenido$Name, ignore.case = TRUE)
    oficial <- capa & tolower(basename(contenido$Name)) == paste0(.geoecu_capa_mag, ".shp")
    candidatos <- contenido$Name[if (any(oficial)) oficial else capa]
    if (length(candidatos) != 1L) {
      stop("El ZIP debe incluir un shapefile de susceptibilidad identificable.", call. = FALSE)
    }
    base <- sub("[.][^.]+$", "", candidatos)
    nombres <- paste0(tolower(base), c(".shp", ".shx", ".dbf", ".prj", ".cpg",
                                     ".sbn", ".sbx", ".qix"))
    indices <- match(nombres, tolower(contenido$Name))
    if (anyNA(indices[1:4])) {
      stop("Al shapefile del ZIP le faltan componentes SHP, SHX, DBF o PRJ.", call. = FALSE)
    }
    extraer <- contenido[stats::na.omit(indices), , drop = FALSE]
    carpeta <- tempfile("geoecu-inundaciones-")
    dir.create(carpeta)
    on.exit(unlink(carpeta, recursive = TRUE), add = TRUE)
    utils::unzip(archivo, files = extraer$Name, exdir = carpeta, junkpaths = TRUE)
    if (!isTRUE(all(file.size(file.path(carpeta, basename(extraer$Name))) == extraer$Length))) {
      stop("La extracci\u00f3n del ZIP de inundaciones qued\u00f3 incompleta.", call. = FALSE)
    }
    archivo <- file.path(carpeta, basename(candidatos))
  }

  capas <- sf::st_layers(archivo)
  candidatas <- which(tolower(capas$name) %in% c(.geoecu_capa_mag, "susceptibilidad_inundaciones"))
  i <- if (length(capas$name) == 1L) 1L else candidatas
  if (length(i) != 1L) {
    stop("Indica un archivo con una capa de susceptibilidad a inundaciones identificable.",
         call. = FALSE)
  }
  crs <- capas$crs[[i]]
  if (is.na(crs)) stop("La capa de inundaciones debe tener un CRS definido.", call. = FALSE)
  leer(archivo, capas$name[i], crs)
}

.leer_inundaciones <- function(archivo, capa, crs, territorio = NULL) {
  ventana <- if (!is.null(territorio) && nrow(territorio)) {
    bb <- sf::st_bbox(sf::st_transform(sf::st_geometry(territorio), crs))
    sf::st_as_text(sf::st_as_sfc(bb), digits = 16)
  } else character()
  x <- sf::st_read(archivo, layer = capa, quiet = TRUE, stringsAsFactors = FALSE,
                   wkt_filter = ventana)
  campo <- match("sui", tolower(names(x)))
  if (is.na(campo) || any(!sf::st_geometry_type(x) %in% c("POLYGON", "MULTIPOLYGON"))) {
    stop("La capa del MAG debe incluir pol\u00edgonos y el campo de susceptibilidad sui.",
         call. = FALSE)
  }
  x$clase_susceptibilidad <- normalizar_nombre(x[[campo]])
  desconocidas <- setdiff(unique(x$clase_susceptibilidad), .geoecu_clases_inundaciones)
  if (length(desconocidas)) {
    stop("Clases de susceptibilidad no reconocidas: ", paste(desconocidas, collapse = ", "),
         call. = FALSE)
  }
  x
}

.area_union_km2 <- function(x) {
  if (!length(x)) return(0)
  as.numeric(sf::st_area(sf::st_union(x))) / 1e6
}

.inundaciones_por_parroquia <- function(archivo, capa, crs, parroquias, ids) {
  territorio <- parroquias[ids, ]
  mapa <- .leer_inundaciones(archivo, capa, crs, territorio)
  limites <- sf::st_make_valid(sf::st_transform(sf::st_geometry(territorio), 6933))
  superficie <- as.numeric(sf::st_area(limites)) / 1e6
  g <- sf::st_make_valid(sf::st_transform(sf::st_geometry(mapa), 6933))
  piezas <- sf::st_intersection(limites, g)
  indices <- attr(piezas, "idx")
  poligonos <- which(sf::st_dimension(piezas) == 2L)
  grupos <- if (length(poligonos)) split(poligonos, indices[poligonos, 1L]) else list()
  clases <- c(.geoecu_clases_inundaciones, "SIN COBERTURA")
  do.call(rbind, lapply(seq_along(ids), function(i) {
    k <- grupos[[as.character(i)]]
    por_clase <- if (length(k)) split(k, mapa$clase_susceptibilidad[indices[k, 2L]]) else list()
    areas <- vapply(.geoecu_clases_inundaciones, function(clase) {
      .area_union_km2(piezas[por_clase[[clase]]])
    }, numeric(1))
    cubierta <- .area_union_km2(piezas[k])
    data.frame(
      unidad = ids[i], clase = clases,
      superficie_km2 = unname(c(areas, max(0, superficie[i] - cubierta))),
      superficie_territorio_km2 = superficie[i],
      solape_km2 = max(0, sum(areas) - cubierta)
    )
  }))
}

#' Resumir la susceptibilidad a inundaciones por territorio
#'
#' Cruza las clases del mapa del MAG de 2024 con los límites de CONALI
#' a resolución alta. Incluye la superficie sin cobertura cartográfica
#' como una clase propia, además de las cinco clases del MAG. Las áreas
#' se calculan en EPSG:6933. Los filtros delimitan el área de todos los
#' totales devueltos, incluidos los de niveles superiores.
#'
#' @param archivo ZIP con el shapefile completo de 2024, archivo SHP,
#'   GeoPackage o GeoJSON de la fuente. Si es NULL, busca el ZIP del MAG
#'   en la carpeta de [geoecu_usar_carpeta()].
#' @param provincia,canton,parroquia Nombres o códigos DPA, como en [read_dpa].
#' @param nivel Uno o más de "nacional", "provincia", "canton" o
#'   "parroquia". Por defecto se devuelven los cuatro niveles.
#' @return Una tabla con nivel, código DPA (ECU para el total nacional),
#'   territorio, clase, superficie por clase en km², superficie analizada
#'   del territorio en km² y porcentaje de esa superficie. Cuando se
#'   detecta solapamiento entre clases se emite una advertencia.
#' @seealso [geoecu_leer()]
#' @export
geoecu_resumir_inundaciones <- function(archivo = NULL, provincia = NULL, canton = NULL,
                                        parroquia = NULL,
                                        nivel = c("nacional", "provincia", "canton", "parroquia")) {
  nivel <- match.arg(nivel, several.ok = TRUE)
  filtros <- .filtros_dpa(provincia, canton, parroquia)
  limites <- .leer_capa("parroquias", "alta", filtros)
  if (!nrow(limites)) {
    return(data.frame(nivel = character(), codigo_dpa = character(), territorio = character(),
                      clase = character(), superficie_km2 = numeric(),
                      superficie_territorio_km2 = numeric(), porcentaje_territorio = numeric()))
  }

  detalle <- .con_archivo_inundaciones(archivo, function(ruta, capa, crs) {
    grupos <- split(seq_len(nrow(limites)), limites$dpa_provin)
    do.call(rbind, lapply(grupos, function(i) {
      .inundaciones_por_parroquia(ruta, capa, crs, limites, i)
    }))
  })
  if (any(detalle$solape_km2 > 0.0001)) {
    warning("Hay superficies que figuran en m\u00e1s de una clase de susceptibilidad.",
            call. = FALSE)
  }

  salida <- lapply(unique(nivel), function(n) {
    if (n == "nacional") {
      codigo <- rep("ECU", nrow(detalle))
      nombre <- rep(if (length(filtros)) "Selecci\u00f3n en Ecuador" else "Ecuador",
                    nrow(detalle))
    } else {
      columnas <- .columnas_nivel(n)
      codigo <- limites[[columnas$codigo]][detalle$unidad]
      nombre <- limites[[columnas$nombre]][detalle$unidad]
    }
    res <- stats::aggregate(detalle[c("superficie_km2", "superficie_territorio_km2")],
                            list(codigo_dpa = codigo, territorio = nombre,
                                 clase = detalle$clase), sum)
    res$porcentaje_territorio <- 100 * res$superficie_km2 / res$superficie_territorio_km2
    data.frame(nivel = n, res)
  })
  salida <- do.call(rbind, salida)
  rownames(salida) <- NULL
  salida
}
