# Genera las tablas DPA del piloto H0371 y de las unidades MAE nivel 5.
# Ejecutar desde la raíz del repositorio con el paquete de desarrollo cargable.
# Rscript data-raw/16_cruce_dpa.R

pkgload::load_all(".", quiet = TRUE)
carpeta <- "data-raw/build"
piloto <- file.path(carpeta, "piloto-h0371")
h0371 <- sf::st_read(file.path(piloto, "h0371_cuenca_preliminar.gpkg"),
                     layer = "cuenca", quiet = TRUE)
cruce <- geoecu_cruzar_cuencas(h0371, "estacion")
utils::write.csv(cruce, file.path(piloto, "h0371_cruce_dpa.csv"), row.names = FALSE)

archivo <- "data-raw/insumos/cuencas_mae_n5.geojson"
mae <- geoecu_leer("cuencas_mae_n5", archivo = if (file.exists(archivo)) archivo)
# El código Pfafstetter agrupa algunos polígonos. El FID distingue los registros.
cruce <- geoecu_cruzar_cuencas(mae, "FID")
cruce$codigo_pfafstetter <- mae$codigo_pfafstetter[match(cruce$id_cuenca, mae$FID)]
cruce <- cruce[c("id_cuenca", "codigo_pfafstetter", setdiff(names(cruce),
                                                           c("id_cuenca", "codigo_pfafstetter")))]
utils::write.csv(cruce, file.path(carpeta, "cuencas_mae_n5_cruce_dpa.csv"), row.names = FALSE)
print(table(cruce$nivel))
