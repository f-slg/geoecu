#' Cruzar cuencas con los límites administrativos de Ecuador
#'
#' Mide la superficie de cada cuenca que intersecta el país, sus provincias,
#' cantones y parroquias. Incluye Galápagos y las zonas en estudio de CONALI.
#' Los resultados de los niveles superiores se suman desde el nivel más
#' detallado solicitado, para que las superficies sean consistentes.
#'
#' @param cuencas Objeto `sf` de polígonos o multipolígonos con CRS definido.
#' @param codigo Nombre de la columna con un identificador único por cuenca.
#' @param nivel Uno o más de `"nacional"`, `"provincia"`, `"canton"` o
#'   `"parroquia"`. Por defecto se devuelven los cuatro niveles.
#' @param resolucion Resolución de los límites CONALI, como en [read_dpa].
#'   Por defecto se usa la resolución alta.
#' @return Un `data.frame` con el identificador de la cuenca
#'   (`id_cuenca`), el nivel, el `codigo_dpa` (o `"ECU"` para el país),
#'   el nombre del `territorio`, la `superficie_interseccion_km2`,
#'   la `superficie_cuenca_km2` y el `porcentaje_cuenca`. Las áreas se
#'   calculan en EPSG:6933. Solo se incluyen intersecciones con área positiva.
#'   Si hay superficie fuera de Ecuador, los porcentajes suman menos de 100
#'   dentro de un nivel. Las cuencas superpuestas se computan por separado.
#' @seealso [geoecu_leer()], [geoecu_unir()]
#' @export
#' @examplesIf geoecu_datos_disponibles("alta")
#' # Ejemplo con un polígono de referencia
#' cuenca <- read_cantones(canton = "Montalvo", resolucion = "alta")
#' geoecu_cruzar_cuencas(cuenca, "dpa_canton")
geoecu_cruzar_cuencas <- function(cuencas, codigo,
                                  nivel = c("nacional", "provincia", "canton", "parroquia"),
                                  resolucion = c("alta", "baja")) {
  nivel <- match.arg(nivel, several.ok = TRUE)
  resolucion <- match.arg(resolucion)
  if (!inherits(cuencas, "sf") || is.na(sf::st_crs(cuencas)) ||
      any(!sf::st_geometry_type(cuencas) %in% c("POLYGON", "MULTIPOLYGON"))) {
    stop("Indica un objeto sf de pol\u00edgonos con CRS definido en `cuencas`.", call. = FALSE)
  }
  if (!is.character(codigo) || length(codigo) != 1L || is.na(codigo) ||
      !codigo %in% names(cuencas) || !is.atomic(cuencas[[codigo]]) ||
      !is.null(dim(cuencas[[codigo]]))) {
    stop("`codigo` debe indicar una columna con los identificadores de cuenca.", call. = FALSE)
  }
  ids <- trimws(as.character(cuencas[[codigo]]))
  if (anyNA(ids) || any(!nzchar(ids)) || anyDuplicated(ids)) {
    stop("Los identificadores de cuenca deben ser \u00fanicos y no vac\u00edos.", call. = FALSE)
  }

  vacio <- data.frame(id_cuenca = character(), nivel = character(),
                      codigo_dpa = character(), territorio = character(),
                      superficie_interseccion_km2 = numeric(),
                      superficie_cuenca_km2 = numeric(), porcentaje_cuenca = numeric())
  if (!length(ids)) return(vacio)
  cuenca <- sf::st_make_valid(sf::st_transform(sf::st_geometry(cuencas), 6933))
  areas <- as.numeric(sf::st_area(cuenca)) / 1e6
  if (any(!is.finite(areas) | areas <= 0)) {
    stop("Cada cuenca debe tener superficie positiva.", call. = FALSE)
  }

  niveles <- c("nacional", names(.geoecu_niveles))
  detalle <- niveles[max(2L, match(nivel, niveles))]
  limites <- .leer_capa(.geoecu_niveles[[detalle]], resolucion, list())
  territorio <- sf::st_make_valid(sf::st_transform(sf::st_geometry(limites), 6933))
  cruces <- sf::st_intersection(territorio, cuenca)
  superficies <- as.numeric(sf::st_area(cruces)) / 1e6
  ok <- superficies > 0
  if (!any(ok)) return(vacio)
  indices <- attr(cruces, "idx")[ok, , drop = FALSE]
  datos <- data.frame(unidad = indices[, 1L], cuenca = indices[, 2L],
                      superficie = superficies[ok])

  partes <- lapply(unique(nivel), function(n) {
    if (n == "nacional") {
      clave <- rep("ECU", nrow(datos))
      nombre <- rep("Ecuador", nrow(datos))
    } else {
      columnas <- .columnas_nivel(n)
      clave <- limites[[columnas$codigo]][datos$unidad]
      nombre <- limites[[columnas$nombre]][datos$unidad]
    }
    res <- stats::aggregate(datos$superficie,
                            list(cuenca = datos$cuenca, codigo_dpa = clave, territorio = nombre),
                            sum)
    data.frame(id_cuenca = ids[res$cuenca], nivel = n,
               codigo_dpa = res$codigo_dpa, territorio = res$territorio,
               superficie_interseccion_km2 = res$x,
               superficie_cuenca_km2 = areas[res$cuenca],
               porcentaje_cuenca = 100 * res$x / areas[res$cuenca])
  })
  salida <- do.call(rbind, partes)
  salida <- salida[order(match(salida$id_cuenca, ids), match(salida$nivel, nivel),
                         salida$codigo_dpa), ]
  rownames(salida) <- NULL
  salida
}
