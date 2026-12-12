#' Save an OPI plot to an image file
#'
#' @description
#' A pipe-first wrapper around [ggplot2::ggsave()] that knows the OPI figure
#' sizes and sends PNG, JPEG and TIFF output through `ragg`, so the vendored
#' Source Sans 3 family renders without being installed on the machine. It
#' returns the path it wrote, which makes it a drop-in for a targets pipeline:
#'
#' ```r
#' tar_target(fig, plot_evictions(data) |> ojo_save_plot("inst/plots/x.png"),
#'            format = "file")
#' ```
#'
#' @param plot The plot to save. It comes first so it reads left to right in a
#'   pipe; a character value here means the arguments were swapped.
#' @param filename Output file name. The extension picks the device: `png`,
#'   `jpeg`/`jpg`, `tiff`/`tif`, `svg` or `pdf`. SVG goes through `svglite`,
#'   which is a suggested dependency; without it `ggplot2::ggsave()` stops with
#'   its own message asking for it.
#' @param size Figure size preset: `"standard"` (700x400), `"wide"` (1000x400)
#'   or `"tall"` (700x500) pixels at 96 dpi. At the default `dpi = 192` they
#'   double to 1400x800, 2000x800 and 1400x1000, the 2x Retina output.
#' @param width,height Explicit dimensions, which override the preset for that
#'   axis. Supplied in `units`.
#' @param units Units for explicit `width`/`height`. The presets are always
#'   pixels at 96 dpi, so `units` never changes a preset.
#' @param dpi Resolution in dots per inch. Presets scale with it: 96 gives the
#'   1x size, 192 (the default) the 2x size. `"screen"`, `"print"` and
#'   `"retina"` are accepted and mean 72, 300 and 320, as in [ggplot2::ggsave()].
#' @param scaling Multiplier handed to `ragg::agg_*()`. Pixel dimensions already
#'   scale with `dpi`, so this is only for extra supersampling.
#' @param path Directory to write into. When given, the return value is the
#'   joined path, not the bare `filename`.
#' @param bg Background colour; `NA` gives a transparent PNG.
#' @param create.dir Create `path` if it is missing? On by default so a fresh
#'   checkout can write to `inst/plots/` without the directory existing first.
#' @param ... Further arguments passed to [ggplot2::ggsave()].
#'
#' @return The path written, invisibly.
#' @examples
#' \dontrun{
#' (ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
#'   ggplot2::geom_point()) |>
#'   ojo_save_plot("mtcars.png", size = "wide")
#' }
#' @export
ojo_save_plot <- function(plot, filename,
                          size = c("standard", "wide", "tall"),
                          width = NULL, height = NULL,
                          units = c("px", "in", "cm", "mm"),
                          dpi = 192,
                          scaling = 1,
                          path = NULL,
                          bg = "white",
                          create.dir = TRUE,
                          ...) {

  if (is.character(plot)) {
    rlang::abort(c(
      "`plot` must be a plot, not a file name.",
      i = paste0(
        "ojo_save_plot() takes the plot first: ",
        "`plot(x) |> ojo_save_plot(\"chart.png\")`."
      ),
      x = paste0("Got `plot = \"", plot[[1]], "\"`.")
    ))
  }

  size <- match.arg(size)
  units <- match.arg(units)
  dpi <- normalise_dpi(dpi)

  preset <- opi_plot_sizes[[size]]
  width_in <- if (is.null(width)) preset[["width"]] / preset_dpi else to_inches(width, units, dpi)
  height_in <- if (is.null(height)) preset[["height"]] / preset_dpi else to_inches(height, units, dpi)

  device <- image_device(filename, dpi = dpi, bg = bg, scaling = scaling)

  out <- ggplot2::ggsave(
    filename = filename,
    plot = plot,
    device = device,
    path = path,
    width = width_in,
    height = height_in,
    units = "in",
    dpi = dpi,
    bg = bg,
    create.dir = create.dir,
    ...
  )

  # ggsave() returns the path it wrote, with `path` already joined on, which is
  # what tar_target(format = "file") needs to find the file.
  invisible(out)
}

#' Dimensions of an OPI figure preset
#'
#' @description
#' The pixel dimensions [ojo_save_plot()] writes for a preset, as numbers, so a
#' Quarto chunk, a `knitr` figure or a layout calculation can ask for the same
#' size instead of restating it. `ojo_plot_dims(size, dpi, units = "in")` is the
#' same figure in inches, which is what the graphics devices want.
#'
#' @param size Figure size preset: `"standard"`, `"wide"` or `"tall"`.
#' @param dpi Resolution in dots per inch. Presets are defined in pixels at 96
#'   dpi and scale with this value.
#' @param units `"px"` for output pixels, `"in"` for inches at `dpi`.
#'
#' @return A named numeric vector, `width` then `height`.
#' @examples
#' ojo_plot_dims("standard")
#' ojo_plot_dims("standard", dpi = 96)
#' ojo_plot_dims("wide", units = "in")
#' @export
ojo_plot_dims <- function(size = c("standard", "wide", "tall"),
                          dpi = 192,
                          units = c("px", "in")) {
  size <- match.arg(size)
  units <- match.arg(units)
  dpi <- normalise_dpi(dpi)

  pixels <- opi_plot_sizes[[size]] * (dpi / preset_dpi)
  if (units == "in") pixels / dpi else pixels
}

