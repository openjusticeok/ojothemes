.onLoad <- function(libname, pkgname) {

  # Fonts are vendored in inst/fonts/, so loading the namespace never touches
  # the network. systemfonts is the registry ragg and svglite resolve families
  # through, covering ggplot2::ggsave() and knitr (dev = "ragg_png"). Base
  # cairo/pdf devices do not consult that registry, so they fall back to a system
  # sans unless the OS happens to provide Source Sans 3. gt is covered by
  # neither: its tables resolve fonts in browser CSS, not in R's graphics
  # registry.
  faces <- c(regular = "SourceSans3-Regular.ttf",
             bold = "SourceSans3-Bold.ttf",
             italic = "SourceSans3-Italic.ttf",
             bolditalic = "SourceSans3-BoldItalic.ttf")
  # The vendored Semibold faces stay unregistered: register_font() gives a
  # weight slot, not a weight axis, and nothing in the theme asks for 600 yet.

  font_dir <- system.file("fonts", package = pkgname)
  paths <- lapply(faces, function(f) file.path(font_dir, f))
  if (!nzchar(font_dir) || !all(file.exists(unlist(paths)))) return(invisible())

  tryCatch(
    systemfonts::register_font(name = "Source Sans 3",
                               plain = paths$regular,
                               bold = paths$bold,
                               italic = paths$italic,
                               bolditalic = paths$bolditalic),
    error = function(e) {
      # register_font() refuses to shadow an existing family. Benign when the
      # OS already provides Source Sans 3, so only complain when it is absent.
      if (!"Source Sans 3" %in% systemfonts::system_fonts()$family) {
        warning("ojothemes: could not register Source Sans 3 (",
                conditionMessage(e),
                "); plots will fall back to the default sans.",
                call. = FALSE)
      }
    }
  )

  invisible()
}

.onAttach <- function(libname, pkgname) {

  # set os options
  if (.Platform$OS.type == "windows") {
    packageStartupMessage("Setting Windows options...")
    grDevices::windows.options(width = 8.33333333333333,
                               height = 5.55555555555556)
    grDevices::windowsFonts(FontAwesome = grDevices::windowsFont("FontAwesome"))
  } else {
    packageStartupMessage("Setting Mac/Linux options...")
    grDevices::quartz.options(width = 8.33333333333333,
                              height = 5.55555555555556,
                              dpi = 72)
  }

}
