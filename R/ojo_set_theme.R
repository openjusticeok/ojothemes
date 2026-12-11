#' Use Oklahoma Policy Institute [ggplot2] themes
#'
#' \code{ojo_set_theme} sets the [ggplot2] theme formatted according to the
#' Oklahoma Policy Institute style guide for the rest of the session. It writes
#' no global geom defaults and no global scale options: everything a plot needs
#' lives in the theme object, so there is no state to restore beyond the theme
#' itself.
#'
#' @param theme The theme you wish to use. Currently only "opi" is available.
#' @param base_size The base font size in points. All fonts are relative to this
#'   value, and the default is [theme_opi()]'s -- one figure scale shared by every
#'   entry point, so a session theme, an explicit `+ theme_opi()` and a `gt_opi()`
#'   table agree.
#' @param base_line_size The base line size for the theme. All line sizes are
#' relative to this value.
#' @param base_rect_size The base rect size for the theme. All rect sizes are
#' relative to this value.
#' @param scale Unused. Retained for backwards compatibility.
#'
#' @return Invisibly, the theme that was in place before the call, so a script or
#' a test can put the session back: `old <- ojo_set_theme();
#' on.exit(ggplot2::set_theme(old))`.
#'
#' @md
#' @export
ojo_set_theme <- function(theme = "opi",
                          base_size = opi_base_size,
                          base_line_size = 0.5,
                          base_rect_size = 0.5,
                          scale = "continuous") {

  rlang::arg_match(theme, "opi")

  # set_theme() hands back what it replaced, which is the whole of what this
  # helper needs to undo -- there is no geom or scale state to unwind.
  ggplot2::set_theme(
    theme_opi(base_size = base_size,
              base_family = ss3_graphics_family,
              base_line_size = base_line_size,
              base_rect_size = base_rect_size)
  )
}