#' Make knitr and Quarto chunks match `ojo_save_plot()`
#'
#' @description
#' Sets the chunk options that make a knit figure identical to the corresponding
#' [ojo_save_plot()] call: `ragg` as the device (so the vendored family renders),
#' the same `dpi`, and `fig.width`/`fig.height` in inches derived from the preset.
#' Without it, a stock chunk renders a 7x7 inch figure at 72 dpi -- a quarter of
#' the pixels of the saved figure and a different type size relative to the
#' canvas.
#'
#' Call it once in a setup chunk, before the first figure:
#'
#' ````markdown
#' ```{r setup, include = FALSE}
#' ojothemes::ojo_knitr_setup()
#' ```
#' ````
#'
#' @param size Figure size preset: `"standard"`, `"wide"` or `"tall"`.
#' @param dpi Resolution in dots per inch, as in [ojo_save_plot()].
#' @param dev Graphics device for the chunks. Must be a device that reads R's
#'   font registry; the default is the one `ojo_save_plot()` uses for PNG.
#'
#' @return The chunk options set, invisibly, as a list.
#' @seealso [ojo_plot_dims()]
#' @examples
#' \dontrun{
#' ojo_knitr_setup()
#' }
#' @export
ojo_knitr_setup <- function(size = c("standard", "wide", "tall"),
                            dpi = 192,
                            dev = "ragg_png") {
  size <- match.arg(size)
  dpi <- normalise_dpi(dpi)
  inches <- ojo_plot_dims(size, dpi = dpi, units = "in")

  options <- list(
    dev = dev,
    dpi = dpi,
    # knitr multiplies dpi by fig.retina for "retina-ready" HTML output. The
    # preset is already the physical size we want, so reset it or the figure
    # comes out at double the intended pixel dimensions.
    fig.retina = 1,
    fig.width = unname(inches[["width"]]),
    fig.height = unname(inches[["height"]])
  )

  # do.call, not !!!: knitr's set() collects ... positionally and does not
  # support rlang's splicing.
  do.call(knitr::opts_chunk$set, options)
  invisible(options)
}

# OPI figure presets, in pixels at 96 dpi. Dividing by preset_dpi turns one into
# inches, which is what the graphics device receives; dpi then decides how many
# pixels that inch is worth, so 192 dpi doubles these exactly.
opi_plot_sizes <- list(
  standard = c(width = 700, height = 400),
  wide = c(width = 1000, height = 400),
  tall = c(width = 700, height = 500)
)
preset_dpi <- 96

# ggplot2::ggsave() already maps "retina"/"print"/"screen" when parsing its own
# dpi, but a device closure can be called directly and ragg wants a number. The
# values match ggplot2's so the two paths cannot disagree.
normalise_dpi <- function(dpi) {
  if (is.numeric(dpi) && length(dpi) == 1L && !is.na(dpi)) return(dpi)

  if (is.character(dpi) && length(dpi) == 1L) {
    value <- c(screen = 72, print = 300, retina = 320)[dpi]
    if (!is.na(value)) return(unname(value))
  }

  rlang::abort(c(
    "`dpi` must be a single number.",
    i = "Or one of \"screen\", \"print\" or \"retina\"."
  ))
}

to_inches <- function(value, units, dpi) {
  switch(units,
         `in` = value,
         cm = value / 2.54,
         mm = value / 25.4,
         px = value / dpi)
}

# ggsave() calls a function device as dev(filename, width, height, bg = ), and
# injects units = "in" and res = dpi when the closure declares those names. The
# dimensions arrive in inches, so ragg only has to be told the resolution.
#
# The enclosing background is `default_bg`, not `bg`: a formal default is
# evaluated in the closure's own frame, so `bg = bg` would resolve to the promise
# being evaluated and fail with "recursive default argument reference" whenever a
# caller omits it.
agg_device <- function(agg, dpi, default_bg, scaling) {
  function(filename, width, height, bg = default_bg, units = "in", res = dpi, ...) {
    agg(filename = filename,
        width = width,
        height = height,
        units = units,
        res = normalise_dpi(res),
        background = bg,
        scaling = scaling,
        ...)
  }
}

# The extension picks the device. ragg and svglite both read the font registry
# ojothemes writes to in .onLoad(), so the typeface survives. pdf() does not, and
# says so rather than silently emitting a fallback face.
image_device <- function(filename, dpi, bg, scaling) {
  extension <- tolower(tools::file_ext(filename))

  switch(
    extension,
    png = agg_device(ragg::agg_png, dpi, bg, scaling),
    jpeg = ,
    jpg = agg_device(ragg::agg_jpeg, dpi, bg, scaling),
    tiff = ,
    tif = agg_device(ragg::agg_tiff, dpi, bg, scaling),
    svg = "svg",
    pdf = {
      rlang::warn(c(
        "Saving to PDF: `pdf()` cannot read the fonts ojothemes registers.",
        i = paste0(
          "It resolves fonts through fontconfig, so Source Sans 3 has to be ",
          "installed on the system or the text falls back to a system sans."
        ),
        i = "PNG/JPEG/TIFF via ragg and SVG via svglite do render the vendored family."
      ))
      "pdf"
    },
    rlang::abort(c(
      paste0("Can't save to \"", extension, "\" with ojo_save_plot()."),
      i = "Supported extensions: png, jpeg, jpg, tiff, tif, svg, pdf."
    ))
  )
}
