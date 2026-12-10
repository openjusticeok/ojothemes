.onLoad <- function(libname, pkgname) {

  # Fonts are vendored in inst/fonts/, so loading the namespace never touches
  # the network. sysfonts is what showtext draws with, covering grDevices'
  # cairo/pdf devices and ggsave()'s default PNG.
  faces <- c(regular = "SourceSans3-Regular.ttf",
             bold = "SourceSans3-Bold.ttf",
             italic = "SourceSans3-Italic.ttf",
             bolditalic = "SourceSans3-BoldItalic.ttf")

  font_dir <- system.file("fonts", package = pkgname)
  paths <- lapply(faces, function(f) file.path(font_dir, f))
  if (!nzchar(font_dir) || !all(file.exists(unlist(paths)))) return(invisible())

  tryCatch({
    # Guarded because pkgload::load_all() re-runs this in a single session
    if (!"Source Sans 3" %in% sysfonts::font_families()) {
      do.call(sysfonts::font_add, c(list(family = "Source Sans 3"), paths))
    }
    showtext::showtext_auto()
  }, error = function(e) {
    packageStartupMessage("ojothemes: could not register Source Sans 3 (",
                          conditionMessage(e),
                          "); plots will fall back to the default sans.")
  })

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
