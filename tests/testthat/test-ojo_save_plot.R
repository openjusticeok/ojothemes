# A plot is enough for these tests: the point is the file that lands on disk,
# not the marks in it.
demo_save_plot <- function() {
  ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
}

# cairo_pdf() resolves fonts through fontconfig rather than R's registry, and says
# so. One helper so a new PDF test cannot assert wording that drifts from the
# warning in ojo_save_plot().
pdf_warning_pattern <- function() {
  "fontconfig"
}

has_pdf_device <- function() {
  isTRUE(capabilities("cairo"))
}

# helper-png.R holds the shared reader: png_dimensions() for a bare IHDR read and
# png_meta() for dimensions plus the pHYs resolution.
png_dimensions <- function(path) {
  meta <- png_meta(path)
  as.integer(c(meta$width, meta$height))
}

test_that("explicit dimensions land at the exact pixel size", {
  dir <- local_plot_dir()
  out <- file.path(dir, "explicit.png")

  ojo_save_plot(demo_save_plot(), out, width = 4, height = 3, units = "in", dpi = 96)
  expect_identical(png_dimensions(out), c(384L, 288L))

  # same inches at double the dpi is double the pixels
  ojo_save_plot(demo_save_plot(), out, width = 4, height = 3, units = "in", dpi = 192)
  expect_identical(png_dimensions(out), c(768L, 576L))
})

test_that("presets double cleanly at the default 2x dpi", {
  dir <- local_plot_dir()

  presets <- list(
    standard = c(1400L, 800L),
    wide = c(2000L, 800L),
    tall = c(1400L, 1000L)
  )

  for (name in names(presets)) {
    out <- file.path(dir, paste0(name, ".png"))
    ojo_save_plot(demo_save_plot(), out, size = name)
    expect_identical(png_dimensions(out), presets[[name]], label = name)
  }

  # at 1x they are the sizes the spec quotes
  out <- file.path(dir, "standard-1x.png")
  ojo_save_plot(demo_save_plot(), out, size = "standard", dpi = 96)
  expect_identical(png_dimensions(out), c(700L, 400L))
})

test_that("an explicit axis overrides the preset for that axis only", {
  dir <- local_plot_dir()
  out <- file.path(dir, "mixed.png")

  # standard height (400px at 96dpi = 4.17in), explicit width in inches
  ojo_save_plot(demo_save_plot(), out, size = "standard",
                width = 10, units = "in", dpi = 96)
  expect_identical(png_dimensions(out), c(960L, 400L))
})

test_that("units are honoured for explicit dimensions", {
  dir <- local_plot_dir()
  out <- file.path(dir, "cm.png")

  ojo_save_plot(demo_save_plot(), out, width = 2.54, height = 2.54, units = "cm", dpi = 100)
  expect_identical(png_dimensions(out), c(100L, 100L))
})

test_that("ojo_save_plot() returns the written path, invisibly", {
  dir <- local_plot_dir()

  # path is joined on, which is what tar_target(format = "file") needs
  result <- ojo_save_plot(demo_save_plot(), "chart.png", path = dir)
  expect_identical(result, file.path(dir, "chart.png"))
  expect_true(file.exists(result))

  expect_invisible(ojo_save_plot(demo_save_plot(), file.path(dir, "quiet.png")))
})

test_that("create.dir makes the target directory when it is missing", {
  dir <- local_plot_dir()
  nested <- file.path(dir, "inst", "plots")

  expect_message(
    result <- ojo_save_plot(demo_save_plot(), "chart.png", path = nested),
    "Created directory"
  )
  expect_true(dir.exists(nested))
  expect_true(file.exists(result))
})

test_that("a swapped argument fails with a pointer in the right direction", {
  dir <- local_plot_dir()

  expect_error(
    ojo_save_plot("chart.png", demo_save_plot()),
    "takes the plot first"
  )
  expect_error(
    ojo_save_plot("chart.png", file.path(dir, "x.png")),
    "must be a plot, not a file name"
  )
})

