#' Save an OPI plot to an image file
#'
#' @description
#' A pipe-first wrapper around [ggplot2::ggsave()] that knows the OPI figure
#' sizes and sends raster output through `ragg`, so the vendored Source Sans 3
#' family renders without being installed on the machine. It returns the path it
#' wrote, which makes it a drop-in for a targets pipeline:
#'
#' ```r
#' tar_target(fig, plot_evictions(data) |> ojo_save_plot("inst/plots/x.png"),
#'            format = "file")
#' ```
#'
#' @param plot The plot to save. It comes first so it reads left to right in a
#'   pipe; a character value here means the arguments were swapped.
#' @param filename Output file name. The extension picks the device: `png`,
#'   `jpeg`/`jpg`, `tiff`/`tif`, `svg` or `pdf`. SVG goes through `svglite`.
#'   PDF goes through [grDevices::cairo_pdf()] where cairo is usable and through
#'   `grDevices::quartz(type = "pdf")` on macOS, which is the only PDF device that
#'   works there without XQuartz. For PDF the plot's font families are switched to
#'   the canonical `Source Sans 3` names first: neither device can resolve the
#'   `OPI`-prefixed alias, which exists only in R's font registry, so an installed
#'   family would never be found under it.
#' @param size Figure size preset: `"standard"` (700x400), `"wide"` (1000x400)
#'   or `"tall"` (700x500) pixels at 96 dpi. At the default `dpi = 192` they
#'   double to 1400x800, 2000x800 and 1400x1000, the 2x Retina output.
#' @param width,height Explicit dimensions, which override the preset for that
#'   axis. Supplied in `units`. Explicit `units = "px"` axes are absolute output
#'   pixels and do not scale with `dpi`, unlike the preset axes they replace.
#' @param units Units for explicit `width`/`height`. The presets are always
#'   pixels at 96 dpi, so `units` never changes a preset.
#' @param dpi Resolution in dots per inch. Presets scale with it: 96 gives the
#'   1x size, 192 (the default) the 2x size, and the PNG carries that value in
#'   its `pHYs` chunk so a document that honours it lays the figure out at the
#'   intended physical size. `"screen"`, `"print"` and `"retina"` are accepted and
#'   mean 72, 300 and 320, as in [ggplot2::ggsave()].
#' @param scaling Multiplier handed to `ragg::agg_*()`, which scales rendered
#'   **text and line weights** while the pixel dimensions stay as requested
#'   (they come from `dpi`). Useful to make type read larger at a fixed pixel
#'   size; it is not supersampling, and it changes the figure's proportions.
#' @param path Directory to write into. When given, the return value is the
#'   joined path, not the bare `filename`.
#' @param bg Background: `TRUE` (the default) for the white page the theme
#'   paints, `FALSE` for a transparent PNG, or a colour to paint the canvas with.
#'   `FALSE` also clears the plot's `plot.background` **and** `panel.background`
#'   for the save: a theme that paints an opaque page -- `theme_bw()`,
#'   `theme_minimal()`, `theme_grey()` -- would otherwise cover the transparent
#'   canvas, and clearing only the page would leave an opaque data rectangle
#'   inside a transparent margin. `NA` is accepted as a synonym for `FALSE`.
#'   JPEG has no alpha channel and ragg ignores its `background` argument, so a
#'   transparent or tinted `bg` warns for `.jpg`/`.jpeg`; use PNG or TIFF.
#' @param embed_fonts Inline the vendored Source Sans 3 `.woff2` faces into SVG
#'   output as `@font-face` data URIs, so the file renders in the right typeface
#'   on a machine that does not have it installed. Off by default would leave
#'   `font-family` naming a font the viewer must supply, with `textLength` already
#'   baked in at today's metrics. Costs roughly 200 kB per SVG.
#' @param create.dir Create `path` if it is missing? On by default so a fresh
#'   checkout can write to `inst/plots/` without the directory existing first.
#' @param ... Further arguments passed to [ggplot2::ggsave()].
#'
#' @return The path written, invisibly.
#' @seealso [ojo_save_table()] for `gt` tables, and [ojo_plot_dims()] for the
#'   same dimensions as numbers.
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
                          bg = TRUE,
                          embed_fonts = TRUE,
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
  bg <- resolve_bg(bg)
  warn_jpeg_background(filename, bg)

  dims <- ojo_plot_dims(size, dpi = dpi, units = "px")
  width_in <- if (is.null(width)) dims[["width"]] / dpi else to_inches(width, units, dpi)
  height_in <- if (is.null(height)) dims[["height"]] / dpi else to_inches(height, units, dpi)

  # A theme's plot.background paints over the device canvas, so asking the device
  # for a transparent background is not enough on its own: the page has to go
  # transparent too, or the PNG comes out RGBA and fully opaque.
  if (identical(bg, "transparent")) plot <- set_plot_background_na(plot)

  # PDF devices cannot resolve the registry-only family names (see
  # pdf_canonical_fonts()), so hand them the names an installed copy answers to.
  if (identical(tolower(tools::file_ext(filename)), "pdf")) {
    plot <- pdf_canonical_fonts(plot)
  }

  device <- image_device(filename, dpi = dpi, bg = bg, scaling = scaling,
                         plot = plot, embed_fonts = embed_fonts)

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

