# The parity gate, on the Linux side of it. Everything here is measured from the
# bytes on disk: pixel dimensions from IHDR, physical resolution from pHYs, and
# pixel identity from the compressed IDAT stream. That is what makes the numbers
# comparable across macOS and Linux without a reference-image corpus: the
# assertions are exact, so the same test file either passes on both platforms or
# names the platform that drifted.

test_that("every preset lands on its documented pixel size at 1x and 2x", {
  dir <- local_plot_dir()
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()

  expected <- list(
    standard = c(700L, 400L),
    wide = c(1000L, 400L),
    tall = c(700L, 500L)
  )

  for (size in names(expected)) {
    one <- file.path(dir, paste0(size, "-1x.png"))
    two <- file.path(dir, paste0(size, "-2x.png"))
    ojo_save_plot(plot, one, size = size, dpi = 96)
    ojo_save_plot(plot, two, size = size, dpi = 192)

    meta_1x <- png_meta(one)
    meta_2x <- png_meta(two)

    expect_identical(c(meta_1x$width, meta_1x$height), expected[[size]], label = size)
    # the 2x file is exactly twice the 1x file, not approximately
    expect_identical(meta_2x$width, 2L * meta_1x$width, label = size)
    expect_identical(meta_2x$height, 2L * meta_1x$height, label = size)

    # and each carries the resolution it was rendered at
    expect_equal(meta_1x$dpi, 96, tolerance = 0.02, label = paste(size, "1x"))
    expect_equal(meta_2x$dpi, 192, tolerance = 0.02, label = paste(size, "2x"))
  }
})

test_that("ojo_plot_dims() agrees with what ojo_save_plot() writes", {
  dir <- local_plot_dir()
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()

  for (dpi in c(96, 192)) {
    dims <- ojo_plot_dims("wide", dpi = dpi)
    path <- file.path(dir, paste0("wide-", dpi, ".png"))
    ojo_save_plot(plot, path, size = "wide", dpi = dpi)

    meta <- png_meta(path)
    expect_identical(unname(dims[["width"]]), as.numeric(meta$width))
    expect_identical(unname(dims[["height"]]), as.numeric(meta$height))
  }

  # inches are the same figure at the resolution, which is what devices receive
  expect_equal(ojo_plot_dims("standard", dpi = 192, units = "in"),
               ojo_plot_dims("standard", dpi = 192) / 192)
})

test_that("an explicit px axis is absolute while the preset axis scales", {
  dir <- local_plot_dir()
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()

  # 1400 px is 1400 px whatever the resolution; the preset height doubles with dpi
  ojo_save_plot(plot, file.path(dir, "96.png"), size = "standard",
                width = 1400, units = "px", dpi = 96)
  ojo_save_plot(plot, file.path(dir, "192.png"), size = "standard",
                width = 1400, units = "px", dpi = 192)

  expect_identical(png_meta(file.path(dir, "96.png"))$width, 1400L)
  expect_identical(png_meta(file.path(dir, "192.png"))$width, 1400L)
  expect_identical(png_meta(file.path(dir, "96.png"))$height, 400L)
  expect_identical(png_meta(file.path(dir, "192.png"))$height, 800L)
})

test_that("scaling changes the drawn content, not the pixel dimensions", {
  dir <- local_plot_dir()
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()

  # ragg's `scaling` multiplies text and line weights at a fixed canvas. Anyone
  # reading it as supersampling would expect the dimensions to grow with it.
  ojo_save_plot(plot, file.path(dir, "plain.png"), size = "standard", dpi = 96)
  ojo_save_plot(plot, file.path(dir, "scaled.png"), size = "standard", dpi = 96,
                scaling = 2)

  plain <- png_meta(file.path(dir, "plain.png"))
  scaled <- png_meta(file.path(dir, "scaled.png"))

  expect_identical(scaled$width, plain$width)
  expect_identical(scaled$height, plain$height)
  expect_false(identical(png_pixels(file.path(dir, "plain.png")),
                         png_pixels(file.path(dir, "scaled.png"))))
})

