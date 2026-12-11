# A plot is enough for these tests: the point is the file that lands on disk,
# not the marks in it.
demo_save_plot <- function() {
  ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
}

# IHDR sits right behind the 8-byte PNG signature: 4 bytes of chunk length,
# "IHDR", then width and height as big-endian 4-byte integers. Reading them is
# the only way to assert the real pixel size rather than what we asked for.
png_dimensions <- function(path) {
  bytes <- readBin(path, "raw", n = 24L)
  expect_identical(bytes[1:8], as.raw(c(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a)))
  expect_identical(rawToChar(bytes[13:16]), "IHDR")

  readBin(bytes[17:24], "integer", n = 2L, size = 4L, endian = "big")
}

# Every test gets its own directory and removes it, so the suite leaves nothing
# behind.
local_plot_dir <- function(env = parent.frame()) {
  dir <- tempfile("ojothemes-save-")
  dir.create(dir)
  withr::defer(unlink(dir, recursive = TRUE, force = TRUE), envir = env)
  dir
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

test_that("PDF falls back with a warning about fontconfig", {
  dir <- local_plot_dir()
  out <- file.path(dir, "plot.pdf")

  expect_warning(
    ojo_save_plot(demo_save_plot(), out),
    "fontconfig"
  )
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