test_that("PDF falls back with a warning that names the mechanism", {
  skip_if_not(has_pdf_device(), "no PDF device on this build")
  dir <- local_plot_dir()
  out <- file.path(dir, "plot.pdf")

  expect_warning(ojo_save_plot(demo_save_plot(), out), pdf_warning_pattern())
  expect_true(file.exists(out))
})

test_that("the device closure works when bg is not forwarded", {
  dir <- local_plot_dir()
  out <- file.path(dir, "no-bg.png")

  # ggsave() always passes bg, so only a direct call catches a formal default
  # like `bg = bg`, which fails with "recursive default argument reference"
  device <- agg_device(ragg::agg_png, dpi = 96, default_bg = "white", scaling = 1)
  expect_error(device(filename = out, width = 2, height = 1), NA)
  # ggsave() closes the device itself; a direct call has to, or the PNG is never
  # finalised and the file is unreadable
  grDevices::dev.off()

  expect_identical(png_dimensions(out), c(192L, 96L))
})

test_that("SVG output carries the vendored family", {
  skip_if_not_installed("svglite")
  dir <- local_plot_dir()
  out <- file.path(dir, "plot.svg")

  ojo_save_plot(demo_save_plot() + theme_opi(), out)
  svg <- paste(readLines(out, warn = FALSE), collapse = " ")

  expect_match(svg, "<svg", fixed = TRUE)
  # svglite resolves through the registry .onLoad() writes to, so the family is
  # named in the vector output rather than embedded like the css path
  expect_match(svg, "Source Sans 3", fixed = TRUE)
})

test_that("an unknown extension is refused", {
  dir <- local_plot_dir()

  expect_error(
    ojo_save_plot(demo_save_plot(), file.path(dir, "plot.xyz")),
    "Can't save to"
  )
})

test_that("bg = TRUE keeps the white page and bg = FALSE is transparent", {
  dir <- local_plot_dir()
  opaque <- file.path(dir, "opaque.png")
  clear <- file.path(dir, "clear.png")
  plot <- demo_save_plot() + theme_opi()

  ojo_save_plot(plot, opaque, size = "standard", dpi = 96, bg = TRUE)
  ojo_save_plot(plot, clear, size = "standard", dpi = 96, bg = FALSE)

  # the theme paints an opaque page, so without ojo_save_plot() overriding
  # plot.background the file would be RGB and identical to the white one
  expect_identical(png_meta(opaque)$colour_type, 2L)
  expect_identical(png_meta(clear)$colour_type, 6L)
  expect_false(identical(png_pixels(opaque), png_pixels(clear)))

  skip_if_not_installed("png")
  alpha <- png::readPNG(clear)[, , 4]
  # the page is transparent; the marks and type are not
  expect_gt(sum(alpha == 0), 0.5 * length(alpha))
  expect_equal(min(alpha), 0)
})

test_that("the default background is the opaque page", {
  dir <- local_plot_dir()
  ojo_save_plot(demo_save_plot() + theme_opi(), file.path(dir, "default.png"),
                size = "standard", dpi = 96)

  expect_identical(png_meta(file.path(dir, "default.png"))$colour_type, 2L)
})

test_that("NA and 'transparent' are synonyms for bg = FALSE", {
  dir <- local_plot_dir()
  plot <- demo_save_plot() + theme_opi()

  ojo_save_plot(plot, file.path(dir, "false.png"), size = "standard", dpi = 96, bg = FALSE)
  ojo_save_plot(plot, file.path(dir, "na.png"), size = "standard", dpi = 96, bg = NA)
  ojo_save_plot(plot, file.path(dir, "transparent.png"), size = "standard", dpi = 96,
                bg = "transparent")

  expect_identical(png_pixels(file.path(dir, "na.png")),
                   png_pixels(file.path(dir, "false.png")))
  expect_identical(png_pixels(file.path(dir, "transparent.png")),
                   png_pixels(file.path(dir, "false.png")))
})

