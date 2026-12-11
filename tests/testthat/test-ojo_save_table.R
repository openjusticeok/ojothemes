# The table half of the persistence API. The HTML assertions are dependency-free;
# the raster ones need webshot2 and a browser, so they skip where neither is
# available -- but the metadata assertions they carry (IHDR/pHYs) run even then,
# through ojo_save_table()'s own stamping, which is the part we own.

has_webshot2 <- function() {
  requireNamespace("webshot2", quietly = TRUE) &&
    requireNamespace("chromote", quietly = TRUE) &&
    tryCatch(
      {
        chromote::find_chrome()
        TRUE
      },
      error = function(e) FALSE
    )
}

skip_if_no_browser <- function() {
  skip_if_not(has_webshot2(), "webshot2 and a headless browser are needed")
}

demo_table <- function(...) {
  gt_opi(head(mtcars[, 1:4]), title = "Motor trends", width = "full", ...)
}

local_table_dir <- function(env = parent.frame()) {
  dir <- tempfile("ojothemes-table-")
  dir.create(dir)
  withr::defer(unlink(dir, recursive = TRUE, force = TRUE), envir = env)
  dir
}

test_that("ojo_save_table() writes HTML into a directory it creates", {
  dir <- local_table_dir()
  out <- file.path(dir, "nested", "table.html")

  path <- ojo_save_table(demo_table(), "table.html", path = file.path(dir, "nested"))

  expect_identical(path, out)
  expect_true(file.exists(out))
  expect_true(inherits(path, "character"))
})

test_that("the returned path is invisible, so it does not print in a pipeline", {
  dir <- local_table_dir()

  expect_invisible(ojo_save_table(demo_table(), "t.html", path = dir))
})

test_that("embedded HTML is self-contained and carries the vendored faces", {
  dir <- local_table_dir()
  out <- file.path(dir, "t.html")
  ojo_save_table(demo_table(), "t.html", path = dir)

  html <- paste(readLines(out, warn = FALSE), collapse = "\n")

  expect_identical(lengths(regmatches(html, gregexpr("data:font/woff2;base64", html))), 4L)
  expect_identical(lengths(regmatches(html, gregexpr("https?://", html))), 0L)
  expect_true(grepl("ojothemes-table-", html))
})

test_that("the same table saves byte-identically twice", {
  dir <- local_table_dir()
  table <- demo_table()

  ojo_save_table(table, "a.html", path = dir)
  ojo_save_table(table, "b.html", path = dir)

  expect_identical(
    unname(tools::md5sum(file.path(dir, "a.html"))),
    unname(tools::md5sum(file.path(dir, "b.html")))
  )
})

test_that("a missing directory is an error unless create.dir is on", {
  dir <- local_table_dir()

  expect_error(
    ojo_save_table(demo_table(), "t.html", path = file.path(dir, "nope"),
                   create.dir = FALSE),
    "Cannot find directory"
  )
})

test_that("the swapped-argument guard names the fix", {
  dir <- local_table_dir()

  expect_error(ojo_save_table("t.html", demo_table()), "must be a gt table")
})

test_that("a filename without an extension is rejected", {
  dir <- local_table_dir()

  expect_error(ojo_save_table(demo_table(), "table", path = dir), "needs an extension")
})

test_that("a gt_group is rejected with a pointer to grp_pull()", {
  grp <- gt::gt_group(demo_table(), demo_table())
  dir <- local_table_dir()

  expect_error(ojo_save_table(grp, "t.html", path = dir), "gt_group")
})

test_that("PNG output is exactly the preset width at 2x, with physical DPI", {
  skip_if_no_browser()
  dir <- local_table_dir()

  full <- file.path(dir, "full.png")
  half <- file.path(dir, "half.png")
  ojo_save_table(demo_table(), "full.png", path = dir)
  ojo_save_table(gt_opi(head(mtcars[, 1:4]), title = "Motor trends", width = "half"),
                 "half.png", path = dir)

  full_meta <- png_meta(full)
  expect_identical(full_meta$width, 906L) # 453 CSS px at zoom 2
  expect_equal(full_meta$dpi, 192, tolerance = 0.02) # 96 * zoom
  expect_true(full_meta$has_phys)

  expect_identical(png_meta(half)$width, 430L) # 215 CSS px at zoom 2
})

test_that("a 1x table is half the pixels and says 96 dpi", {
  skip_if_no_browser()
  dir <- local_table_dir()
  ojo_save_table(demo_table(), "one.png", path = dir, zoom = 1)

  meta <- png_meta(file.path(dir, "one.png"))
  expect_identical(meta$width, 453L)
  expect_equal(meta$dpi, 96, tolerance = 0.02)
})

