# Ejecutar desde la raíz del repositorio, después de 08_piloto_h0371.R.
# Rscript data-raw/12_capas_h0371.R [carpeta_CAPAS carpeta_10_GIS]

carpeta <- "data-raw/build/piloto-h0371"
insumos <- "data-raw/insumos/piloto-h0371"
base <- file.path(carpeta, "h0371_cuenca_preliminar.gpkg")
cuenca <- sf::st_read(base, layer = "cuenca", quiet = TRUE)
puntos <- sf::st_read(base, layer = "puntos", quiet = TRUE)
mascara <- sf::st_make_valid(sf::st_geometry(sf::st_transform(cuenca, 32717)))
filtro <- sf::st_as_text(sf::st_as_sfc(sf::st_bbox(mascara)))
borde <- sf::st_bbox(cuenca) + c(-0.01, -0.01, 0.01, 0.01)
bbox_wfs <- paste(c(format(round(as.numeric(borde), 6L), trim = TRUE, decimal.mark = "."),
                   "EPSG:4326"), collapse = ",")

area_km2 <- function(x) {
  as.numeric(sf::st_area(sf::st_transform(x, 6933))) / 1e6
}

recortar <- function(archivo, campos, tipo) {
  datos <- sf::st_read(archivo, wkt_filter = filtro, quiet = TRUE,
                       options = if (startsWith(archivo, "/vsizip/")) "ENCODING=UTF-8" else character())
  if (sf::st_crs(datos) != sf::st_crs(mascara) || !all(campos %in% names(datos))) {
    stop("CRS o campos inesperados en ", basename(archivo), ".")
  }
  datos <- datos[as.vector(sf::st_intersects(datos, mascara, sparse = FALSE)), campos]
  if (!nrow(datos)) return(datos)
  sf::st_agr(datos) <- "constant"
  datos <- sf::st_intersection(sf::st_make_valid(datos), mascara)
  tipos <- sf::st_geometry_type(datos)
  if (any(tipos %in% c("GEOMETRY", "GEOMETRYCOLLECTION"))) {
    datos <- sf::st_collection_extract(datos, tipo)
  }
  datos <- datos[!sf::st_is_empty(datos) &
                   sf::st_geometry_type(datos) %in% c(tipo, paste0("MULTI", tipo)), ]
  if (tipo != "POINT") datos <- sf::st_cast(datos, paste0("MULTI", tipo))
  datos
}

leer_mae <- function(anio) {
  nombre <- sprintf("v_ff010_cobertura_vegetal_%d_a", anio)
  shp <- paste0(nombre, "Polygon.shp")
  archivo <- file.path(insumos, sprintf("mae_cobertura_%d_h0371.zip", anio))
  temporal <- NULL
  if (!file.exists(archivo)) {
    temporal <- tempfile(tmpdir = insumos, fileext = ".zip")
    on.exit(unlink(temporal), add = TRUE)
    url <- paste0("http://ide.ambiente.gob.ec:8080/geoserver/mae_ide/ows",
                  "?service=WFS&version=1.0.0&request=GetFeature",
                  "&typeName=mae_ide:", nombre, "&outputFormat=SHAPE-ZIP",
                  "&format_options=CHARSET:UTF-8&bbox=", bbox_wfs)
    if (utils::download.file(url, temporal, mode = "wb", quiet = TRUE) != 0L) {
      stop("Falló la descarga MAE ", anio, ".")
    }
  }
  zip <- if (is.null(temporal)) archivo else temporal
  if (!identical(readBin(zip, "raw", n = 4L), as.raw(c(80, 75, 3, 4)))) {
    stop("El insumo MAE ", anio, " no es un archivo ZIP: ", zip, ".")
  }
  ruta <- paste0("/vsizip/", normalizePath(zip, mustWork = TRUE), "/", shp)
  x <- recortar(ruta, c("anio_de_re", "cobertura0", "cobertura1"), "POLYGON")
  names(x)[1:3] <- c("anio", "clase", "subclase")
  if (!nrow(x) || anyNA(sf::st_drop_geometry(x)) || any(x$anio != anio)) {
    stop("El mapa MAE no contiene las clases esperadas para ", anio, ".")
  }
  x$superficie_km2 <- area_km2(x)
  superficie <- area_km2(mascara)
  union <- area_km2(sf::st_union(sf::st_geometry(x)))
  hueco <- max(0, superficie - union)
  solape <- max(0, sum(x$superficie_km2) - union)
  message(sprintf("MAE %d: %d polígonos, %.4f%% de cobertura, %.5f km² de solape.",
                  anio, nrow(x), 100 * union / superficie, solape))
  if (max(hueco, solape) > superficie * 0.001) {
    stop("La cobertura MAE ", anio, " supera el 0,1% de hueco o solape en la cuenca.")
  }
  if (!is.null(temporal)) stopifnot(file.rename(temporal, archivo))
  x
}