test_that("a colour is passed through to the canvas", {
  dir <- local_plot_dir()
  path <- file.path(dir, "tinted.png")
  ojo_save_plot(demo_save_plot() + theme_opi() +
                  ggplot2::theme(plot.background = ggplot2::element_rect(fill = "#FFEEDD")),
                path, size = "standard", dpi = 96, bg = "#FFEEDD")

  expect_identical(png_meta(path)$colour_type, 2L)
})


test_that("PDF output renders UTF-8 text instead of failing on it", {
  skip_if_not(has_pdf_device(), "no PDF device on this build")
  dir <- local_plot_dir()
  out <- file.path(dir, "chart.pdf")
  plot <- demo_save_plot() +
    ggplot2::labs(title = "Evictions — café, ø, ü") +
    theme_opi()

  # cairo cannot see the vendored faces -- it goes through fontconfig, not R's
  # registry -- and says so. What it must not do is fail, which is what pdf() did
  # on an unregistered family.
  expect_warning(ojo_save_plot(plot, out), pdf_warning_pattern())

  expect_true(file.exists(out))
  expect_gt(file.size(out), 1000)
})

test_that("SVG embeds the faces it names, and can be told not to", {
  dir <- local_plot_dir()
  plot <- demo_save_plot() + theme_opi()

  embedded <- file.path(dir, "embedded.svg")
  plain <- file.path(dir, "plain.svg")
  ojo_save_plot(plot, embedded, size = "standard", embed_fonts = TRUE)
  ojo_save_plot(plot, plain, size = "standard", embed_fonts = FALSE)

  svg <- paste(readLines(embedded, warn = FALSE), collapse = "\n")
  bare <- paste(readLines(plain, warn = FALSE), collapse = "\n")

  # one rule per face gt_opi() would embed: regular, semibold, semibold italic and
  # bold, under the family name svglite writes into the text elements (the font
  # file's own name, not the OPI-prefixed alias the device resolved)
  expect_identical(lengths(regmatches(svg, gregexpr("@font-face", svg))), 4L)
  expect_true(grepl("data:font/woff2;base64", svg, fixed = TRUE))
  expect_equal(
    unique(unlist(regmatches(svg, gregexpr('font-family: "[^"]+"', svg)))),
    'font-family: "Source Sans 3"'
  )

  # without embedding the family is still named, but nothing carries its bytes
  expect_identical(lengths(regmatches(bare, gregexpr("@font-face", bare))), 0L)
  expect_true(grepl("Source Sans 3", bare, fixed = TRUE))
  expect_gt(file.size(embedded), 10 * file.size(plain))
})

test_that("weight and style carry the semibold subtitle, not a second family", {
  dir <- local_plot_dir()
  path <- file.path(dir, "subtitle.svg")
  ojo_save_plot(demo_save_plot() + ggplot2::labs(subtitle = "Sub") + theme_opi(),
                path, size = "standard")

  svg <- paste(readLines(path, warn = FALSE), collapse = "\n")
  subtitle <- regmatches(svg, gregexpr("<text[^>]*font-weight: 600[^>]*>", svg))[[1]]

  expect_gte(length(subtitle), 1L)
  expect_true(all(grepl("Source Sans 3", subtitle, fixed = TRUE)))
  expect_true(all(grepl("font-style: italic", subtitle, fixed = TRUE)))
})

test_that("an unregistered family in the plot gets no @font-face rule", {
  dir <- local_plot_dir()
  path <- file.path(dir, "inter.svg")
  ojo_save_plot(demo_save_plot() + ggplot2::theme(text = ggplot2::element_text(family = "Inter")),
                path, size = "standard")

  svg <- paste(readLines(path, warn = FALSE), collapse = "\n")
  expect_identical(lengths(regmatches(svg, gregexpr("@font-face", svg))), 0L)
})

