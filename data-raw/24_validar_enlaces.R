# Con el sitio ya generado, revisar rutas y anclas sin consultar servicios externos.
validar_pagina <- function(archivo) {
  pagina <- xml2::read_html(archivo)
  enlaces <- xml2::xml_find_all(pagina, "//a[@href]/@href | //img[@src]/@src")
  rutas <- unique(xml2::xml_text(enlaces))
  for (ruta in rutas[!grepl("^([[:alpha:]]+:|/)", rutas)]) {
    destino <- utils::URLdecode(sub("[?#].*$", "", ruta))
    local <- if (nzchar(destino)) file.path(dirname(archivo), destino) else archivo
    if (!file.exists(local)) stop("Enlace sin archivo en ", archivo, " -> ", ruta)
    if (!grepl("#.", ruta, fixed = FALSE)) next
    ancla <- utils::URLdecode(sub("^[^#]*#", "", ruta))
    doc <- if (local == archivo) pagina else xml2::read_html(local)
    ids <- xml2::xml_attr(xml2::xml_find_all(doc, "//*[@id]"), "id")
    if (!ancla %in% ids) stop("Ancla sin destino en ", archivo, " -> ", ruta)
  }
  message(archivo, " · enlaces internos verificados")
}
for (archivo in c("index.html", "README.en.html")) {
  validar_pagina(file.path("docs", archivo))
}
