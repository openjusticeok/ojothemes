#' OPI Palettes
#'
#' A vector with hex-color codes that correspond to the extended color palette outlined in the OK Policy Data Visualization Style Guide.
#' \url{http://openjusticeok.github.io/styleguide/}
#'
#' @title OPI extended palette
#'
#' @description
#' All fourteen colours in the OK Policy Data Visualization Style Guide's
#' extended palette, in guide order. This is what the `scale_*_opi()` scales draw
#' from, so a plot with many levels still gets exact guide colours.
#' @name palette_opi_extended
#' @export
palette_opi_extended <- c(
  "#2f507f", # Dark Blue
  "#9fb8db", # Light Blue
  "#972421", # Red
  "#febd60", # Yellow
  "#7f7f7f", # Grey
  "#89a44c", # Green
  "#715990", # Purple
  "#4198af", # Turquoise
  "#dd8727", # Orange
  "#632623", # Maroon
  "#fec010", # Bright Yellow
  "#d09392", # Pink
  "#b9cd95", # Light Green
  "#a99bbc"  # Light Purple
)

#' @title OPI main palette
#'
#' @description
#' The five core colours of the extended palette: dark blue, light blue, red,
#' yellow and grey. Use these when a chart needs a handful of brand colours;
#' `palette_opi_extended` has the rest.
#' @name palette_opi_main
#' @export
palette_opi_main <- palette_opi_extended[1:5]

#' @title OPI blue
#' @name opi_blue
#' @export
# The single-colour constants below are palette entries rather than independent
# hex codes. They had each drifted a shade from the style guide (#2a5180 against
# #2f507f, #fdbc5f against #febd60), which is invisible until something compares
# them; deriving them means the guide is the only source of truth.
opi_blue <- palette_opi_extended[1]
#' @title OPI blue light
#' @name opi_blue_light
#' @export
opi_blue_light <- colorspace::lighten(opi_blue, amount = 0.95)
#' @title OPI Blue palette
#' @name opi_blue_palette
#'
#' @param n The number of colors to return
#'
#' @export
opi_blue_palette <- colorRampPalette(c(opi_blue_light, opi_blue))

#' @title OPI Red
#' @name opi_red
#' @export
opi_red <- palette_opi_extended[3]
#' @title OPI Red light
#' @name opi_red_light
#' @export
opi_red_light <- colorspace::lighten(opi_red, amount = 0.95)
#' @title OPI Red palette
#' @name opi_red_palette
#'
#' @param n The number of colors to return
#'
#' @export
opi_red_palette <- colorRampPalette(c(opi_red_light, opi_red))

#' @title OPI Gray
#'
#' @description
#' The body-text gray from the OK Policy style guide. This is not
#' `palette_opi_main`'s grey (#7f7f7f), which is a chart mark colour; this one is
#' for type: table body cells, column labels, source notes and subtitles.
#'
#' @name opi_gray
#' @export
opi_gray <- "#595959"

#' @title OPI yellow
#' @name opi_yellow
#' @export
opi_yellow <- palette_opi_extended[4]
#' @title OPI yellow light
#' @name opi_yellow_light
#' @export
opi_yellow_light <- colorspace::lighten(opi_yellow, amount = 0.99)
#' @title OPI Yellow palette
#' @name opi_yellow_palette
#'
#' @param n The number of colors to return
#'
#' @export
opi_yellow_palette <- colorRampPalette(c(opi_yellow_light, opi_yellow))