test_that("a plot with no theme embeds only when the session theme is OPI", {
  dir <- local_plot_dir()
  old <- ggplot2::get_theme()
  withr::defer(ggplot2::set_theme(old))

  # theme_grey() asks for no family at all, so there are no faces to embed
  ggplot2::set_theme(ggplot2::theme_grey())
  grey <- file.path(dir, "grey.svg")
  ojo_save_plot(demo_save_plot(), grey, size = "standard")
  expect_identical(
    lengths(regmatches(paste(readLines(grey, warn = FALSE), collapse = "\n"),
                       gregexpr("@font-face", paste(readLines(grey, warn = FALSE), collapse = "\n")))),
    0L
  )

  # with the theme set, the same plot gets the faces the theme asks for
  ggplot2::set_theme(theme_opi())
  opi <- file.path(dir, "opi.svg")
  ojo_save_plot(demo_save_plot(), opi, size = "standard")
  svg <- paste(readLines(opi, warn = FALSE), collapse = "\n")
  expect_identical(lengths(regmatches(svg, gregexpr("@font-face", svg))), 4L)
})

test_that("transparency clears the panel too, not just the page", {
  dir <- local_plot_dir()
  skip_if_not_installed("png")

  # theme_bw() paints an opaque panel; clearing only plot.background would leave
  # an opaque data rectangle inside a transparent margin
  bw <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() +
    ggplot2::theme_bw()
  clear <- file.path(dir, "bw-clear.png")
  ojo_save_plot(bw, clear, size = "standard", dpi = 96, bg = FALSE)

  alpha <- png::readPNG(clear)[, , 4]
  expect_gt(sum(alpha == 0), 0.5 * length(alpha))

  # the centre of the panel is background, so it has to be transparent as well
  centre <- alpha[round(nrow(alpha) / 2), round(ncol(alpha) / 2)]
  expect_equal(centre, 0)
})

test_that("a transparent request on JPEG warns instead of lying", {
  dir <- local_plot_dir()

  # JPEG has no alpha channel and ragg ignores `background` for it entirely
  expect_warning(
    ojo_save_plot(demo_save_plot() + theme_opi(), file.path(dir, "clear.jpg"),
                  size = "standard", dpi = 96, bg = FALSE),
    "JPEG has no alpha channel"
  )
  expect_warning(
    ojo_save_plot(demo_save_plot() + theme_opi(), file.path(dir, "tint.jpg"),
                  size = "standard", dpi = 96, bg = "#FFEEDD"),
    "ignores"
  )

  # the file is still written, and the default white background stays quiet
  expect_silent(
    ojo_save_plot(demo_save_plot() + theme_opi(), file.path(dir, "plain.jpg"),
                  size = "standard", dpi = 96)
  )
  expect_true(file.exists(file.path(dir, "plain.jpg")))
})

test_that("the PDF device follows what the build can actually do", {
  # cairo is the only PDF device ojo_save_plot() routes to, and it names the
  # registry it reads rather than R's
  expect_warning(device <- pdf_device(cairo = TRUE), "fontconfig")
  expect_true(is.function(device))

  # no PDF device at all: say so and point at the format that always works
  expect_error(pdf_device(cairo = FALSE), "needs a PDF device")
})

test_that("the theme draws with the canonical family name", {
  # no private alias: the name in the theme, and the name the layer draws with,
  # are the ones an installed copy answers to, so cairo and a browser resolve the
  # same family the rest of the package asks for
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg, label = cyl)) +
    ggplot2::geom_text() +
    theme_opi()

  resolved <- ggplot2::theme_get() + plot$theme
  expect_equal(ggplot2::calc_element("text", resolved)$family, "Source Sans 3")
  expect_equal(ggplot2::calc_element("plot.subtitle", resolved)$family,
               "Source Sans 3 SemiBold")
  expect_equal(ggplot2::calc_element("geom", resolved)$family, "Source Sans 3")

  drawn <- function(p) unique(ggplot2::ggplot_build(p)$data[[1]]$family)
  expect_equal(drawn(plot), "Source Sans 3")
})
