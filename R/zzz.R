.onLoad <- function(libname, pkgname) {

  # Fonts are vendored in inst/fonts/, so loading the namespace never touches
  # the network. systemfonts is the registry ragg and svglite resolve families
  # through, covering ggplot2::ggsave() and knitr (dev = "ragg_png"). Base
  # cairo/pdf devices do not consult that registry, so they fall back to a system
  # sans unless the OS happens to provide Source Sans 3. gt is covered by
  # neither: its tables resolve fonts in browser CSS, not in R's graphics
  # registry.
  font_dir <- system.file("fonts", package = pkgname)
  if (!nzchar(font_dir)) return(invisible())

  # The OPI-prefixed names are registered first and are what the themes ask for:
  # they cannot be shadowed by an installed family, so both platforms render these
  # exact bytes. The canonical names are a compatibility courtesy -- registered
  # only where the OS does not already provide them, which is all systemfonts
  # permits (it refuses to replace a system family).
  families <- ss3_registered_families()
  for (family in names(families)) {
    register_ss3_family(family, families[[family]], font_dir)
    register_ss3_family(ss3_compat_family(family), families[[family]], font_dir)
  }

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
