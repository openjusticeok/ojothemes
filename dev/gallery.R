#!/usr/bin/env Rscript

# Manual-acceptance gallery for ojothemes.
#
# Renders one artifact per feature this package owns -- the theme, the palettes,
# the geoms, both persistence helpers, the transparency switch, the font
# resolution -- and writes a self-contained `index.html` that puts each artifact
# next to the metadata a reviewer actually needs to judge it: pixel dimensions,
# physical dpi, colour type, byte size, and any warning the call raised.
#
#   Rscript dev/gallery.R [out_dir]
#
# Run it from the package root. It loads the source tree rather than an installed
# copy, so what you look at is the working tree. Output defaults to
# `dev/gallery/`, which neither ships (`.Rbuildignore`) nor gets committed
# (`.gitignore`).

options(width = 100)

if (!file.exists("DESCRIPTION")) stop("Run this from the package root.")
if (!requireNamespace("pkgload", quietly = TRUE)) stop("pkgload is needed: it loads the source tree.")
pkgload::load_all(".", quiet = TRUE)
suppressPackageStartupMessages(library(ggplot2))

args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args) >= 1L) args[[1]] else file.path("dev", "gallery")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
out_dir <- normalizePath(out_dir)

items <- list()

# What a reviewer checks an artifact for. PNG dimensions and dpi come from libpng
# (the numbers every consumer sees), SVG from its viewBox.
file_meta <- function(path) {
  ext <- tolower(tools::file_ext(path))
  bytes <- format(file.size(path), big.mark = ",", scientific = FALSE)

  if (ext == "png" && requireNamespace("png", quietly = TRUE)) {
    info <- attr(png::readPNG(path, info = TRUE), "info")
    dpi <- if (length(info$dpi)) paste0(round(info$dpi[[1L]], 1), " dpi") else "no pHYs chunk"
    return(sprintf("%d x %d px · %s · %s · %s bytes",
                   info$dim[[1L]], info$dim[[2L]], info$color.type, dpi, bytes))
  }
  if (ext == "svg") {
    svg <- paste(readLines(path, warn = FALSE), collapse = " ")
    box <- sub(".*viewBox='([^']+)'.*", "\\1", svg)
    faces <- lengths(regmatches(svg, gregexpr("@font-face", svg)))
    return(sprintf("%s viewBox · %d @font-face · %s bytes", box, faces, bytes))
  }
  sprintf("%s bytes", bytes)
}

# A standalone tab paints its own backdrop behind a transparent PNG, so the file
# has to say what it contains: this reads the alpha channel and reports it.
alpha_summary <- function(path) {
  if (!requireNamespace("png", quietly = TRUE)) return(NULL)
  info <- attr(png::readPNG(path, info = TRUE), "info")
  if (!identical(info$color.type, "RGBA")) return(paste0(info$color.type, ": no alpha channel"))
  alpha <- png::readPNG(path)[, , 4]
  sprintf("%d%% of pixels fully transparent (centre alpha %.2f)",
          round(100 * mean(alpha == 0)),
          alpha[round(nrow(alpha) / 2), round(ncol(alpha) / 2)])
}


# One gallery entry. The metadata is read back off the file that was written, so
# the gallery cannot claim something the artifact does not carry.
# Which renderer produced an artifact. The parity comparison needs to know: bytes
# can only be expected to match for the pure-R writers, while a Chromium render
# differs between CoreText and FreeType by design.
artifact_backend <- function(path) {
  switch(tolower(tools::file_ext(path)),
         png = "ragg", jpg = "ragg", jpeg = "ragg",
         svg = "svglite", pdf = "cairo", html = "gt-html", htm = "gt-html",
         "unknown")
}

record <- function(section, title, path, code, note = NULL,
                   backend = artifact_backend(path)) {
  items[[length(items) + 1L]] <<- list(
    section = section, title = title, path = path, code = code,
    meta = file_meta(path), note = note, backend = backend
  )
  invisible(path)
}

