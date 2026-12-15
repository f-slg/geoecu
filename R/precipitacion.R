#' Calcular la precipitación media y la cobertura de una cuenca
#'
#' Pondera cada celda por su superficie dentro de la cuenca. La media
#' corresponde al área con datos válidos. La cobertura se refiere a la
#' cuenca completa, incluso cuando el archivo solo cubre parte de ella.
#' Se requiere el paquete opcional `terra`.
#'
#' @param lluvia `SpatRaster` de una sola capa con precipitación en mm y
#'   CRS definido, por ejemplo el resultado de [geoecu_leer()] para
#'   `"precipitacion_chirps"`. Los valores negativos, ausentes o infinitos
#'   se tratan como datos faltantes. El cero indica ausencia de lluvia.
#' @param cuenca Objeto `sf` de una fila con un polígono o multipolígono
#'   válido y CRS definido. Se transforma al CRS de la lluvia para conservar
#'   la cuadrícula original.
#' @details La superficie de la cuenca se mide con `terra::expanse()`.
#'   En la parte que intersecta el ráster, el peso de cada celda es su
#'   superficie en km² por la fracción de intersección calculada con
#'   `terra::extract(exact = TRUE)`. La proporción de peso con datos
#'   válidos se aplica a la superficie de esa parte de la cuenca.
#' @return Un `data.frame` de una fila con `lluvia_media_mm`,
#'   `fraccion_con_datos` (entre 0 y 1), `superficie_con_datos_km2` y
#'   `superficie_cuenca_km2`. Las diferencias relativas de hasta `1e-6`
#'   respecto de la cobertura completa se consideran redondeo. Se emite
#'   una advertencia si falta cobertura. Si no hay datos válidos, la media
#'   es `NA` y la cobertura es cero.
#' @seealso [geoecu_leer()], [geoecu_cruzar_cuencas()]
#' @export
#' @examplesIf requireNamespace("terra", quietly = TRUE)
#' # Cuenca rectangular y lluvia de ejemplo en cuatro celdas
#' lluvia <- terra::rast(nrows = 2, ncols = 2, xmin = -79.4, xmax = -79.3,
#'                       ymin = -1.9, ymax = -1.8, crs = "EPSG:4326")
#' terra::values(lluvia) <- c(0, 10, 15, 20)
#' limites <- sf::st_bbox(c(xmin = -79.39, xmax = -79.32,
#'                          ymin = -1.88, ymax = -1.81), crs = 4326)
#' cuenca <- sf::st_sf(geometry = sf::st_as_sfc(limites))
#' geoecu_resumir_precipitacion(lluvia, cuenca)
geoecu_resumir_precipitacion <- function(lluvia, cuenca) {
  if (!requireNamespace("terra", quietly = TRUE)) {
    stop("Instala el paquete 'terra' para resumir la precipitaci\u00f3n.", call. = FALSE)
  }
  if (!inherits(lluvia, "SpatRaster") || terra::nlyr(lluvia) != 1L ||
      !terra::hasValues(lluvia) || !nzchar(terra::crs(lluvia))) {
    stop("Indica un SpatRaster de una capa con valores y CRS en `lluvia`.", call. = FALSE)
  }
  if (!inherits(cuenca, "sf") || nrow(cuenca) != 1L || is.na(sf::st_crs(cuenca)) ||
      !sf::st_geometry_type(cuenca) %in% c("POLYGON", "MULTIPOLYGON") ||
      sf::st_is_empty(cuenca) || !isTRUE(sf::st_is_valid(cuenca))) {
    stop("Indica una sola cuenca sf con un pol\u00edgono v\u00e1lido y CRS definido.",
         call. = FALSE)
  }
  zona <- terra::vect(sf::st_transform(sf::st_geometry(cuenca), terra::crs(lluvia)))
  total <- terra::expanse(zona, unit = "km")
  if (!is.finite(total) || total <= 0) {
    stop("La cuenca debe tener superficie positiva.", call. = FALSE)
  }

  media <- NA_real_
  cobertura <- 0
  dentro <- terra::crop(zona, terra::ext(lluvia))
  if (nrow(dentro)) {
    x <- terra::crop(lluvia, dentro, snap = "out")
    names(x) <- "mm"
    area <- terra::cellSize(x, unit = "km")
    names(area) <- "km2"
    celdas <- terra::extract(c(x, area), dentro, exact = TRUE)
    peso <- celdas$km2 * celdas$fraction
    util <- is.finite(peso) & peso > 0
    valida <- util & is.finite(celdas$mm) & celdas$mm >= 0
    if (any(valida)) {
      media <- stats::weighted.mean(celdas$mm[valida], peso[valida])
      # Mantener la misma medida de área para la cuenca y el recorte.
      fraccion_espacial <- sum(terra::expanse(dentro, unit = "km")) / total
      cobertura <- fraccion_espacial * sum(peso[valida]) / sum(peso[util])
    }
  }

  if (abs(cobertura - 1) <= 1e-6) cobertura <- 1
  if (cobertura > 1) {
    stop("El \u00e1rea con datos excede la superficie de la cuenca. Revisa el CRS y la geometr\u00eda.",
         call. = FALSE)
  }
  if (cobertura == 0) {
    warning("La cuenca no tiene datos de precipitaci\u00f3n v\u00e1lidos.", call. = FALSE)
  } else if (cobertura < 1) {
    warning("Cobertura parcial. La media solo representa el \u00e1rea con datos.", call. = FALSE)
  }
  data.frame(lluvia_media_mm = media, fraccion_con_datos = cobertura,
             superficie_con_datos_km2 = total * cobertura, superficie_cuenca_km2 = total)
}
