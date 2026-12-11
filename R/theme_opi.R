#' Subtitle text for OPI plots
#'
#' @description
#' The subtitle style the OPI theme uses: italic semibold. The semibold faces are
#' registered under their own family ("Source Sans 3 SemiBold") because
#' `systemfonts::register_font()` has one weight slot per family, so a 600 face
#' cannot live inside "Source Sans 3" without displacing the 400/700 pair. For
#' any other family the weight falls back to the regular face and only the italic
#' is applied.
#'
#' @param base_family The family the plot is set in. Only "Source Sans 3" has a
#'   registered semibold family to switch to.
#' @param ... Further arguments passed to [ggplot2::element_text()].
#'
#' @return A [ggplot2::element_text()] object.
#' @examples
#' \dontrun{
#' ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
#'   ggplot2::geom_point() +
#'   ggplot2::labs(subtitle = "Semibold italic") +
#'   ggplot2::theme(plot.subtitle = opi_subhead_text())
#' }
#' @export
opi_subhead_text <- function(base_family = "Source Sans 3", ...) {
  family <- if (identical(base_family, "Source Sans 3")) {
    "Source Sans 3 SemiBold"
  } else {
    base_family
  }

  ggplot2::element_text(family = family, face = "italic", ...)
}

#' A [ggplot2] theme formatted in the Oklahoma Policy Institute style
#'
#' \code{theme_opi_base} provides a [ggplot2] theme formatted according to the
#' Oklahoma Policy Institute style guide for web, with sensible defaults. It also
#' carries the OPI palettes and geom defaults, which in ggplot2 4.0 live in the
#' theme rather than in global state.
#'
#' @md
#' @param base_family The font family to use; Source Sans 3 is the default.
#' @param base_size The base font size to use; 16 is the default.
#' @param base_line_size The base line size to use; 0.5 is the default.
#' @param base_rect_size The base rect size to use; 0.5 is the default.
#' @export
theme_opi_base <- function(base_size = 16,
                            base_family = "Source Sans 3",
                            base_line_size = 0.5,
                            base_rect_size = 0.5) {

  ggplot2::theme(
    line = ggplot2::element_line(colour = opi_gray,
                                 linewidth = base_line_size,
                                 linetype = 1L,
                                 lineend = "butt"),
    rect = ggplot2::element_rect(fill = "#FFFFFF",
                                 colour = NA,
                                 linewidth = base_rect_size,
                                 linetype = 1L),
    text = ggplot2::element_text(family = base_family,
                                 face = "plain",
                                 colour = opi_gray,
                                 size = base_size,
                                 angle = 0,
                                 lineheight = 0.9,
                                 margin = ggplot2::margin(),
                                 debug = FALSE),
    panel.background = ggplot2::element_blank(),
    # white page, no outline around it
    plot.background = ggplot2::element_rect(fill = "#FFFFFF", colour = NA),
    legend.background = ggplot2::element_rect(fill = "transparent", colour = NA),
    legend.key = ggplot2::element_rect(fill = "transparent", colour = NA),
    legend.key.spacing.x = ggplot2::unit(12L, "pt"),
    legend.position = "top",
    panel.border = ggplot2::element_blank(),
    panel.grid.major.x = ggplot2::element_blank(),
    panel.grid.minor.x = ggplot2::element_blank(),
    panel.grid.major.y = ggplot2::element_line(linewidth = 0.5, color = "#cccccc"),
    panel.grid.minor.y = ggplot2::element_blank(),
    panel.spacing = grid::unit(6, "pt"),
    plot.title = ggplot2::element_text(
      size = ggplot2::rel(2),
      face = "bold",
      hjust = 0,
      color = opi_red,
      lineheight = 0.7,
      margin = ggplot2::margin(0, 0, 6, 0, "pt")
    ),
    plot.title.position = "plot",
    plot.subtitle = opi_subhead_text(
      base_family,
      size = ggplot2::rel(1.66),
      colour = opi_gray,
      hjust = 0,
      lineheight = 0.7,
      margin = ggplot2::margin(0, 0, 18, 0, "pt")
    ),
    plot.caption.position = "plot",
    plot.caption = ggplot2::element_text(
      size = ggplot2::rel(1.2),
      lineheight = 0.75,
      face = "plain",
      hjust = 0,
      margin = ggplot2::margin(18, 0, 0, 0, "pt")
    ),
    legend.title = ggplot2::element_blank(),
    legend.justification = "left",
    legend.text = ggplot2::element_text(size = ggplot2::rel(1.16)),
    legend.margin = ggplot2::margin(0, 0, 0, 0),
    axis.title = ggplot2::element_text(
      size = ggplot2::rel(1.16),
      face = "plain",
      hjust = 0.5,
    ),
    axis.title.y = ggplot2::element_text(
      angle = 90,
      margin = ggplot2::margin(0, 12, 0, 0, "pt")
    ),
    axis.text = ggplot2::element_text(
      size = ggplot2::rel(1.16),
      hjust = 0.5
    ),
    axis.line.x.bottom = ggplot2::element_line(
      color = opi_gray,
    ),
    axis.ticks = ggplot2::element_line(
      color = opi_gray,
    ),
    axis.ticks.y = ggplot2::element_blank(),
    strip.background = ggplot2::element_blank(),
    strip.text = ggplot2::element_text(face = "bold"),

    # ggplot2 4.0 reads both the palettes and the geom defaults out of the theme,
    # so an OPI plot needs no global state: `+ theme_opi()` makes the scales draw
    # from the guide palette and the marks take OPI colours, and nothing has to
    # be left behind in options() or in ggplot2's geom prototypes.
    palette.colour.discrete = palette_opi_extended,
    palette.fill.discrete = palette_opi_extended,
    # A continuous palette is a vector to interpolate between, not one of the
    # colorRampPalette(n) functions `opi_*_palette` holds.
    palette.colour.continuous = c(opi_blue_light, opi_blue),
    palette.fill.continuous = c(opi_blue_light, opi_blue),

    # Geom defaults. The root element carries the semantic tokens only. Setting
    # `colour` or `fill` here would override every geom's own ink/paper/accent
    # mixing, and the catalog then needs an override per geom to undo it -- blue
    # type, blue label boxes, blue outlines on polygons and reference lines, a blue
    # median line inside a blue box. With the tokens left alone, text and labels
    # take ink on paper, rects keep ggplot2's `colour %||% NA`, and structural
    # marks (hline, vline, abline, errorbar, rug, crossbar) stay neutral gray.
    geom = ggplot2::element_geom(
      family = base_family,
      ink = opi_gray,
      paper = "#FFFFFF",
      accent = opi_blue,
      # geoms that have a linewidth aesthetic (paths, segments, smooths) inherit
      # the theme's line weight; the base default matches ggplot2's own 0.5
      linewidth = base_line_size
    ),
    # The primary single-series data marks opt in to OPI blue instead. Each element
    # lands on a whole ggproto family: geom.bar carries col and histogram,
    # geom.path carries line, step, freqpoly, contour and quantile, geom.area
    # carries density, geom.point carries jitter and count. GeomColOPI needs no
    # entry -- its own default_aes resolves `fill %||% accent`.
    geom.bar = ggplot2::element_geom(fill = opi_blue),
    geom.point = ggplot2::element_geom(colour = opi_blue),
    geom.path = ggplot2::element_geom(colour = opi_blue),
    geom.area = ggplot2::element_geom(fill = opi_blue),
    geom.violin = ggplot2::element_geom(fill = opi_blue),
    # a filled box, but a tint rather than the full blue; `colour` is explicit
    # because the median line and the box edge are drawn in it, and the ink/paper
    # mix ggplot2 would use there is lighter than opi_gray
    geom.boxplot = ggplot2::element_geom(fill = opi_blue_light, colour = opi_gray),

    complete = TRUE
  )
}