test_that("PDF output goes through the browser and lands on disk", {
  skip_if_no_browser()
  dir <- local_table_dir()
  ojo_save_table(demo_table(), "t.pdf", path = dir)

  expect_gt(file.size(file.path(dir, "t.pdf")), 1000)
})

test_that("stamping records the resolution without touching the pixels", {
  dir <- local_table_dir()
  path <- file.path(dir, "chart.png")
  ojo_save_plot(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point(),
                path, dpi = 96)
  skip_if_not_installed("png")

  before <- png_pixels(path)
  png_stamp_dpi(path, dpi = 300)

  # libpng rewrote the file; it must not have rewritten the image
  expect_identical(dim(png_pixels(path)), dim(before))
  expect_identical(png_pixels(path), before)

  # one pHYs chunk, at the value asked for, and the same colour type
  expect_equal(png_meta(path)$dpi, 300, tolerance = 0.02)
  expect_true(png_meta(path)$has_phys)
  expect_identical(png_meta(path)$colour_type, 2L)
})

test_that("an RGBA source stays RGBA when stamped", {
  dir <- local_table_dir()
  path <- file.path(dir, "clear.png")
  ojo_save_plot(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point(),
                path, dpi = 96, bg = FALSE)

  png_stamp_dpi(path, dpi = 192)

  expect_identical(png_meta(path)$colour_type, 6L)
  expect_equal(png_meta(path)$dpi, 192, tolerance = 0.02)
})

test_that("png_stamp_dpi() is idempotent", {
  dir <- local_table_dir()
  path <- file.path(dir, "chart.png")
  ojo_save_plot(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point(), path)

  png_stamp_dpi(path, dpi = 192)
  first <- unname(tools::md5sum(path))
  png_stamp_dpi(path, dpi = 192)

  expect_identical(unname(tools::md5sum(path)), first)
})

test_that("bg = FALSE makes a saved HTML table transparent", {
  dir <- local_table_dir()
  ojo_save_table(demo_table(), "clear.html", path = dir, bg = FALSE)

  html <- paste(readLines(file.path(dir, "clear.html"), warn = FALSE), collapse = "\n")

  # HTML writers reformat CSS, so compare with the whitespace taken out
  flat <- gsub("[[:space:]]", "", html)

  expect_true(grepl("background-color:transparent", flat, fixed = TRUE))
  # the page as well as the table, so the file is usable on any canvas
  expect_true(grepl("body{background-color:transparent", flat, fixed = TRUE))
})

test_that("a raster table keeps its own background and names the format", {
  skip_if_no_browser()
  dir <- local_table_dir()

  # Chromium's capture has no alpha channel, so the request has to be refused out
  # loud rather than silently producing an opaque file -- and the message has to
  # name the format the caller actually asked for
  expect_warning(
    ojo_save_table(demo_table(), "clear.png", path = dir, bg = FALSE),
    "A PNG table cannot carry transparency"
  )
  expect_true(file.exists(file.path(dir, "clear.png")))

  # printToPDF composites onto opaque white too, so PDF gets the same treatment
  expect_warning(
    ojo_save_table(demo_table(), "clear.pdf", path = dir, bg = FALSE),
    "A PDF table cannot carry transparency"
  )
  expect_true(file.exists(file.path(dir, "clear.pdf")))
})

test_that("a background colour reaches a PNG table", {
  skip_if_no_browser()
  skip_if_not_installed("png")
  dir <- local_table_dir()

  ojo_save_table(demo_table(), "tint.png", path = dir, bg = "#FFEEDD")

  pixels <- png::readPNG(file.path(dir, "tint.png"))
  hex <- sprintf("#%02X%02X%02X",
                 round(pixels[, , 1] * 255),
                 round(pixels[, , 2] * 255),
                 round(pixels[, , 3] * 255))

  # the tint is the dominant colour, so it reached the table and not just one cell
  expect_gt(sum(hex == "#FFEEDD"), 0.3 * length(hex))


  # width = "auto" carries no width mark at all: the attribute restore must not
  # assume both are present
  ojo_save_table(gt_opi(head(mtcars[, 1:4]), title = "T"), "auto-tint.png",
                path = dir, bg = "#FFEEDD")
  expect_true(file.exists(file.path(dir, "auto-tint.png")))

  # and the width preset still drives the crop, which depends on the attributes
  # gt rebuilt away in tab_options()
  expect_identical(png_meta(file.path(dir, "tint.png"))$width, 906L)
})
