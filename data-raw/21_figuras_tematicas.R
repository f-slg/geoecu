# Desde la raíz del repositorio. Sin argumentos, genera la galería temática.
# Rscript data-raw/21_figuras_tematicas.R clima osm-loja --salida=galeria
# En R: source("data-raw/21_figuras_tematicas.R"); figuras_tematicas("clima")

figuras_tematicas <- function(figuras = NULL, salida = "man/figures",
                              verificar_insumos = FALSE) {
  library(geoecu)
  library(ggplot2)
  library(patchwork)

  insumos <- "data-raw/insumos"
  galeria <- file.path(insumos, "galeria")
  build <- "data-raw/build"
  piloto <- file.path(build, "piloto-h0371")
  carpeta_exposicion <- file.path(build, "exposicion-inundaciones-ecuador")
  tinta <- "#153346"
  secundario <- "#476371"
  azul <- "#176D85"
  verde <- "#257A69"
  oro <- "#A86111"
  rojo <- "#AC4B37"
  gris <- "#C9D1D7"
  agua <- "#F2F7F9"
  limites <- "#8296A1"

  tema <- theme_minimal(base_size = 11) +
    theme(
      text = element_text(color = tinta),
      axis.title = element_text(color = secundario),
      axis.text = element_text(color = secundario),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "#DFE7EC", linewidth = .25),
      legend.position = "bottom",
      plot.title = element_text(face = "bold", size = 12, margin = margin(b = 4)),
      plot.subtitle = element_text(color = secundario, size = 10, margin = margin(b = 8)),
      strip.text = element_text(face = "bold", color = tinta),
      plot.margin = margin(9, 9, 9, 9)
    )
  tema_mapa <- tema + theme(
    axis.text = element_blank(), axis.title = element_blank(), axis.ticks = element_blank(),
    panel.grid = element_blank(), panel.background = element_rect(fill = agua, color = NA)
  )
  tema_titulo <- theme(
    plot.title = element_text(face = "bold", color = tinta, size = 19, margin = margin(b = 6)),
    plot.subtitle = element_text(color = secundario, size = 10.5, margin = margin(b = 8)),
    plot.caption = element_text(color = secundario, size = 8.5, hjust = 0, margin = margin(t = 8)),
    plot.caption.position = "plot",
    plot.margin = margin(14, 16, 12, 16)
  )
  numero <- function(x, accuracy = NULL) {
    scales::number(x, accuracy = accuracy, big.mark = ".", decimal.mark = ",")
  }
  entero <- scales::label_number(accuracy = 1, big.mark = ".", decimal.mark = ",")
  rotulo <- function(x) tools::toTitleCase(tolower(x))

  guardar <- function(nombre, p, titulo, subtitulo, fuente, ancho = 11, alto = 6.2) {
    p <- wrap_plots(p) + plot_annotation(
      title = titulo, subtitle = subtitulo, caption = fuente, theme = tema_titulo
    )
    ruta <- file.path(salida, paste0("README-", nombre, ".png"))
    ggsave(ruta, p, width = ancho, height = alto, dpi = 160, bg = "white")
    message("Figura: ", ruta)
  }

  leer <- function(carpeta, nombre, ...) {
    utils::read.csv(file.path(carpeta, nombre), stringsAsFactors = FALSE, ...)
  }

  rio <- file.path(piloto, "h0371_cuenca_preliminar.gpkg")

  leer_cuenca <- function() sf::st_read(rio, layer = "cuenca", quiet = TRUE)

  datos_provinciales <- function(datos = leer(carpeta_exposicion, "resumen_dpa.csv",
                                             colClasses = c(codigo_dpa = "character"))) {
    subset(datos, nivel == "provincia" & codigo_dpa %in% sprintf("%02d", 1:24))
  }

  referencias <- function() {
    pais <- geoecu_leer("pais")
    ne <- geoecu_leer("limite_naturalearth")
    lugares <- geoecu_leer("localidades")
    lugares <- lugares[lugares$dpa_provin != "20", ]
    regional <- ggplot() +
      geom_sf(data = pais, aes(fill = "CONALI"), color = tinta, linewidth = .25) +
      geom_sf(data = ne, aes(color = "Natural Earth"), fill = NA, linewidth = .44, linetype = "dashed") +
      geom_sf(data = lugares, aes(color = "Localidades de referencia"), size = 1.35) +
      scale_fill_manual(values = c(CONALI = "#F0EDDE"), guide = "none") +
      scale_color_manual(values = c("Natural Earth" = oro, "Localidades de referencia" = azul)) +
      coord_sf(xlim = c(-81.4, -75), ylim = c(-5.2, 1.55), expand = FALSE) +
      labs(title = "Límite nacional y centros poblados", subtitle = "Vista de Ecuador continental",
           color = NULL) + tema_mapa

    dpa <- read_cantones(canton = "Puyango", resolucion = "alta")
    parroquias <- read_parroquias(canton = "Puyango", resolucion = "alta")
    gb <- geoecu_leer("adm2_geoboundaries", canton = "Puyango")
    bb <- sf::st_bbox(dpa)
    detalle_ref <- ggplot() +
      geom_sf(data = parroquias, aes(fill = "Parroquias CONALI"), color = limites, linewidth = .38) +
      geom_sf(data = gb, aes(color = "geoBoundaries ADM2"), fill = NA, linewidth = .64, linetype = "dashed") +
      geom_sf(data = dpa, aes(color = "Cantón CONALI"), fill = NA, linewidth = .48) +
      scale_fill_manual(values = c("Parroquias CONALI" = "#D7EBE7")) +
      scale_color_manual(values = c("Cantón CONALI" = tinta, "geoBoundaries ADM2" = oro)) +
      guides(color = guide_legend(order = 1), fill = guide_legend(order = 2)) +
      coord_sf(xlim = bb[c("xmin", "xmax")] + c(-.02, .02),
               ylim = bb[c("ymin", "ymax")] + c(-.02, .02), expand = FALSE) +
      labs(title = "Detalle de Puyango", subtitle = "Comparación de representaciones cartográficas",
           color = NULL, fill = NULL) + tema_mapa
    guardar("referencias", regional + detalle_ref,
            "Límites administrativos, contornos de referencia y localidades",
            "CONALI para consultas DPA · Natural Earth y geoBoundaries para contexto cartográfico",
            "Fuentes: CONALI 2026 · Natural Earth 1:50.000.000 y Populated Places Simple · geoBoundaries gbOpen ADM2 (2019).")
  }

  hidrografia <- function() {
    h0371 <- leer_cuenca()
    cuencas <- geoecu_leer("cuencas_mae_n5", archivo = file.path(insumos, "cuencas_mae_n5.geojson"))
    tipos <- c(hidrologicas = "Hidrológica", meteorologicas = "Meteorológica")
    archivos <- list(
      hidrologicas = c(automaticas = "red_est_hid_autom.zip", convencionales = "red_est-Hid_convencional.zip"),
      meteorologicas = c(automaticas = "red_est_autom.zip", convencionales = "red_est_convencio.zip")
    )
    red <- do.call(rbind, lapply(names(tipos), function(tipo) {
      do.call(rbind, lapply(names(archivos[[tipo]]), function(modo) {
        pts <- geoecu_leer(paste("estaciones", tipo, modo, "inamhi", sep = "_"),
                           archivo = file.path(galeria, archivos[[tipo]][[modo]]))
        sf::st_sf(red = tipos[[tipo]], geometry = sf::st_geometry(pts))
      }))
    }))
    prov_cont <- read_provincias()
    prov_cont <- prov_cont[prov_cont$dpa_provin != "20", ]
    hidro <- ggplot() +
      geom_sf(data = prov_cont, fill = "#F8F7EE", color = NA) +
      geom_sf(data = cuencas, fill = NA, color = "#83A6B7", linewidth = .18) +
      geom_sf(data = prov_cont, fill = NA, color = tinta, linewidth = .24) +
      geom_sf(data = red, aes(color = red, shape = red), size = 1.25, alpha = .70) +
      scale_color_manual(values = c("Hidrológica" = azul, "Meteorológica" = oro)) +
      scale_shape_manual(values = c("Hidrológica" = 16, "Meteorológica" = 17)) +
      coord_sf(xlim = c(-81.3, -75), ylim = c(-5.1, 1.6), expand = FALSE) +
      labs(title = "Cuencas y estaciones", color = NULL, shape = NULL) + tema_mapa

    cruce <- geoecu_cruzar_cuencas(h0371, "estacion", nivel = "canton")
    cruce$territorio <- rotulo(cruce$territorio)
    cruce$superficie <- cruce$superficie_interseccion_km2
    barras_cuenca <- ggplot(cruce, aes(superficie, reorder(territorio, superficie))) +
      geom_col(fill = azul, width = .64) +
      geom_text(aes(label = numero(superficie, accuracy = .1)), hjust = -.14, size = 3, color = tinta) +
      scale_x_continuous(labels = entero, expand = expansion(mult = c(0, .18))) +
      labs(title = "Una cuenca en cinco cantones", subtitle = "Superficie de H0371 que cae en cada cantón",
           x = "Área de intersección (km²)", y = NULL) +
      tema + theme(panel.grid.major.y = element_blank())
    guardar("hidrografia", hidro + barras_cuenca + plot_layout(widths = c(1, 1.05)),
            "Hidrografía del Ecuador", "Inventarios del INAMHI y cruce de una cuenca con límites administrativos",
            "Fuentes: MAE, unidades hidrográficas nivel 5 (2022) · INAMHI, inventarios de estaciones (2017) · CONALI · Delimitación preliminar H0371.")
  }

  osm_loja <- function() {
    osm <- file.path(galeria, "ecuador-latest.osm.pbf")
    ventana <- sf::st_bbox(c(xmin = -79.222, ymin = -4.016, xmax = -79.184, ymax = -3.982), crs = 4326)
    capas_osm <- c("edificios_osm", "vias_osm", "rios_osm", "puntos_interes_osm")
    ventana_utm <- sf::st_transform(sf::st_as_sfc(ventana), 32717)
    loja <- lapply(setNames(capas_osm, capas_osm), function(capa) {
      x <- geoecu_leer(capa, parroquia = "110150", archivo = osm, crs = 32717)
      x <- sf::st_make_valid(x)
      x[lengths(sf::st_intersects(x, ventana_utm)) > 0L, ]
    })
    stopifnot(all(lengths(lapply(loja, sf::st_geometry)) > 0L))
    osm_mapa <- ggplot() +
      geom_sf(data = loja$edificios_osm, aes(fill = "Edificio"), color = NA, alpha = .78) +
      geom_sf(data = loja$vias_osm, aes(color = "Vía"), linewidth = .28, alpha = .8) +
      geom_sf(data = loja$rios_osm, aes(color = "Curso de agua"), linewidth = .56) +
      geom_sf(data = loja$puntos_interes_osm, aes(color = "Punto de interés"), size = .72, alpha = .65) +
      scale_fill_manual(values = c(Edificio = "#CBD4D7")) +
      scale_color_manual(values = c("Vía" = "#BD8B52", "Curso de agua" = azul, "Punto de interés" = verde)) +
      guides(color = guide_legend(order = 1, override.aes = list(alpha = 1, linewidth = .75)),
             fill = guide_legend(order = 2)) +
      coord_sf(crs = sf::st_crs(4326), xlim = ventana[c("xmin", "xmax")],
               ylim = ventana[c("ymin", "ymax")], expand = FALSE) +
      labs(color = NULL, fill = NULL) + tema_mapa
    guardar("osm-loja", osm_mapa, "Loja | Calles, edificios y ríos",
            "Cuatro capas del mismo extracto de Ecuador, con un acercamiento al centro urbano",
            "© OpenStreetMap contributors · Extracto de Geofabrik · ODbL 1.0.", ancho = 8.8, alto = 7.2)
  }

  clima <- function() {
    h_wgs <- sf::st_transform(leer_cuenca(), 4326)
    estacion <- sf::st_read(rio, layer = "puntos", quiet = TRUE)
    estacion <- sf::st_transform(estacion[estacion$punto == "INAMHI", ], 4326)
    extraer_meses <- function(capa, archivo, variable) {
      x <- geoecu_leer(capa, archivo = file.path(galeria, archivo))
      v <- terra::extract(x, sf::st_coordinates(estacion)[, 1:2, drop = FALSE])
      stopifnot(length(v) == 12L, all(is.finite(as.numeric(v[1, ]))))
      data.frame(mes = factor(names(v), levels = names(v)), valor = as.numeric(v[1, ]),
                 variable = variable, periodo = attr(x, "periodo_climatologico"))
    }
    clima <- rbind(extraer_meses("clima_power", "T2M.csv", "Temperatura (°C)"),
                   extraer_meses("humedad_aire_power", "RH2M.csv", "Humedad relativa (%)"))
    stopifnot(length(unique(clima$periodo)) == 1L)
    periodo <- sub("^.*?([0-9]{4})[^0-9]+([0-9]{4}).*$", "\\1–\\2", clima$periodo[1])
    clima$variable <- factor(clima$variable, levels = unique(clima$variable))
    p_clima <- ggplot(clima, aes(mes, valor, group = variable, color = variable)) +
      geom_line(linewidth = .85) + geom_point(size = 1.8) +
      facet_wrap(vars(variable), ncol = 1, scales = "free_y") +
      scale_color_manual(values = c(oro, azul), guide = "none") +
      labs(title = "Climatología mensual", subtitle = paste("Celda que contiene H0371 ·", periodo),
           x = NULL, y = NULL) + tema

    fecha <- "2026-12-05"
    chirps <- file.path(insumos, "piloto-h0371", "chirps-diario-prelim",
                        paste0("chirps-v3.0.prelim.", gsub("-", ".", fecha, fixed = TRUE), ".tif"))
    lluvia <- geoecu_leer("precipitacion_chirps", archivo = chirps, fecha = fecha, preliminar = TRUE)
    lluvia_df <- terra::as.data.frame(lluvia, xy = TRUE, na.rm = TRUE)
    bb <- sf::st_bbox(h_wgs)
    p_lluvia <- ggplot() +
      geom_raster(data = lluvia_df, aes(x, y, fill = precipitacion_mm)) +
      geom_sf(data = h_wgs, fill = NA, color = tinta, linewidth = .52) +
      scale_fill_gradient(low = "#E1F0F2", high = "#07597A", name = "mm/día") +
      coord_sf(xlim = bb[c("xmin", "xmax")] + c(-.06, .06),
               ylim = bb[c("ymin", "ymax")] + c(-.06, .06), expand = FALSE) +
      labs(title = "Lluvia estimada", subtitle = "5 de diciembre de 2026 · cuenca H0371") + tema_mapa
    guardar("clima", p_clima + p_lluvia + plot_layout(widths = c(1, 1)),
            "Temperatura, humedad del aire y precipitación",
            "La climatología resume meses típicos. CHIRPS muestra la estimación de un día.",
            "Fuentes: NASA POWER, T2M y RH2M · CHIRPS v3 sat preliminar (0,05°) · Delimitación preliminar H0371.")
  }

  cobertura_suelo <- function() {
    h_wgs <- sf::st_transform(leer_cuenca(), 4326)
    suelo_raster <- terra::rast(file.path(piloto, "h0371_cobertura_worldcover_2021.tif"))
    names(suelo_raster) <- "codigo"
    pixels <- terra::as.data.frame(suelo_raster, xy = TRUE, na.rm = TRUE)
    wc_etiquetas <- c(`10` = "Arbolado", `20` = "Matorral", `30` = "Herbazal", `40` = "Cultivo",
                      `50` = "Construido", `60` = "Suelo desnudo", `80` = "Agua", `90` = "Humedal herbáceo")
    wc_color <- setNames(c("#276856", "#B39862", "#9AB16C", "#E3B471", "#A75853", "#D4C8B8",
                           "#3983A4", "#69A9A7"), unname(wc_etiquetas))
    pixels$clase <- unname(wc_etiquetas[as.character(pixels$codigo)])
    stopifnot(!anyNA(pixels$clase))
    p_wc <- ggplot(pixels, aes(x, y, fill = clase)) +
      geom_raster() + geom_sf(data = h_wgs, inherit.aes = FALSE, fill = NA, color = tinta, linewidth = .3) +
      scale_fill_manual(values = wc_color, guide = guide_legend(nrow = 2, byrow = TRUE)) +
      labs(title = "ESA WorldCover · 2021", subtitle = "Recorte de la cuenca, cerca de 100 m", fill = NULL) +
      tema_mapa + theme(legend.text = element_text(size = 8))

    mae <- leer(piloto, "h0371_cobertura_mae.csv")
    mae <- aggregate(porcentaje_cuenca ~ anio + clase, mae, sum)
    clases_mae <- c("TIERRA AGROPECUARIA" = "Tierra agropecuaria", "BOSQUE" = "Bosque",
                    "VEGETACION ARBUSTIVA Y HERBACEA" = "Vegetación arbustiva y herbácea")
    mae$grupo <- unname(clases_mae[normalizar_nombre(mae$clase)])
    mae$grupo[is.na(mae$grupo)] <- "Otras clases"
    mae <- aggregate(porcentaje_cuenca ~ anio + grupo, mae, sum)
    mae$grupo <- factor(mae$grupo, levels = rev(c(unname(clases_mae), "Otras clases")))
    p_mae <- ggplot(mae, aes(porcentaje_cuenca, grupo, fill = factor(anio))) +
      geom_col(position = "dodge", width = .68) +
      scale_x_continuous(labels = scales::label_percent(scale = 1, accuracy = 1)) +
      scale_fill_manual(values = c("#7493A2", "#247969")) +
      scale_y_discrete(labels = function(x) ifelse(x == "Vegetación arbustiva y herbácea",
                                                  "Vegetación arbustiva\ny herbácea", x)) +
      labs(title = "Cobertura histórica MAE", subtitle = "Superficie por clase general", x = "% de la cuenca",
           y = NULL, fill = NULL) +
      tema + theme(panel.grid.major.y = element_blank())
    guardar("cobertura-suelo", p_wc + p_mae + plot_layout(widths = c(1.05, 1)),
            "Cobertura del suelo en San Pablo en Palmar",
            "Dos productos con fechas, resolución y leyendas propias",
            "Fuentes: ESA WorldCover 2021 v200 (remuestreado en el piloto) · MAE, mapas 2014 y 2016 a escala 1:100.000.")
  }

  susceptibilidad <- function() {
    provincias <- datos_provinciales()
    provincias$pct_alta <- 100 * provincias$mag_km2_alta / provincias$superficie_km2
    mapa <- geoecu_unir(provincias[c("codigo_dpa", "pct_alta")], "codigo_dpa", "provincia", crs = 32717)
    mapa <- reubicar_galapagos(mapa)
    p_mag <- ggplot(mapa) +
      geom_sf(aes(fill = pct_alta), color = "white", linewidth = .31) +
      geom_sf(data = marco_galapagos(mapa), color = limites, fill = NA, linewidth = .3) +
      scale_fill_gradientn(colors = c("#FFF1D5", "#E9A66E", "#A94934", "#702938"), na.value = gris,
                           labels = scales::label_percent(scale = 1, accuracy = 1), name = "Clase alta") +
      labs(title = "Porcentaje del territorio provincial",
           subtitle = "Gris · Galápagos sin cobertura del MAG") + tema_mapa

    prov_alta <- head(provincias[order(-provincias$mag_km2_alta), ], 7L)
    prov_alta$territorio <- rotulo(prov_alta$territorio)
    p_area <- ggplot(prov_alta, aes(mag_km2_alta, reorder(territorio, mag_km2_alta))) +
      geom_col(fill = rojo, width = .64) +
      geom_text(aes(label = entero(mag_km2_alta)), hjust = -.12, size = 3, color = tinta) +
      scale_x_continuous(labels = entero, expand = expansion(mult = c(0, .21))) +
      labs(title = "Provincias con mayor superficie alta", x = "Área en clase alta (km²)", y = NULL) +
      tema + theme(panel.grid.major.y = element_blank())
    guardar("susceptibilidad", p_mag + p_area + plot_layout(widths = c(1.12, 1)),
            "Susceptibilidad alta a inundaciones",
            "Resumen territorial del mapa del MAG · escala 1:25.000",
            "Fuentes: MAG 2024 · CONALI 2026 · Las áreas se miden antes de reubicar Galápagos para el mapa.")
  }

  exposicion <- function() {
    resumen <- leer(carpeta_exposicion, "resumen_dpa.csv", colClasses = c(codigo_dpa = "character"))
    provincias <- datos_provinciales(resumen)
    ranking <- function(datos, columna, titulo, eje, color, etiqueta) {
      incluir <- is.finite(datos[[columna]]) & datos[[columna]] > 0
      datos <- datos[incluir, ]
      datos <- datos[order(-datos[[columna]], datos$codigo_dpa), ]
      if (columna == "km_mit_alta" && nrow(datos) > 10L) {
        restantes <- seq.int(10L, nrow(datos))
        datos[10, columna] <- sum(datos[restantes, columna])
        datos$territorio[10] <- "Otras provincias"
        datos <- datos[1:10, ]
      }
      datos$valor <- datos[[columna]]
      datos$territorio <- rotulo(datos$territorio)
      orden <- c("Otras Provincias", rev(setdiff(datos$territorio, "Otras Provincias")))
      datos$territorio <- factor(datos$territorio, levels = orden)
      ggplot(datos, aes(valor, territorio)) +
        geom_col(fill = ifelse(datos$territorio == "Otras Provincias", "#687E8B", color), width = .64) +
        geom_text(aes(label = etiqueta(valor)), hjust = -.13, color = tinta, size = 3.2) +
        scale_x_continuous(expand = expansion(mult = c(0, .2)), labels = entero) +
        labs(title = titulo, x = eje, y = NULL) +
        tema + theme(panel.grid.major.y = element_blank())
    }
    ms <- ranking(provincias, "msp_fijos_en_alta", "Establecimientos fijos", "N.º de establecimientos", verde, entero)
    mi <- ranking(provincias, "km_mit_alta", "Red vial estatal", "Longitud en clase alta (km)", rojo, function(x) numero(x, accuracy = .01))
    ecu <- subset(resumen, nivel == "nacional")
    guardar("exposicion", ms + mi,
            "Servicios de salud y vías en clase alta",
            paste0(ecu$msp_fijos_en_alta, " establecimientos fijos · ", ecu$msp_moviles_en_alta,
                   " ubicaciones de unidades móviles · ", numero(ecu$km_mit_alta, accuracy = .01),
                   " km de red vial estatal"),
            "MAG 2024 · MSP y MIT 2026 · CONALI 2026. Se muestran todas las provincias con establecimientos fijos en clase alta.\nLa barra gris suma la longitud del resto de provincias con vías en esa clase. Las longitudes se redondean a 0,01 km.",
            alto = 6.25)
  }

  h0371_exposicion <- function() {
    ruta <- file.path(piloto, "ficha_msp_h0371", "h0371_exposicion_msp.gpkg")
    cuenca <- sf::st_read(ruta, "cuenca", quiet = TRUE)
    alta <- sf::st_read(ruta, "susceptibilidad_alta", quiet = TRUE)
    vias <- sf::st_read(ruta, "vias_estatales_alta", quiet = TRUE)
    salud <- sf::st_read(ruta, "establecimientos_msp_2026", quiet = TRUE)
    salud$clase <- ifelse(salud$en_clase_alta == 1L, "MSP en clase alta", "Otros puntos MSP")
    nombres <- c(`001176` = "24 de Mayo", `001155` = "Estero de la Plata")
    ms <- salud[salud$unicodigo %in% names(nombres), ]
    ms$nombre <- unname(nombres[ms$unicodigo])
    stopifnot(nrow(ms) == 2L)

    capas <- ggplot() +
      geom_sf(data = cuenca, fill = "#F8F7EE", color = limites, linewidth = .34) +
      geom_sf(data = alta, aes(fill = "Susceptibilidad alta"), color = NA) +
      geom_sf(data = vias, aes(color = "Tramo E491 en clase alta"), linewidth = .65) +
      geom_sf(data = salud, aes(color = clase), size = 1.6, alpha = .92) +
      scale_fill_manual(values = c("Susceptibilidad alta" = "#EAB391")) +
      scale_color_manual(values = c("Tramo E491 en clase alta" = rojo, "MSP en clase alta" = azul,
                                     "Otros puntos MSP" = "#687D89")) +
      guides(fill = guide_legend(order = 1), color = guide_legend(order = 2)) +
      labs(fill = NULL, color = NULL) + tema_mapa
    b <- sf::st_bbox(cuenca)
    general <- capas +
      geom_sf_label(data = ms, aes(label = nombre), nudge_x = 3500, nudge_y = 700, size = 3,
                    color = tinta, linewidth = .18) +
      coord_sf(xlim = b[c("xmin", "xmax")] + c(-1500, 6000),
               ylim = b[c("ymin", "ymax")] + c(-1500, 1500), expand = FALSE) +
      labs(title = "Cuenca preliminar H0371", subtitle = "Dos establecimientos en clase alta")
    sitio <- ms[ms$unicodigo == "001176", ]
    xy <- sf::st_coordinates(sitio)[1, ]
    detalle_ficha <- capas +
      geom_sf_label(data = sitio, aes(label = nombre), nudge_x = 2200, nudge_y = 600, size = 3,
                    color = tinta, linewidth = .18) +
      coord_sf(xlim = xy[1] + c(-4500, 5500), ylim = xy[2] + c(-3400, 3500), expand = FALSE) +
      labs(title = "Detalle de Montalvo", subtitle = "24 de Mayo y tramo de la E491")
    mapa_compuesto <- (general + detalle_ficha + plot_layout(guides = "collect")) &
      theme(legend.position = "bottom")
    guardar("h0371-exposicion", mapa_compuesto,
            "Accesos y establecimientos de salud en la cuenca H0371",
            "Susceptibilidad alta cartografiada y ampliación a escala local para planificar verificaciones",
            "Fuentes: MAG 2024 · MSP, julio 2026 · MIT 2026. Estero de la Plata requiere confirmar su coordenada con el Distrito 12D01.")
  }

  h0371_eventos <- function() {
    obs <- leer(piloto, "h0371_eventos_2026_diario.csv")
    obs$fecha <- as.Date(obs$fecha)
    obs$episodio <- factor(ifelse(format(obs$fecha, "%m") == "11", "Noviembre", "Diciembre"),
                           levels = c("Noviembre", "Diciembre"))
    niveles_obs <- ggplot(obs, aes(fecha, nivel_max_horario_obs_m)) +
      geom_line(color = azul, linewidth = .7) + geom_point(color = azul, size = 1.6) +
      facet_wrap(vars(episodio), scales = "free_x") +
      scale_x_date(date_breaks = "2 days", date_labels = "%d") +
      labs(y = "Nivel máximo (m)", x = NULL) + tema

    lluvia_obs <- ggplot(obs, aes(fecha, lluvia_chirps_cuenca_mm)) +
      geom_col(data = subset(obs, !is.na(lluvia_chirps_cuenca_mm)), fill = "#4B99AD", width = .72) +
      geom_point(data = subset(obs, is.na(lluvia_chirps_cuenca_mm)), aes(y = 0),
                 shape = 4, color = rojo, stroke = 1, size = 2) +
      facet_wrap(vars(episodio), scales = "free_x") +
      scale_x_date(date_breaks = "2 days", date_labels = "%d") +
      labs(y = "Lluvia estimada (mm)", x = "Día del mes") +
      tema + theme(strip.text = element_blank())
    guardar("h0371-eventos", niveles_obs / lluvia_obs,
            "Nivel del agua y lluvia en dos episodios de 2026",
            "San Pablo en Palmar (H0371) · 14–20 de noviembre y 3–9 de diciembre",
            "Fuentes: INAMHI, máximos diarios calculados con las horas disponibles · CHIRPS v3 sat preliminar, promedio sobre la cuenca. × indica un día sin dato CHIRPS.",
            alto = 5.8)
  }

  h0371_simulacion <- function() {
    sim <- leer(piloto, "h0371_simulacion_pentadas.csv")
    sim$inicio <- as.Date(sim$inicio)
    sim <- subset(sim, format(inicio, "%Y") == "2016" & is.finite(caudal_medio_m3_s))
    series <- list("Observado · INAMHI" = sim$caudal_medio_m3_s,
                   "Reservorio · lluvia de referencia" = sim$caudal_simulado_m3_s,
                   "Reservorio · lluvia +20%" = sim$caudal_lluvia_mas_20_pct_m3_s)
    curvas <- data.frame(inicio = rep(sim$inicio, length(series)),
                         caudal = unlist(series, use.names = FALSE),
                         serie = factor(rep(names(series), each = nrow(sim)), levels = names(series)))
    p_sim <- ggplot(curvas, aes(inicio, caudal, color = serie, linetype = serie)) +
      geom_line(linewidth = .78) + geom_point(size = 1.05) +
      scale_color_manual(values = c(tinta, azul, rojo)) +
      scale_linetype_manual(values = c("solid", "dashed", "longdash")) +
      scale_x_date(date_breaks = "1 month", date_labels = "%m/%Y") +
      labs(x = "Inicio de la pentada", y = "Caudal medio (m³/s)", color = NULL, linetype = NULL) + tema
    picos <- leer(piloto, "h0371_picos_pentadas_2016.csv")
    pico <- max(picos$caudal_m3_s[which(picos$serie == "simulado")])
    pico20 <- max(picos$caudal_m3_s[which(picos$serie == "lluvia_mas_20_pct")])
    guardar("h0371-simulacion", p_sim, "¿Cómo cambia el caudal con más lluvia?",
            paste0("H0371 · 2016 · Al aumentar 20% la lluvia, el pico simulado pasa de ",
                   numero(pico, accuracy = .1), " a ", numero(pico20, accuracy = .1), " m³/s"),
            "Ejercicio retrospectivo a escala de pentadas · Fuentes: INAMHI 2014–2016 y estimaciones CHIRPS v3.",
            alto = 5.2)
  }

  disponibles <- list(
    "referencias" = referencias,
    "hidrografia" = hidrografia,
    "osm-loja" = osm_loja,
    "clima" = clima,
    "cobertura-suelo" = cobertura_suelo,
    "susceptibilidad" = susceptibilidad,
    "exposicion" = exposicion,
    "h0371-exposicion" = h0371_exposicion,
    "h0371-eventos" = h0371_eventos,
    "h0371-simulacion" = h0371_simulacion
  )
  if (is.null(figuras)) figuras <- names(disponibles)
  if (!length(figuras)) return(names(disponibles))
  desconocidas <- setdiff(figuras, names(disponibles))
  if (length(desconocidas)) {
    stop("Figuras desconocidas: ", paste(desconocidas, collapse = ", "), call. = FALSE)
  }
  if (verificar_insumos) {
    registro <- utils::read.csv("data-raw/insumos-galeria.csv", fileEncoding = "UTF-8",
                                colClasses = "character")
    requeridos <- unique(registro[registro$figura %in% figuras, c("archivo", "md5")])
    existe <- file.exists(requeridos$archivo)
    huellas <- rep(NA_character_, nrow(requeridos))
    if (any(existe)) huellas[existe] <- tools::md5sum(requeridos$archivo[existe])
    distintos <- is.na(huellas) | is.na(requeridos$md5) | huellas != requeridos$md5
    if (any(distintos)) {
      motivo <- ifelse(existe[distintos], "Huella distinta para ", "Falta ")
      stop("Los insumos no coinciden con los de la galería publicada.\n",
           paste0(motivo, requeridos$archivo[distintos], collapse = "\n"), call. = FALSE)
    }
  }
  dir.create(salida, recursive = TRUE, showWarnings = FALSE)
  for (crear in disponibles[unique(figuras)]) crear()
  invisible(file.path(salida, paste0("README-", unique(figuras), ".png")))
}

if (sys.nframe() == 0L) {
  argumentos <- commandArgs(trailingOnly = TRUE)
  salida <- grep("^--salida=", argumentos, value = TRUE)
  figuras <- argumentos[!startsWith(argumentos, "--salida=") & argumentos != "--verificar-insumos"]
  if (length(salida) > 1L || any(salida == "--salida=")) {
    stop("Usa una carpeta con --salida=ruta.", call. = FALSE)
  }
  if (identical(figuras, "--listar")) {
    writeLines(figuras_tematicas(character()))
  } else {
    figuras_tematicas(
      if (length(figuras)) figuras,
      if (length(salida)) sub("^--salida=", "", salida) else "man/figures",
      verificar_insumos = "--verificar-insumos" %in% argumentos
    )
  }
}
