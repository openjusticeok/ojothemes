#' Save an OPI table to a file
#'
#' @description
#' The table counterpart of [ojo_save_plot()]: a pipe-first wrapper around
#' [gt::gtsave()] that fills the gaps `gtsave()` leaves for a reproducible
#' pipeline. It creates the output directory, defaults raster exports to 2x so
#' they are sharp on a Retina display, sizes the browser viewport from the
#' table's own width preset, stamps the physical DPI into the PNG (Chromium
#' writes no `pHYs` chunk, so a 2x table would otherwise paste into Word or Docs
#' at double its intended size), and returns the path it wrote:
#'
#' ```r
#' tar_target(tbl, evictions_table(data) |> ojo_save_table("inst/tables/x.png"),
#'            format = "file")
#' ```
#'
#' @param table The `gt` table to save, as built by [gt_opi()]. It comes first so
#'   it reads left to right in a pipe; a character value here means the arguments
#'   were swapped.
#' @param filename Output file name. `html`/`htm` are written as they are;
#'   `png` goes through `webshot2` and a headless Chromium, so it needs the
#'   `webshot2` package and a browser, plus `png`, which is what records the
#'   physical resolution in the file. PDF is not supported yet and is refused
#'   with an error.
#' @param path Directory to write into. Created when it is missing and
#'   `create.dir = TRUE`. The return value is the joined path.
#' @param zoom Pixel multiplier for PNG output, passed to
#'   [webshot2::webshot()]. `2` (the default) matches [ojo_save_plot()]'s 2x
#'   default; a `width = "full"` table is 453 CSS pixels wide and lands at 906
#'   pixels.
#' @param expand Padding in pixels around the captured element. The default is
#'   `NULL`, meaning "whatever makes the image exactly the width the table
#'   declares": `0` for a plain table, and `2.5` for one carrying [gt_opi()]'s
#'   title rule, whose 10 px cell border makes Chromium report gt's collapsible
#'   table box 5 px narrow. Pass a number to override; `gtsave()`'s own default of
#'   5 adds a ten pixel white border.
#' @param vwidth Browser viewport width in CSS pixels. `NULL` (the default) takes
#'   it from the table's [gt_opi()] width preset, with a little room so the table
#'   is laid out at the width it declares; `gtsave()` leaves the viewport at
#'   `webshot2`'s 992 whatever the table asks for.
#' @param dpi Physical resolution recorded in a PNG's `pHYs` chunk. `NULL` (the
#'   default) uses `96 * zoom`, which is the resolution that makes the 2x image
#'   the same physical size as the 1x table.
#' @param bg Background, with the same convention as [ojo_save_plot()]: `TRUE`
#'   (the default) for the table's own background, `FALSE` for a transparent one,
#'   or a colour. `FALSE` clears the table, heading, column-label and stub
#'   backgrounds (and the page background in a saved HTML file). Transparency
#'   reaches HTML but not PNG: `webshot2` renders it through Chromium, whose
#'   screenshot capture has no alpha channel, so a transparent request for PNG
#'   warns and writes the table's own background instead. A colour works for
#'   every format.
#' @param create.dir Create `path` if it is missing? `gtsave()` fails on a
#'   missing directory; this defaults to on so a fresh checkout can write to
#'   `inst/tables/`.
#' @param ... Further arguments passed to [gt::gtsave()], and through it to
#'   [webshot2::webshot()].
#'
#' @return The path written, invisibly.
#' @seealso [ojo_save_plot()], [gt_opi()]
#' @examples
#' \dontrun{
#' gt_opi(head(mtcars), title = "Motor trends") |>
#'   ojo_save_table("mtcars.png")
#' }
#' @export
ojo_save_table <- function(table, filename,
                           path = NULL,
                           zoom = 2,
                           expand = NULL,
                           vwidth = NULL,
                           dpi = NULL,
                           bg = TRUE,
                           create.dir = TRUE,
                           ...) {

  if (is.character(table)) {
    rlang::abort(c(
      "`table` must be a gt table, not a file name.",
      i = paste0(
        "ojo_save_table() takes the table first: ",
        "`ojo_save_table(gt_opi(x), \"table.png\")`."
      ),
      x = paste0("Got `table = \"", table[[1]], "\"`.")
    ))
  }

  if (inherits(table, "gt_group")) {
    rlang::abort(c(
      "`ojo_save_table()` takes one table, not a `gt_group`.",
      i = "Pull one with `gt::grp_pull()` and save it, or call `gt::gtsave()` on each."
    ))
  }

  extension <- tolower(tools::file_ext(filename))
  if (!nzchar(extension)) {
    rlang::abort(c(
      "`filename` needs an extension.",
      i = "Supported: html, htm, png."
    ))
  }

  # Deferred for the same reason ojo_save_plot() defers it: a PDF that does not
  # carry the vendored faces is worse than no PDF, and Chromium's print path is a
  # separate thing to get right. Refuse rather than write one.
  if (identical(extension, "pdf")) {
    rlang::abort(c(
      "Saving a table to PDF is not supported yet.",
      i = "Supported formats: html, htm, png.",
      i = paste0(
        "A PNG carries the table's width and its physical resolution, which is ",
        "what a document needs; HTML is self-contained with the faces embedded."
      )
    ))
  }

  out_path <- if (is.null(path)) filename else file.path(path, filename)
  if (isTRUE(create.dir)) {
    dir.create(dirname(out_path), recursive = TRUE, showWarnings = FALSE)
  } else if (!dir.exists(dirname(out_path))) {
    rlang::abort(c(
      paste0("Cannot find directory '", dirname(out_path), "'."),
      i = "Please supply an existing directory or use `create.dir = TRUE`."
    ))
  }

  # gtsave() takes the directory and the bare name separately, and returns the
  # joined path; keep the join here so the return value is right either way.
  table <- apply_table_background(table, resolve_bg(bg), extension)

  args <- list(
    data = table,
    filename = basename(filename),
    path = dirname(out_path)
  )
  # The raster arguments belong to webshot2 and travel through gtsave()'s `...`;
  # gtsave() hands `...` to htmltools::save_html() for HTML, which insists on an
  # empty dots, so they are only added for the formats that render.
  if (extension == "png") {
    args$zoom <- zoom
    args$expand <- if (is.null(expand)) default_expand(table) else expand
    args$vwidth <- if (is.null(vwidth)) table_viewport(table) else vwidth
  }

  do.call(gt::gtsave, c(args, list(...)))

  if (extension == "png") {
    png_stamp_dpi(out_path, dpi = dpi %||% (96 * zoom))
  }

  invisible(out_path)
}

