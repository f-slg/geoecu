# Simulación exploratoria por pentadas. Ajuste en 2015 y evaluación en 2016.
# Ejecutar después de data-raw/09_lluvia_h0371.R, desde la raíz de geoecu.
# Rscript data-raw/10_simular_h0371.R

carpeta <- "data-raw/build/piloto-h0371"
x <- utils::read.csv(file.path(carpeta, "h0371_lluvia_caudal_pentadas.csv"),
                    colClasses = c(inicio = "Date", fin = "Date"))
cuenca <- sf::st_read(file.path(carpeta, "h0371_cuenca_preliminar.gpkg"),
                     layer = "cuenca", quiet = TRUE)
factor_q <- cuenca$area_hydrosheds_km2 / 86.4
corte <- as.Date("2016-01-01")
lluvia <- x$precipitacion_chirps_mm
obs <- x$caudal_medio_m3_s
ajuste <- x$inicio >= as.Date("2015-02-01") & x$inicio < corte & is.finite(obs)
validacion <- x$inicio >= corte
stopifnot(sum(ajuste) > 12L, sum(validacion & is.finite(obs)) > 12L,
          all(is.finite(lluvia)), all(x$dias > 0L),
          all(x$inicio[-1L] == x$fin[-nrow(x)] + 1L))

simular <- function(par, precipitacion, dias, factor) {
  # Exceso de precipitación por día equivalente. El reservorio lineal
  # suaviza el exceso. La salida agrega una base empírica constante.
  aporte <- par[["fraccion"]] * pmax(precipitacion / dias - par[["umbral_mm_dia"]], 0)
  retencion <- par[["retencion_diaria"]]
  estado <- 0
  caudal <- numeric(length(dias))
  for (i in seq_along(dias)) {
    pesos <- retencion ^ seq_len(dias[i])
    trayectoria <- aporte[i] + (estado - aporte[i]) * pesos
    estado <- trayectoria[dias[i]]
    caudal[i] <- factor * (par[["base_mm_dia"]] + mean(trayectoria))
  }
  caudal
}

perdida <- function(par) {
  simulado <- simular(par, lluvia, x$dias, factor_q)
  mean((simulado[ajuste] - obs[ajuste]) ^ 2)
}
inicial <- c(fraccion = .4, retencion_diaria = .75, umbral_mm_dia = 2, base_mm_dia = .2)
minimo <- c(0, .001, 0, 0)
amplitud <- c(1, .995, 25, 10) - minimo
a_parametros <- function(z) setNames(minimo + amplitud * stats::plogis(z), names(inicial))
resultado <- stats::optim(stats::qlogis((inicial - minimo) / amplitud),
                          function(z) perdida(a_parametros(z)), method = "Nelder-Mead",
                          control = list(maxit = 3000, reltol = 1e-9))
parametros <- a_parametros(resultado$par)
stopifnot(resultado$convergence == 0L, all(is.finite(parametros)))

x$caudal_simulado_m3_s <- simular(parametros, lluvia, x$dias, factor_q)
# El aumento se aplica desde enero de 2016. Los dos escenarios comparten
# el historial anterior y la misma parametrización.
x$caudal_lluvia_mas_20_pct_m3_s <- simular(
  parametros, ifelse(validacion, lluvia * 1.20, lluvia), x$dias, factor_q
)
x$caudal_persistencia_m3_s <- c(NA, head(obs, -1L))
x$periodo_evaluacion <- ifelse(validacion, "evaluacion", ifelse(ajuste, "ajuste", "arranque"))
comparables <- validacion & is.finite(obs) & is.finite(x$caudal_persistencia_m3_s)
medir <- function(nombre, sim) {
  observado <- obs[comparables]
  error <- sim[comparables] - observado
  data.frame(modelo = nombre, pentadas = sum(comparables), rmse_m3_s = sqrt(mean(error^2)),
             mae_m3_s = mean(abs(error)), sesgo_m3_s = mean(error),
             nse = 1 - sum(error^2) / sum((observado - mean(observado))^2))
}
metricas <- rbind(medir("Reservorio", x$caudal_simulado_m3_s),
                 medir("Persistencia", x$caudal_persistencia_m3_s))
utils::write.csv(metricas, file.path(carpeta, "h0371_validacion_2016.csv"), row.names = FALSE)
utils::write.csv(x, file.path(carpeta, "h0371_simulacion_pentadas.csv"), row.names = FALSE, na = "")
utils::write.csv(as.data.frame(t(parametros)), file.path(carpeta, "h0371_parametros.csv"),
                 row.names = FALSE)
print(metricas, row.names = FALSE)

z <- x[comparables, ]
pico <- function(v) data.frame(inicio = z$inicio[which.max(v)], caudal_m3_s = max(v))
picos <- rbind(pico(z$caudal_medio_m3_s), pico(z$caudal_simulado_m3_s),
               pico(z$caudal_lluvia_mas_20_pct_m3_s))
picos$serie <- c("INAMHI publicado", "simulado", "lluvia_mas_20_pct")
utils::write.csv(picos, file.path(carpeta, "h0371_picos_pentadas_2016.csv"), row.names = FALSE)
print(picos, row.names = FALSE)

grDevices::png(file.path(carpeta, "h0371_simulacion_2016.png"),
               width = 1500, height = 1100, res = 130)
graphics::par(mfrow = c(2, 1), mar = c(3.6, 5, 2.4, 1.1),
              oma = c(1, 0, 2.3, 0), family = "sans")
meses <- seq(as.Date("2016-01-01"), as.Date("2016-05-01"), by = "month")
eje_meses <- function() {
  graphics::axis(1, at = as.numeric(meses), labels = c("ene", "feb", "mar", "abr", "may"))
}
graphics::plot(z$inicio, z$precipitacion_chirps_mm, type = "h", lwd = 4,
               col = "#187975", xaxt = "n", xlab = "", ylab = "Lluvia (mm por pentada)",
               ylim = c(0, max(z$precipitacion_chirps_mm) * 1.08))
eje_meses()
graphics::plot(z$inicio, z$caudal_medio_m3_s, type = "o", pch = 16, cex = .6, lwd = 2,
               col = "#202B34", xaxt = "n", xlab = "", ylab = "Caudal medio (m³/s)",
               ylim = range(0, z$caudal_medio_m3_s, z$caudal_simulado_m3_s,
                            z$caudal_lluvia_mas_20_pct_m3_s))
eje_meses()
graphics::lines(z$inicio, z$caudal_simulado_m3_s, col = "#166798", lwd = 2)
graphics::lines(z$inicio, z$caudal_lluvia_mas_20_pct_m3_s, col = "#B65E18", lwd = 2, lty = 2)
graphics::legend("bottomleft", c("INAMHI publicado", "Simulado", "Simulado con +20 % de lluvia"),
                 col = c("#202B34", "#166798", "#B65E18"), lwd = 2, lty = c(1, 1, 2),
                 bty = "n", cex = .85)
graphics::mtext("San Pablo en Palmar (H0371) · Enero a mayo de 2016",
                side = 3, line = .4, outer = TRUE, font = 2, cex = 1.18)
grDevices::dev.off()