# TRUE means the page the theme paints, FALSE (or NA, which callers reach for
# when they mean "no background") means transparent, and a colour means that
# colour. The string "transparent" is what the devices understand, so everything
# is normalised to a colour or that string here rather than at each device call.
resolve_bg <- function(bg) {
  if (length(bg) == 0L) return("white")

  if (is.logical(bg)) {
    if (all(is.na(bg))) return("transparent")
    return(if (isTRUE(bg[[1]])) "white" else "transparent")
  }

  if (is.character(bg)) {
    if (all(tolower(bg) %in% c("transparent", "na", "#ffffff00"))) return("transparent")
    return(bg)
  }

  rlang::abort(c(
    "`bg` must be `TRUE`, `FALSE`, `NA`, or a colour.",
    i = "`TRUE` paints the white page the theme uses; `FALSE` gives a transparent PNG."
  ))
}

# The theme's page colour, not the device's, and the panel's too: theme_bw(),
# theme_minimal() and theme_grey() all paint an opaque panel, so clearing only
# plot.background would hand back a transparent margin around an opaque data
# rectangle. Grid lines and marks stay, which is what a reader expects from a
# figure dropped onto a tinted page.
set_plot_background_na <- function(plot) {
  plot + ggplot2::theme(
    plot.background = ggplot2::element_rect(fill = NA, colour = NA),
    panel.background = ggplot2::element_rect(fill = NA, colour = NA)
  )
}

# "OPI Source Sans 3" is a name that exists only in R's font registry. fontconfig
# (cairo) and CoreText (quartz) resolve against installed fonts, so a PDF lookup
# for the alias can never match -- not even when the user has installed Source Sans
# 3 from ojo_font_dir(). For PDF only, ask for the canonical family instead, which
# an installed copy does answer to. Raster and SVG output keep the alias: there the
# registry is what matters, and the canonical name would be shadowed by an
# installed copy.
canonical_family <- function(family) {
  if (!is.character(family)) return(family)
  sub("^OPI ", "", family)
}

pdf_canonical_fonts <- function(plot) {
  # A plot's own theme is usually partial, so resolve it the way the device will:
  # against the session theme.
  resolved <- ggplot2::theme_get() + plot$theme

  overrides <- list()
  for (name in names(resolved)) {
    family <- tryCatch(resolved[[name]]$family, error = function(e) NULL)
    if (is.null(family) || !is.character(family) || !any(grepl("^OPI ", family))) next

    canonical <- canonical_family(family[[1L]])
    # Partial elements: adding a theme merges properties, so only `family` changes
    # and the element's colour, size and weight stay as the theme set them. The
    # test is by class, not by name: `geom` and every `geom.*` element carry an
    # element_geom, and handing one back as element_text would corrupt it. S7 /
    # ggplot2 store the namespaced class name, so "element_geom" alone does not
    # match.
    overrides[[name]] <- if (inherits(resolved[[name]], "ggplot2::element_geom")) {
      ggplot2::element_geom(family = canonical)
    } else {
      ggplot2::element_text(family = canonical)
    }
  }

  if (length(overrides) == 0L) return(plot)
  plot + do.call(ggplot2::theme, overrides)
}