# `resolve_bg()` gives "white" for TRUE (the table's own background, so nothing
# to do), "transparent" for FALSE, or the colour itself. gt paints four separate
# surfaces -- table body, heading, column labels, stub -- so all four move
# together or the export looks striped.
apply_table_background <- function(table, colour, extension) {
  if (identical(colour, "white")) return(table)

  if (identical(colour, "transparent") && extension == "png") {
    target <- toupper(extension)
    rlang::warn(c(
      paste0("A ", target, " table cannot carry transparency."),
      i = paste0(
        "webshot2 screenshots through Chromium, whose capture has no alpha ",
        "channel, so the file keeps the table's own background."
      ),
      i = paste0(
        "Transparency does reach a saved HTML table; use `bg = \"#FFFFFF\"` to be ",
        "explicit about ", target, "."
      )
    ))
    return(table)
  }

  # Read the marks before rebuilding: tab_options() and opt_css() reconstruct the
  # object and drop the attributes gt_opi() hung on it, which carry the width
  # preset the viewport and the crop correction derive from. Subset by name
  # membership, not by a character vector: `attributes(x)[c("a", "b")]` yields an
  # unnamed NULL slot when one of them is absent (width = "auto" sets neither).
  marks <- attributes(table)
  marks <- marks[names(marks) %in% c("ojothemes_width", "ojothemes_title_rule")]

  table <- gt::tab_options(
    table,
    table.background.color = colour,
    heading.background.color = colour,
    column_labels.background.color = colour,
    stub.background.color = colour
  )

  # gt styles the table, not the document: a saved HTML file still gets the
  # browser's default page colour behind it.
  if (extension %in% c("html", "htm")) {
    table <- gt::opt_css(table, "body{background-color:transparent;}")
  }

  for (mark in names(marks)) attr(table, mark) <- marks[[mark]]
  table
}

# The viewport gt_opi() told the table to occupy. gt keeps table.width in the
# built CSS rather than in `_options`, so gt_opi() records the preset on the
# object; a table from elsewhere gets webshot2's own default.
#
# Pinning this is a reproducibility requirement, not a sizing nicety: the same
# table rendered at webshot2's default 992 and at the preset's viewport differs in
# 390 pixels (measured), because the page's scroll width decides where the table
# sits. Only a pinned viewport makes two runs of the same table comparable.
table_viewport <- function(table) {
  width <- attr(table, "ojothemes_width", exact = TRUE)
  if (is.null(width)) return(992)
  # room for the table's own padding and the red rules gt_opi() adds, so the
  # viewport does not squeeze a table laid out at a fixed pixel width
  width + 40
}

# webshot2 crops the selected element's content box. With gt_opi()'s 10 px title
# rule in place, Chromium reports gt's collapsible table 5 CSS px narrower than the
# width gt declares (a 453 px table measures 448), so the crop lands 5 px short and
# the 2x PNG on 896 rather than 906. Half the correction on each side puts the
# border back without touching the layout.
default_expand <- function(table) {
  ruled <- isTRUE(attr(table, "ojothemes_title_rule", exact = TRUE))
  sized <- !is.null(attr(table, "ojothemes_width", exact = TRUE))
  if (ruled && sized) 2.5 else 0
}

# Chromium's PNG encoder writes IHDR/IDAT/IEND and nothing else: no pHYs chunk, so
# a 2x screenshot has no way to say it is 2x and every consumer that honours
# physical size (Word, Google Docs, Typst, LaTeX) defaults to 96 or 72 dpi, laying
# the table out at twice its intended width. libpng, through the png package, is
# already a Suggests (it is how table PNGs are inspected in the tests) and writes
# a valid pHYs chunk with correct CRCs, so there is no reason to hand-roll chunk
# surgery.
#
# The rewrite goes through the decoded array rather than `native = TRUE`: a
# nativeRaster always carries an alpha byte, so libpng writes colour type 6 (RGBA)
# and a 28 kB opaque table becomes a 33 kB RGBA one. The array keeps the source
# channels -- measured identical pixels for both RGB and RGBA inputs -- and the
# float round-trip is lossless because the values came from 8-bit samples.
png_stamp_dpi <- function(path, dpi) {
  rlang::check_installed(
    "png",
    reason = "to record the physical resolution in a table's PNG"
  )

  # info = TRUE keeps any text/metadata chunks Chromium or gt added: writePNG()
  # takes them back off the returned image's `info` attribute by default.
  image <- png::readPNG(path, info = TRUE)
  png::writePNG(image, target = path, dpi = dpi)
  invisible(TRUE)
}
