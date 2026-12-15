# Ejecutar desde la raíz con los GeoPackages de ambas resoluciones en caché.
# Comprobar la sintaxis de todos los bloques y ejecutar los que no requieren
# instalar paquetes, descargar fuentes externas o escribir archivos del usuario.
validar_portada <- function(archivo) {
  texto <- readLines(archivo, encoding = "UTF-8")
  entorno <- new.env(parent = globalenv())
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  for (i in grep("^```r$", texto)) {
    fin <- min(which(seq_along(texto) > i & texto == "```"))
    codigo <- texto[seq.int(i + 1, fin - 1)]
    expr <- parse(text = codigo)
    externo <- "install[.]packages|install_github|cuencas_mae_n5.*provincia|st_read[(]|ruta/al/|path/to/"
    if (any(grepl(externo, codigo))) next
    message(archivo, " · línea ", i)
    eval(expr, envir = entorno)
  }
  tasas <- entorno$tasas
  stopifnot(nrow(entorno$loja) == 16L, entorno$victoria$dpa_parroq == "050455",
            nrow(tasas) == 1L, tasas$dpa_canton == "0802", tasas$casos == 25,
            tasas$poblacion == 52040, round(tasas$tasa, 2) == 48.04)
}
for (archivo in c("README.md", "README.en.md")) validar_portada(archivo)
