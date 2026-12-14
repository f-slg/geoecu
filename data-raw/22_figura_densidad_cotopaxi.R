# Desde la raíz de geoecu, con geoecu >= 0.4.2 y pobecu >= 0.4.0.
# Rscript data-raw/22_figura_densidad_cotopaxi.R
library(ggplot2)

mapa <- pobecu::pob_mapa("canton", provincia = "Cotopaxi", anio = 2026,
                         resolucion = "alta", crs = 32717)
tabla <- sf::st_drop_geometry(mapa)
tabla$codigo <- substr(tabla$dpa_canton, 3, 4)
stopifnot(nrow(tabla) == 7L, all(is.finite(tabla$densidad)),
          all(abs(tabla$densidad - tabla$poblacion / tabla$area_km2) < 1e-8))
mapa$codigo <- tabla$codigo
etiquetas <- sf::st_point_on_surface(sf::st_geometry(mapa))
etiquetas <- sf::st_sf(codigo = mapa$codigo, geometry = etiquetas)
tabla$etiqueta <- reorder(paste(tabla$codigo, tabla$canton), tabla$densidad)
rango <- range(tabla$densidad)

for (idioma in c("es", "en")) {
  esp <- idioma == "es"
  decimal <- if (esp) "," else "."
  tabla$valor <- formatC(tabla$densidad, format = "f", digits = 1,
                         decimal.mark = decimal)
  mapa_grafico <- ggplot(mapa) +
    geom_sf(aes(fill = densidad), colour = "#FFFFFF", linewidth = 0.45) +
    geom_sf_label(data = etiquetas, aes(label = codigo), size = 3.2,
                  fill = "#FFFFFF", colour = "#142C41", linewidth = 0.15) +
    scale_fill_viridis_c(option = "D", direction = -1, limits = rango,
                         begin = 0.12, end = 0.88, guide = "none") +
    coord_sf(datum = NA) +
    labs(subtitle = if (esp) "Cantones y códigos DPA" else "Cantons and DPA codes") +
    theme_void(base_size = 12) +
    theme(plot.subtitle = element_text(colour = "#364E62", margin = margin(b = 8)),
          plot.margin = margin(4, 15, 8, 8))

  barras <- ggplot(tabla, aes(densidad, etiqueta)) +
    geom_col(aes(fill = densidad), width = 0.62) +
    geom_text(aes(label = valor), hjust = -0.17, colour = "#142C41", size = 3.8) +
    scale_fill_viridis_c(option = "D", direction = -1, limits = rango,
                         begin = 0.12, end = 0.88, guide = "none") +
    scale_x_continuous(limits = c(0, rango[2] * 1.23),
                       expand = expansion(mult = c(0, 0))) +
    labs(x = if (esp) "Habitantes por km²" else "Residents per km²", y = NULL,
         subtitle = if (esp) "Densidad por cantón" else "Density by canton") +
    theme_minimal(base_size = 12) +
    theme(panel.grid.major.y = element_blank(), panel.grid.minor = element_blank(),
          axis.text = element_text(colour = "#142C41"),
          plot.subtitle = element_text(colour = "#364E62"),
          plot.margin = margin(4, 14, 8, 4))

  figura <- patchwork::wrap_plots(mapa_grafico, barras, widths = c(1.05, 1.35)) +
    patchwork::plot_annotation(
      title = if (esp) "Densidad poblacional en Cotopaxi, 2026"
              else "Population density in Cotopaxi, 2026",
      subtitle = if (esp) "Proyección oficial del INEC sobre siete unidades cantonales"
                 else "Official INEC projection across seven canton units",
      caption = if (esp) paste("INEC, Revisión 2024 · CONALI, 17 de julio de 2026.",
                               "Superficie de referencia de geoecu, resolución alta.")
                else paste("INEC, 2024 Revision · CONALI, 17 July 2026.",
                           "High-resolution reference areas from geoecu."),
      theme = theme(plot.background = element_rect(fill = "white", colour = NA),
                    plot.title = element_text(size = 22, face = "bold", colour = "#142C41"),
                    plot.subtitle = element_text(size = 13, colour = "#364E62",
                                                 margin = margin(t = 4, b = 14)),
                    plot.caption = element_text(size = 10, colour = "#364E62", hjust = 0,
                                                margin = margin(t = 9)),
                    plot.margin = margin(18, 22, 16, 22)))
  sufijo <- if (esp) "" else "-en"
  ggsave(file.path("man", "figures", paste0("README-densidad-cotopaxi", sufijo, ".png")),
         figura, width = 11, height = 6.4, dpi = 160, bg = "white")
}