test_that("same inputs render the same pixels", {
  dir <- local_plot_dir()
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg, colour = factor(cyl))) +
    ggplot2::geom_point() + theme_opi()

  # A pixel-identical repeat render is the local half of the cross-OS check: if
  # this fails on one platform, the other platform's comparison is meaningless.
  ojo_save_plot(plot, file.path(dir, "a.png"), size = "standard")
  ojo_save_plot(plot, file.path(dir, "b.png"), size = "standard")

  expect_identical(png_pixels(file.path(dir, "a.png")), png_pixels(file.path(dir, "b.png")))
})

test_that("the SVG keeps the figure's aspect ratio and names the vendored family", {
  dir <- local_plot_dir()
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() + theme_opi()
  path <- file.path(dir, "chart.svg")
  ojo_save_plot(plot, path, size = "standard")

  svg <- paste(readLines(path, warn = FALSE), collapse = "\n")
  box <- as.numeric(strsplit(
    sub(".*viewBox='([^']+)'.*", "\\1", svg), "[ ]"
  )[[1]][3:4])

  # 700 x 400 px at 96 dpi is 525 x 300 pt, so the ratio has to survive
  expect_equal(box, c(525, 300), tolerance = 1e-6)
  expect_true(grepl("Source Sans 3", svg, fixed = TRUE))
})

test_that("knitr chunks match ojo_save_plot() exactly", {
  skip_if_not_installed("knitr")
  dir <- local_plot_dir()

  old_chunks <- knitr::opts_chunk$get()
  old_knit <- knitr::opts_knit$get("base.dir")
  on.exit({
    do.call(knitr::opts_chunk$set, old_chunks)
    knitr::opts_knit$set(base.dir = old_knit)
  }, add = TRUE)

  knitr::opts_knit$set(base.dir = dir)
  knitr::opts_chunk$set(fig.path = "figure/")
  ojo_knitr_setup("standard", dpi = 192)

  rmd <- file.path(dir, "figure.Rmd")
  writeLines(c(
    "```{r, echo = FALSE}",
    "ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()",
    "```"
  ), rmd)
  knitr::knit(rmd, output = file.path(dir, "figure.md"), quiet = TRUE)

  chunk_png <- list.files(file.path(dir, "figure"), pattern = "\\.png$",
                          full.names = TRUE)[1]
  reference <- file.path(dir, "reference.png")
  ojo_save_plot(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point(),
                reference, size = "standard", dpi = 192)

  expect_identical(png_meta(chunk_png)[c("width", "height", "dpi")],
                   png_meta(reference)[c("width", "height", "dpi")])
})

test_that("the vendored bytes are what the graphics devices resolve", {
  # This is the font half of cross-OS parity: match_fonts() has to point into the
  # package for both naming schemes, whatever the machine has installed. If a
  # machine ships Source Sans 3, systemfonts would have refused to replace it and
  # the canonical name would resolve elsewhere -- the alias cannot be shadowed.
  for (family in c(ss3_graphics_family, ss3_graphics_family_semibold)) {
    resolved <- systemfonts::match_fonts(family)$path
    expect_true(grepl("SourceSans3", basename(resolved)), label = family)
    expect_true(grepl(ojo_font_dir(), resolved, fixed = TRUE), label = family)
  }

  # and the resolved file is byte-for-byte the one the package ships
  faces <- ss3_registered_families()[[ss3_graphics_family]]
  shipped <- file.path(ojo_font_dir(), faces)
  expect_true(all(file.exists(shipped)))
  expect_identical(
    unname(tools::md5sum(systemfonts::match_fonts(ss3_graphics_family)$path)),
    unname(tools::md5sum(file.path(ojo_font_dir(), faces[["plain"]])))
  )
})

test_that("a saved figure carries the pHYs ragg wrote, not a Chromium default", {
  dir <- local_plot_dir()
  path <- file.path(dir, "chart.png")
  ojo_save_plot(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
                  ggplot2::geom_point() + theme_opi(), path, size = "standard", dpi = 192)

  meta <- png_meta(path)

  expect_true(meta$has_phys)
  expect_equal(meta$dpi, 192, tolerance = 0.02)
  expect_identical(meta$colour_type, 2L) # opaque RGB: no alpha channel spent
})