# Saves through the package API and keeps whatever it warned about.
capture <- function(expr) {
  notes <- character()
  withCallingHandlers(
    force(expr),
    warning = function(w) {
      notes <<- c(notes, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  if (length(notes) == 0L) NULL else paste(unique(notes), collapse = " / ")
}

# ---------------------------------------------------------------------------
# Fixtures. Small, readable, and shaped like the things this org charts.
# ---------------------------------------------------------------------------

counties <- data.frame(
  county = factor(c("Tulsa", "Oklahoma", "Cleveland", "Canadian", "Comanche")),
  filings = c(4820, 3910, 2105, 1180, 940),
  rate = c(3.2, 2.9, 2.4, 1.8, 1.6)
)

monthly <- expand.grid(
  month = factor(month.abb[1:12], levels = month.abb[1:12]),
  group = c("Filings", "Evictions")
)
monthly$value <- c(seq(120, 190, length.out = 12), seq(80, 150, length.out = 12)) *
  ifelse(monthly$group == "Filings", 1, 0.7)

bar_demo <- ggplot(counties, aes(county, filings)) +
  geom_col() +
  ojo_labs(
    title = "Eviction filings fell in every county",
    subtitle = "Filings per county, fiscal year 2024",
    x = NULL, y = "Filings",
    analyst_name = "Andrew Bell",
    source = "ocdc"
  ) +
  scale_y_continuous(labels = scales::label_comma()) +
  theme_opi()

palette_demo <- ggplot(counties, aes(rate, reorder(county, rate), fill = county)) +
  geom_col() +
  labs(title = "Fill comes from the guide palette",
       subtitle = "No scale_*_opi() call", x = "Rate per 1,000", y = NULL) +
  theme_opi() +
  theme(legend.position = "none")

line_demo <- ggplot(monthly, aes(month, value, colour = group, group = group)) +
  geom_line() +
  geom_point() +
  labs(title = "Points and paths are OPI blue unless colour is mapped",
       subtitle = "One line per group", x = NULL, y = "Count") +
  theme_opi()

box_demo <- ggplot(mtcars, aes(factor(cyl), mpg)) +
  geom_boxplot() +
  labs(title = "Boxplots keep a gray median on a blue_light box",
       subtitle = "The median is drawn in the theme's `colour`",
       x = "Cylinders", y = "mpg") +
  theme_opi()

density_demo <- ggplot(mtcars, aes(mpg)) +
  geom_density() +
  labs(title = "Density: blue fill, ink outline", x = "mpg", y = "Density") +
  theme_opi()

facet_demo <- ggplot(mtcars, aes(wt, mpg)) +
  geom_point() +
  facet_wrap(~factor(cyl)) +
  labs(title = "Facets: bold strip text, no strip box", x = "Weight", y = "mpg") +
  theme_opi()

structural <- ggplot(counties, aes(rate, filings)) +
  geom_point() +
  geom_hline(yintercept = 2000, linetype = "dashed") +
  geom_vline(xintercept = 2.5, linetype = "dotted") +
  labs(title = "Reference lines stay gray, marks stay blue",
       subtitle = "geom_hline() / geom_vline() are not data",
       x = "Rate", y = "Filings") +
  theme_opi()

# ---------------------------------------------------------------------------
# 1. The theme and the geom defaults
# ---------------------------------------------------------------------------

cat("theme ...\n")
path <- file.path(out_dir, "theme-bar.png")
ojo_save_plot(bar_demo, path, size = "standard")
record("Theme and geoms", "Bars: OPI blue from the theme alone", path,
       'ggplot(counties, aes(county, filings)) +\n  geom_col() +\n  ojo_labs(title = ...) +\n  theme_opi()')

for (demo in list(
  list("theme-palette.png", "Mapped fill: extended palette, flat bars", palette_demo,
       'aes(..., fill = county) + geom_col() + theme_opi()'),
  list("theme-line.png", "Points and paths: OPI blue", line_demo,
       'geom_line() + geom_point() + theme_opi()'),
  list("theme-box.png", "Boxplot: blue_light box, opi_gray median", box_demo,
       'geom_boxplot() + theme_opi()'),
  list("theme-density.png", "Density: blue fill, ink outline", density_demo,
       'geom_density() + theme_opi()'),
  list("theme-facet.png", "Facets: bold strips, no box", facet_demo,
       'facet_wrap(~factor(cyl)) + theme_opi()'),
  list("theme-structural.png", "Structural marks vs data marks", structural,
       'geom_hline() + geom_vline() + geom_point() + theme_opi()')
)) {
  path <- file.path(out_dir, demo[[1]])
  ojo_save_plot(demo[[3]], path, size = "standard")
  record("Theme and geoms", demo[[2]], path, demo[[4]])
}

path <- file.path(out_dir, "theme-base-compare.png")
ojo_save_plot(bar_demo + theme_opi(base_size = 16), path, size = "standard")
record("Theme and geoms", "theme_opi(base_size = 16): one knob, same theme", path,
       'bar_demo + theme_opi(base_size = 16)')

swatches <- data.frame(i = seq_along(palette_opi_extended),
                       hex = palette_opi_extended,
                       label = toupper(palette_opi_extended))
path <- file.path(out_dir, "palette-swatches.png")
ojo_save_plot(
  ggplot(swatches, aes(reorder(label, i), 1, fill = label)) +
    geom_col(width = 0.85) +
    geom_text(aes(label = label), angle = 90, colour = "white", size = 4.2,
              hjust = 1.1, family = ss3_graphics_family) +
    scale_fill_manual(values = stats::setNames(swatches$hex, swatches$label)) +
    labs(title = "palette_opi_extended",
         subtitle = "Guide order; the first five are palette_opi_main",
         x = NULL, y = NULL) +
    theme_opi() +
    theme(legend.position = "none", panel.grid.major.y = element_blank(),
          axis.text = element_blank(), axis.ticks = element_blank()),
  path, size = "wide")
record("Theme and geoms", "The fourteen guide colours", path,
       'scale_fill_manual(values = palette_opi_extended)')

# ---------------------------------------------------------------------------
# 2. Persistence: presets, dpi, transparency, formats
# ---------------------------------------------------------------------------

cat("persistence ...\n")
for (size in c("standard", "wide", "tall")) {
  for (dpi in c(96, 192)) {
    path <- file.path(out_dir, sprintf("preset-%s-%s.png", size, dpi))
    ojo_save_plot(bar_demo, path, size = size, dpi = dpi)
    record("Persistence: presets and dpi", sprintf('size = "%s", dpi = %d', size, dpi), path,
           sprintf('ojo_save_plot(bar_demo, "chart.png", size = "%s", dpi = %d)', size, dpi))
  }
}

path <- file.path(out_dir, "bg-false-opi.png")
ojo_save_plot(bar_demo, path, size = "standard", bg = FALSE)
record("Persistence: transparency", "bg = FALSE with theme_opi()", path,
       'ojo_save_plot(bar_demo, "chart.png", bg = FALSE)',
       paste(alpha_summary(path), "— the checkerboard behind the card is the page showing through."))

path <- file.path(out_dir, "bg-false-bw.png")
ojo_save_plot(bar_demo + theme_bw(), path, size = "standard", bg = FALSE)
record("Persistence: transparency", "bg = FALSE with theme_bw() (panel cleared too)", path,
       'ojo_save_plot(bar_demo + theme_bw(), "chart.png", bg = FALSE)',
       paste(alpha_summary(path), "— theme_bw() paints an opaque panel, so this is the case that used to leave a white block."))

jpeg_path <- file.path(out_dir, "bg-false-jpeg.jpg")
jpeg_note <- capture(ojo_save_plot(bar_demo, jpeg_path, size = "standard", bg = FALSE))
record("Persistence: transparency", "bg = FALSE on JPEG (warns, stays opaque)", jpeg_path,
       'ojo_save_plot(bar_demo, "chart.jpg", bg = FALSE)', jpeg_note)

for (embed in c(TRUE, FALSE)) {
  path <- file.path(out_dir, sprintf("fonts-embedded-%s.svg", embed))
  ojo_save_plot(bar_demo, path, size = "standard", embed_fonts = embed)
  record("Persistence: vector", sprintf("SVG, embed_fonts = %s", embed), path,
         sprintf('ojo_save_plot(bar_demo, "chart.svg", embed_fonts = %s)', embed),
         if (embed) "Four @font-face data URIs: the file renders in Source Sans 3 on a machine without it."
         else "Family named but not embedded: the viewer must supply it.")
}

pdf_path <- file.path(out_dir, "typography.pdf")
pdf_note <- capture(ojo_save_plot(bar_demo, pdf_path, size = "standard"))
record("Persistence: vector", "PDF (cairo_pdf on Linux, quartz on macOS)", pdf_path,
       'ojo_save_plot(bar_demo, "chart.pdf")', pdf_note)

# ---------------------------------------------------------------------------
# 3. Tables
# ---------------------------------------------------------------------------

cat("tables ...\n")
table_data <- utils::head(mtcars[, c("mpg", "cyl", "disp", "hp")], 8)

for (width in c("full", "half", "auto")) {
  tbl <- gt_opi(table_data, title = "Motor trends", subtitle = "Eight cars",
                source = "ocdc", width = width)
  path <- file.path(out_dir, sprintf("table-%s.png", width))
  note <- capture(ojo_save_table(tbl, path, zoom = 2))
  record("Tables: width presets", sprintf('gt_opi(width = "%s") at zoom 2', width), path,
         sprintf('ojo_save_table(gt_opi(data, width = "%s"), "table.png")', width), note,
         backend = "webshot2")
}

for (embed in c(TRUE, FALSE)) {
  tbl <- gt_opi(table_data, title = "Motor trends", embed_fonts = embed)
  path <- file.path(out_dir, sprintf("table-embed-%s.html", embed))
  ojo_save_table(tbl, path)
  flat <- paste(readLines(path, warn = FALSE), collapse = "")
  record("Tables: HTML", sprintf("HTML, embed_fonts = %s", embed), path,
         sprintf('ojo_save_table(gt_opi(data, embed_fonts = %s), "table.html")', embed),
         sprintf("%s woff2 payloads · %s external URLs · self-contained: %s",
                 lengths(regmatches(flat, gregexpr("data:font/woff2", flat))),
                 lengths(regmatches(flat, gregexpr("https?://", flat))),
                 !grepl("https?://", flat)))
}

tint_path <- file.path(out_dir, "table-tint.png")
tint_note <- capture(ojo_save_table(gt_opi(table_data, title = "Motor trends", width = "full"),
                                    tint_path, bg = "#FFEEDD"))
record("Tables: background", "bg = \"#FFEEDD\": a colour reaches a table PNG", tint_path,
       'ojo_save_table(tbl, "table.png", bg = "#FFEEDD")',
       paste(c("Width still 906 px: the crop correction survives the gt rebuild.", tint_note),
             collapse = " "),
       backend = "webshot2")

transparent_png <- file.path(out_dir, "table-transparent.png")
transparent_note <- capture(ojo_save_table(gt_opi(table_data, title = "Motor trends"),
                                           transparent_png, bg = FALSE))
record("Tables: background", "bg = FALSE on a PNG (warns: Chromium has no alpha)",
       transparent_png, 'ojo_save_table(tbl, "table.png", bg = FALSE)', transparent_note,
       backend = "webshot2")

transparent_html <- file.path(out_dir, "table-transparent.html")
ojo_save_table(gt_opi(table_data, title = "Motor trends"), transparent_html, bg = FALSE)
record("Tables: background", "bg = FALSE on HTML (works: it is CSS)", transparent_html,
       'ojo_save_table(tbl, "table.html", bg = FALSE)',
       "Table, heading, labels and page background all transparent.")

# ---------------------------------------------------------------------------
# 4. Environment: fonts, dimensions
# ---------------------------------------------------------------------------

cat("environment ...\n")
font_rows <- do.call(rbind, lapply(
  c(ss3_graphics_family, ss3_graphics_family_semibold, "Source Sans 3", "Source Sans 3 SemiBold"),
  function(family) {
    matched <- systemfonts::match_fonts(family)
    data.frame(family = family,
               resolves_to = sub(paste0(ojo_font_dir(), "/"), "inst/fonts/", matched$path),
               vendored = grepl(ojo_font_dir(), matched$path, fixed = TRUE))
  }
))

dims_rows <- do.call(rbind, lapply(c("standard", "wide", "tall"), function(size) {
  data.frame(preset = size,
             px_1x = paste(ojo_plot_dims(size, dpi = 96), collapse = " x "),
             px_2x = paste(ojo_plot_dims(size, dpi = 192), collapse = " x "),
             inches = paste(round(ojo_plot_dims(size, dpi = 192, units = "in"), 2), collapse = " x "))
}))

# ---------------------------------------------------------------------------
# The HTML
# ---------------------------------------------------------------------------

escape <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  gsub("<", "&lt;", x, fixed = TRUE)
}

card <- function(item) {
  rel <- basename(item$path)
  ext <- tolower(tools::file_ext(item$path))
  preview <- switch(
    ext,
    png = sprintf("<img src='%s' alt='%s'>", rel, escape(item$title)),
    jpg = sprintf("<img src='%s' alt='%s'>", rel, escape(item$title)),
    svg = sprintf("<img src='%s' alt='%s'>", rel, escape(item$title)),
    pdf = sprintf("<object data='%s' type='application/pdf' height='420'><a href='%s'>%s</a></object>", rel, rel, rel),
    html = sprintf("<iframe src='%s' title='%s' height='440'></iframe>", rel, escape(item$title)),
    sprintf("<a href='%s'>%s</a>", rel, rel)
  )
  note <- if (is.null(item$note)) "" else sprintf("<p class='note'>%s</p>", escape(item$note))
  sprintf(paste0(
    "<article><h3>%s</h3>%s<p class='meta'>%s</p>",
    "<details><summary>code</summary><pre>%s</pre></details>%s",
    "<p class='dl'><a href='%s'>open %s</a></p></article>"
  ), escape(item$title), preview, escape(item$meta), escape(item$code), note, rel, rel)
}

sections <- unique(vapply(items, `[[`, character(1), "section"))
body <- unlist(lapply(sections, function(section) {
  cards <- vapply(Filter(function(i) identical(i$section, section), items), card, character(1))
  c(sprintf("<section><h2>%s</h2>", escape(section)), cards, "</section>")
}))

env_table <- function(df) {
  head_row <- paste0("<tr>", paste0("<th>", escape(names(df)), "</th>", collapse = ""), "</tr>")
  rows <- apply(df, 1, function(r) {
    paste0("<tr>", paste0("<td>", escape(as.character(r)), "</td>", collapse = ""), "</tr>")
  })
  sprintf("<table>%s%s</table>", head_row, paste(rows, collapse = ""))
}

html <- c(
  "<!DOCTYPE html>",
  "<html lang='en'><head><meta charset='utf-8'>",
  sprintf("<title>ojothemes gallery — %s</title>", format(Sys.Date())),
  "<style>
     body { margin: 0 auto; max-width: 1180px; padding: 2rem 1.5rem 4rem;
            font: 15px/1.5 -apple-system, 'Segoe UI', Roboto, sans-serif; color: #222; }
     h1 { font-size: 1.9rem; margin: 0 0 .25rem; }
     .lede { color: #555; margin: 0 0 2rem; }
     h2 { font-size: 1.05rem; text-transform: uppercase; letter-spacing: .06em;
          color: #972421; border-bottom: 2px solid #eee; padding-bottom: .35rem;
          margin: 2.5rem 0 1rem; }
     article { border: 1px solid #e6e6e6; border-radius: 6px; padding: 1rem;
               margin: 0 0 1.25rem; background: #fff; }
     article h3 { margin: 0 0 .6rem; font-size: 1rem; }
     img, object, iframe { max-width: 100%; width: 100%; border: 1px solid #eee;
                           background: repeating-conic-gradient(#f3f3f3 0 25%, #fff 0 50%) 0 0/16px 16px; }
     img { width: auto; }
     .meta { font: 12px/1.5 ui-monospace, Menlo, monospace; color: #555; margin: .5rem 0 0; }
     .note { font-size: .82rem; color: #6b4b00; background: #fff6e0; border-left: 3px solid #f0b400;
             padding: .4rem .6rem; margin: .5rem 0 0; }
     details { margin-top: .5rem; }
     summary { cursor: pointer; font-size: .82rem; color: #555; }
     pre { font: 12px/1.45 ui-monospace, Menlo, monospace; background: #fafafa; padding: .6rem;
           overflow-x: auto; border-radius: 4px; }
     table { border-collapse: collapse; font-size: .85rem; margin: .5rem 0 1rem; }
     th, td { text-align: left; padding: .3rem .7rem; border-bottom: 1px solid #eee;
              font-family: ui-monospace, Menlo, monospace; }
     th { background: #fafafa; }
     .dl a { font-size: .8rem; color: #2f507f; }
   </style></head><body>",
  "<h1>ojothemes gallery</h1>",
  sprintf("<p class='lede'>Built from the working tree on %s by <code>dev/gallery.R</code> — %d artifacts. The metadata line under each one is read back out of the file, so it is what a consumer sees, not what the call asked for.</p>",
          format(Sys.time(), "%Y-%m-%d %H:%M"), length(items)),
  body,
  "<section><h2>Environment</h2>",
  "<h3>Font resolution</h3>",
  env_table(font_rows),
  "<p class='note'>Both OPI-prefixed aliases must resolve inside the package. A <code>FALSE</code> in the vendored column means an installed copy of the family has shadowed the vendored bytes on this machine.</p>",
  "<h3>Figure dimensions</h3>",
  env_table(dims_rows),
  "</section>",
  sprintf("<p class='meta'>R %s · ggplot2 %s · gt %s · ragg %s · systemfonts %s · %s</p>",
          getRversion(), packageVersion("ggplot2"), packageVersion("gt"),
          packageVersion("ragg"), packageVersion("systemfonts"), Sys.info()[["sysname"]]),
  "</body></html>"
)

manifest <- data.frame(
  file = basename(vapply(items, `[[`, character(1), "path")),
  section = vapply(items, `[[`, character(1), "section"),
  title = vapply(items, `[[`, character(1), "title"),
  backend = vapply(items, `[[`, character(1), "backend"),
  stringsAsFactors = FALSE
)
utils::write.csv(manifest, file.path(out_dir, "manifest.csv"), row.names = FALSE)

index <- file.path(out_dir, "index.html")
writeLines(html, index, useBytes = TRUE)

# Console summary, so a terminal-only run still reports the numbers.
cat("\n", strrep("-", 96), "\n", sep = "")
for (item in items) {
  note <- gsub("[[:space:]]+", " ", item$note %||% "")
  cat(sprintf("%-44s %-46s %s\n", substr(item$title, 1, 44), item$meta, substr(note, 1, 60)))
}
cat(strrep("-", 96), "\n", sep = "")
cat("artifacts:", length(items), "in", out_dir, "\n")
cat("open:", index, "\n")
