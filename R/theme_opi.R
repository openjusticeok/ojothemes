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
#' \code{theme_opi} provides a [ggplot2] theme formatted according to the
#' Oklahoma Policy Institute style guide for web, with sensible defaults.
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

    complete = TRUE
  )
}

#' A [ggplot2] theme formatted in the Oklahoma Policy Institute style
#'
#' \code{theme_opi} provides a [ggplot2] theme formatted according to the
#' Oklahoma Policy Institute style guide for web, with sensible defaults,
#' and also inclusdes the OPI fill and color scales.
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

  theme_opi_base <- theme_opi_base(base_size = base_size,
                                     base_family = base_family,
                                     base_line_size = base_line_size,
                                     base_rect_size = base_rect_size)

  # Set scales to use opi palettes
  scale_color_opi <- ojothemes::scale_color_opi()
  scale_fill_opi <- ojothemes::scale_fill_opi()

  # Wrap everything together so that the scales are also applied w/ the theme.
  # The class is what lets `theme_opi()$plot.subtitle` reach the theme's own
  # elements while `+` still treats the object as the list of things to add.
  structure(
    list(
      theme_opi_base,
      scale_color_opi,
      scale_fill_opi
    ),
    class = c("theme_opi", "list")
  )

}

#' @method $ theme_opi
#' @export
`$.theme_opi` <- function(x, name) {
  # theme_opi() hands back a list so `+ theme_opi()` applies the theme and both
  # scales at once. Reading through `$` falls back to the theme object, so the
  # elements stay inspectable by name.
  named <- names(x)
  if (!is.null(named) && name %in% named) return(.subset2(x, name))

  x[[1]][[name]]
}
