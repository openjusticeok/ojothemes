# The presets are the style guide's figure sizes, in pixels at 96 dpi. These are
# the numbers ojo_save_plot() writes, ojo_knitr_setup() puts in a chunk, and
# anything laying a document out has to agree with.

test_that("the presets are the style guide sizes at 96 dpi", {
  expect_equal(ojo_plot_dims("standard", dpi = 96), c(width = 700, height = 400))
  expect_equal(ojo_plot_dims("wide", dpi = 96), c(width = 1000, height = 400))
  expect_equal(ojo_plot_dims("tall", dpi = 96), c(width = 700, height = 500))
})

test_that("the 192 dpi default is exactly double the 96 dpi preset", {
  for (size in c("standard", "wide", "tall")) {
    expect_equal(ojo_plot_dims(size, dpi = 192), 2 * ojo_plot_dims(size, dpi = 96))
  }
})

test_that("inches are the pixels divided by the dpi", {
  for (size in c("standard", "wide", "tall")) {
    expect_equal(ojo_plot_dims(size, dpi = 192, units = "in"),
                 ojo_plot_dims(size, dpi = 192) / 192)
  }
  # 700x400 px at 96 dpi is the same physical figure whatever the output dpi
  expect_equal(ojo_plot_dims("standard", dpi = 96, units = "in"),
               c(width = 700 / 96, height = 400 / 96))
})

test_that("dpi aliases resolve the way ggsave() resolves them", {
  expect_equal(ojo_plot_dims("standard", dpi = "retina"),
               ojo_plot_dims("standard", dpi = 320))
  expect_equal(ojo_plot_dims("standard", dpi = "print"),
               ojo_plot_dims("standard", dpi = 300))
  expect_equal(ojo_plot_dims("standard", dpi = "screen"),
               ojo_plot_dims("standard", dpi = 72))
})

test_that("a size or dpi that is not a preset is an error", {
  expect_error(ojo_plot_dims("enormous"), class = "error")
  expect_error(ojo_plot_dims("standard", dpi = "huge"), class = "rlang_error")
  expect_error(ojo_plot_dims("standard", units = "furlongs"), class = "error")
})

test_that("ojo_knitr_setup() sets the chunk options a saved figure uses", {
  skip_if_not_installed("knitr")
  old <- knitr::opts_chunk$get()
  withr::defer(knitr::opts_chunk$set(old))

  returned <- ojo_knitr_setup("wide", dpi = 192)

  inches <- ojo_plot_dims("wide", dpi = 192, units = "in")
  expect_equal(knitr::opts_chunk$get("dev"), "ragg_png")
  expect_equal(knitr::opts_chunk$get("dpi"), 192)
  expect_equal(knitr::opts_chunk$get("fig.width"), unname(inches[["width"]]))
  expect_equal(knitr::opts_chunk$get("fig.height"), unname(inches[["height"]]))
  # knitr doubles the pixel dimensions for "retina-ready" HTML output unless this
  # is reset, which would undo the preset
  expect_equal(knitr::opts_chunk$get("fig.retina"), 1)

  expect_type(returned, "list")
  expect_equal(returned$dev, "ragg_png")
})

test_that("ojo_knitr_setup() honours an explicit device", {
  skip_if_not_installed("knitr")
  old <- knitr::opts_chunk$get()
  withr::defer(knitr::opts_chunk$set(old))

  ojo_knitr_setup("standard", dev = "png")

  expect_equal(knitr::opts_chunk$get("dev"), "png")
})
