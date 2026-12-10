#' OKPI Palettes
#'
#' A vector with hex-color codes that correspond to the extended color palette outlined in the OK Policy Data Visualization Style Guide.
#' \url{http://openjusticeok.github.io/styleguide/}
#'
#' @title OKPI main palette
#' @name palette_okpi_main
#' @export
palette_okpi_main <- c(
  "#2f507f", # Dark Blue
  "#9fB8db", # Light Blue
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
  "#a99bbc" # Light Purple
)

#' @title OKPI blue
#' @name okpi_blue
#' @export
okpi_blue <- "#2a5180"
#' @title OKPI blue light
#' @name okpi_blue_light
#' @export
okpi_blue_light <- colorspace::lighten(okpi_blue, amount = 0.95)
#' @title OKPI Blue palette
#' @name okpi_blue_palette
#'
#' @param n The number of colors to return
#'
#' @export
okpi_blue_palette <- colorRampPalette(c(okpi_blue_light, okpi_blue))

#' @title OKPI Red
#' @name okpi_red
#' @export
okpi_red <- "#982422"
#' @title OKPI Red light
#' @name okpi_red_light
#' @export
okpi_red_light <- colorspace::lighten(okpi_red, amount = 0.95)
#' @title OKPI Red palette
#' @name okpi_red_palette
#'
#' @param n The number of colors to return
#'
#' @export
okpi_red_palette <- colorRampPalette(c(okpi_red_light, okpi_red))

#' @title OKPI yellow
#' @name okpi_yellow
#' @export
okpi_yellow <- "#fdbc5f"
#' @title OKPI yellow light
#' @name okpi_yellow_light
#' @export
okpi_yellow_light <- colorspace::lighten(okpi_yellow, amount = 0.99)
#' @title OKPI Yellow palette
#' @name okpi_yellow_palette
#'
#' @param n The number of colors to return
#'
#' @export
okpi_yellow_palette <- colorRampPalette(c(okpi_yellow_light, okpi_yellow))

#' @title TOK main palette
#' @name palette_tok_main
#' @export
palette_tok_main <- c(
  "#407fc1", # Blue
  "#ec2a28", # Red
  "#febf66", # Bright Yellow
  "#2c9381", # Green
  "#dd8000", # Orange
  "#533191", # Purple
  "#4198af", # Turquoise
  "#e26275", # Pink
  "#b9cd95", # Light Green
  "#a99bbc" # Light Purple
)

#' TOK Blue
#' @title TOK Blue
#' @name tok_blue
#' @export
tok_blue <- "#407fc1"