guardar_gpkg <- function(capas, archivo) {
  temporal <- tempfile(tmpdir = dirname(archivo), fileext = ".gpkg")
  on.exit(unlink(temporal), add = TRUE)
  for (nombre in names(capas)) {
    sf::st_write(capas[[nombre]], temporal, layer = nombre, quiet = TRUE)
  }
  stopifnot(file.rename(temporal, archivo))
}

argumentos <- commandArgs(trailingOnly = TRUE)
if (length(argumentos) && (length(argumentos) != 2L || !all(dir.exists(argumentos)))) {
  stop("Indica las dos carpetas existentes: CAPAS y 10_GIS.")
}

dir.create(insumos, recursive = TRUE, showWarnings = FALSE)
anios <- c(2014L, 2016L)
mapas <- setNames(lapply(anios, leer_mae), paste0("cobertura_mae_", anios))
guardar_gpkg(c(list(cuenca = cuenca, puntos = puntos), mapas),
             file.path(carpeta, "h0371_cobertura_mae.gpkg"))

resumen <- do.call(rbind, lapply(mapas, function(x) {
  y <- stats::aggregate(superficie_km2 ~ anio + clase + subclase,
                        sf::st_drop_geometry(x), sum)
  y$porcentaje_cuenca <- 100 * y$superficie_km2 / area_km2(mascara)
  y[order(-y$porcentaje_cuenca), ]
}))
utils::write.csv(resumen, file.path(carpeta, "h0371_cobertura_mae.csv"), row.names = FALSE)

if (length(argumentos)) {
  catalogo <- data.frame(
    capa = c("rios_simples_igm", "rios_dobles_igm", "vias_igm", "curvas_igm",
             "poblados_igm", "establecimientos_msp_2022", "distritos_msp_2018"),
    raiz = c(rep(1L, 5L), 2L, 2L),
    ruta = c("RED HIDRICA Wilman/Rios_simples_50k_IGM.shp",
             "RED HIDRICA Wilman/Rios_dobles_50k_IGM.shp",
             "RED VIAL ECU Wilman/vias_50k_IGM.shp",
             "crv_l_igm_50000 Wilman/curva_nivel_l.shp",
             "POBLADOS ECU Wilman/poblado_p.shp",
             "CAPAS_GEO_VIGILANCIA_MSP/Nueva carpeta/EST_SALUD_2022.shp",
             paste0("CAPAS_GEO_VIGILANCIA_MSP/MSP_SHAPEFILE_2022/",
                    "ZONIFICACION_PLANIFICACION/DISTRITOS_2018.shp")),
    tipo = c("LINESTRING", "POLYGON", "LINESTRING", "LINESTRING", "POINT",
             "POINT", "POLYGON")
  )
  campos <- list(c("nam", "descripcio"), c("nam", "descripcio"),
                c("descripcio", "typ_desc", "rst_desc"), c("crv", "ela_desc"),
                c("nam", "descripcio"), c("UNI_CODIGO", "UNI_NOMBRE", "DIS_COD"),
                c("DIS_COD", "DIS_DESCRI", "ZON_COD"))
  capas <- lapply(seq_len(nrow(catalogo)), function(i) {
    recortar(file.path(argumentos[catalogo$raiz[i]], catalogo$ruta[i]),
             campos[[i]], catalogo$tipo[i])
  })
  names(capas) <- catalogo$capa
  names(capas$curvas_igm)[names(capas$curvas_igm) == "crv"] <- "cota_m"
  conteos <- vapply(capas, nrow, integer(1))
  if (any(conteos == 0L)) warning("Capas sin registros dentro de H0371: ",
                                  paste(names(conteos)[conteos == 0L], collapse = ", "))
  print(conteos)
  guardar_gpkg(c(list(cuenca = cuenca, puntos = puntos), capas[conteos > 0L]),
               file.path(carpeta, "h0371_contexto_local.gpkg"))
}