#' A [ggplot2] theme formatted in the Oklahoma Policy Institute style
#'
#' \code{theme_opi} provides a [ggplot2] theme formatted according to the
#' Oklahoma Policy Institute style guide for web, with sensible defaults. The
#' OPI palettes and geom defaults live in the theme itself, so adding it to a
#' plot is enough to get guide colours from the default scales and OPI blue from
#' an uncoloured [ggplot2::geom_point()] or [ggplot2::geom_line()]. It returns a
#' plain [ggplot2::theme()] object: `theme_opi()$plot.subtitle` reads normally and
#' [ggplot2::theme()] additions layer on top. [scale_color_opi()] and
#' [scale_fill_opi()] remain available when a plot needs the palette on one
#' aesthetic only.
#'
#' @md
#' @param base_family The font family to use; Source Sans 3 is the default.
#' @param base_size The base font size to use; 14 is the default.
#' @param base_line_size The base line size to use; 0.5 is the default.
#' @param base_rect_size The base rect size to use; 0.5 is the default.
#' @export
theme_opi <- function(base_size = 14,
                       base_family = "Source Sans 3",
                       base_line_size = 0.5,
                       base_rect_size = 0.5) {

  # The palettes and geom defaults are part of the theme in ggplot2 4.0, so this
  # is the base theme and no longer a wrapper that smuggles scales alongside it.
  theme_opi_base(base_size = base_size,
                 base_family = base_family,
                 base_line_size = base_line_size,
                 base_rect_size = base_rect_size)
}