# ragg ignores `background` for JPEG entirely (measured: white, a tint, NA and
# "transparent" produce byte-identical files), and the format has no alpha channel
# anyway. Staying silent would let a caller ship a transparent-requested figure as
# an opaque one.
warn_jpeg_background <- function(filename, bg) {
  if (!tolower(tools::file_ext(filename)) %in% c("jpeg", "jpg")) return(invisible())
  if (identical(bg, "white")) return(invisible())

  rlang::warn(c(
    if (identical(bg, "transparent")) {
      "JPEG has no alpha channel, so a transparent background is not possible."
    } else {
      paste0("ragg ignores `background` for JPEG, so `bg = \"", bg, "\"` has no effect.")
    },
    i = "PNG and TIFF carry the background (and transparency); JPEG does not."
  ))
  invisible()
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

# cairo_pdf() has no units/res arguments: it takes inches. Declaring them in the
# closure would make ggsave() pass values it cannot use, so only the arguments
# ggsave() always supplies are declared.
cairo_device <- function() {
  function(filename, width, height, bg = "white", ...) {
    grDevices::cairo_pdf(file = filename, width = width, height = height,
                         bg = bg, ...)
  }
}

# macOS has an off-screen PDF device in CoreGraphics, and it is the only one that
# works there without XQuartz: a CRAN macOS R reports capabilities("cairo") as TRUE
# -- cairo is compiled into R_X11.so -- but cairo_pdf() then fails to load that
# module on a machine without X11, never opens the file, and leaves ggsave() to
# draw with no device (which silently opens Rplots.pdf). quartz(type = "pdf")
# needs no display either, writes UTF-8, and falls back on an unregistered family
# rather than failing.
quartz_pdf_device <- function() {
  function(filename, width, height, bg = "white", ...) {
    grDevices::quartz(type = "pdf", file = filename,
                      width = width, height = height, bg = bg, ...)
  }
}

# svglite takes the faces as a list of font_face() rules, each carrying its own
# data URI. Only the families the plot actually asks for are embedded, so a
# two-family theme costs two payloads rather than every face we ship.
svg_device <- function(plot, embed_fonts) {
  function(filename, width, height, bg = "white", ...) {
    web_fonts <- if (isTRUE(embed_fonts)) {
      ss3_svg_web_fonts(plot)
    } else {
      NULL
    }
    svglite::svglite(file = filename,
                     width = width,
                     height = height,
                     bg = bg,
                     web_fonts = web_fonts,
                     ...)
  }
}

# The extension picks the device. ragg and svglite both read the font registry
# ojothemes writes to in .onLoad(), so the typeface survives. cairo_pdf() reads
# fontconfig instead, which is a different registry: it renders UTF-8 correctly
# and falls back to a system sans rather than failing, so PDF is the one format
# that needs Source Sans 3 installed on the machine to keep the face.
image_device <- function(filename, dpi, bg, scaling, plot = NULL, embed_fonts = TRUE) {
  extension <- tolower(tools::file_ext(filename))

  switch(
    extension,
    png = agg_device(ragg::agg_png, dpi, bg, scaling),
    jpeg = ,
    jpg = agg_device(ragg::agg_jpeg, dpi, bg, scaling),
    tiff = ,
    tif = agg_device(ragg::agg_tiff, dpi, bg, scaling),
    svg = svg_device(plot, embed_fonts),
    pdf = pdf_device(),
    rlang::abort(c(
      paste0("Can't save to \"", extension, "\" with ojo_save_plot()."),
      i = "Supported extensions: png, jpeg, jpg, tiff, tif, svg, pdf."
    ))
  )
}

# The PDF device, chosen by what this build of R can actually do. aqua is tested
# first: a CRAN macOS R reports cairo support that only works with XQuartz
# installed, and cairo_pdf() there fails to load R_X11.so, never opens the file,
# and leaves ggsave() drawing with no device (which silently writes Rplots.pdf).
# The capability flags are arguments so the macOS arm can be tested on Linux.
pdf_device <- function(aqua = isTRUE(capabilities("aqua")),
                       cairo = isTRUE(capabilities("cairo"))) {
  if (aqua) {
    rlang::warn(c(
      "Saving to PDF: `quartz(type = \"pdf\")` resolves fonts through CoreText.",
      i = paste0(
        "The vendored Source Sans 3 is registered with systemfonts, which ",
        "CoreText does not read, so the PDF draws a system sans unless the ",
        "family is installed."
      ),
      i = paste0(
        "Add the faces in ",
        if (nzchar(ojo_font_dir())) ojo_font_dir() else "inst/fonts/",
        " to Font Book to keep the typeface. ",
        "PNG/JPEG/TIFF via ragg and SVG via svglite do render the vendored family."
      )
    ))
    return(quartz_pdf_device())
  }

  if (cairo) {
    rlang::warn(c(
      "Saving to PDF: `cairo_pdf()` resolves fonts through fontconfig.",
      i = paste0(
        "The vendored Source Sans 3 is registered with systemfonts, which ",
        "cairo does not read, so the PDF embeds a system sans instead unless ",
        "the family is installed."
      ),
      i = paste0(
        "Point the OS at ",
        if (nzchar(ojo_font_dir())) ojo_font_dir() else "inst/fonts/",
        " (or install the family) to keep the typeface. ",
        "PNG/JPEG/TIFF via ragg and SVG via svglite do render the vendored family."
      )
    ))
    return(cairo_device())
  }

  rlang::abort(c(
    "Saving to PDF needs a PDF device this build of R lacks.",
    i = "Neither quartz (macOS) nor cairo is available.",
    i = "Use PNG (`ragg`), which renders the vendored family without either."
  ))
}
