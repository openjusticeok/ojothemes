# In ggplot2 4.0 a bare plot takes its colours and its typeface from the session
# theme, so setting the theme is enough to restyle everything, which leaves
# ojo_set_theme() nothing to mutate globally.
# What it used to do was overwrite ggplot2's geom prototypes with update_geom_defaults()
# and set the ggplot2.discrete.* options, and neither of those is restorable by
# putting the theme back.

# The session theme outlives a failed expectation, so every test that sets one
# registers this first.
local_restore_theme <- function(env = parent.frame()) {
  old <- ggplot2::get_theme()
  withr::defer(ggplot2::set_theme(old), envir = env)
  invisible(old)
}

# The layers a caller actually gets out of ggplot2, with no theme of their own:
# whatever the session theme is, is what they look like.
layer_defaults <- function() {
  d <- data.frame(x = c("a", "b"), y = c(1, 2), lab = c("1", "2"), g = c("a", "b"))

  build <- function(plot, cols) {
    data <- ggplot2::ggplot_build(plot)$data[[1]]
    unique(data[, cols, drop = FALSE])
  }

  list(
    col = build(
      ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_col(),
      c("fill", "colour")
    ),
    text = build(
      ggplot2::ggplot(d, ggplot2::aes(x, y, label = lab)) + ggplot2::geom_text(),
      c("family", "colour")
    ),
    point = build(
      ggplot2::ggplot(d, ggplot2::aes(y, x)) + ggplot2::geom_point(),
      c("colour", "fill")
    ),
    line = build(
      ggplot2::ggplot(d, ggplot2::aes(y, x, group = g)) + ggplot2::geom_line(),
      "colour"
    )
  )
}

test_that("ojo_set_theme() sets the session theme and returns the previous one", {
  local_restore_theme()
  before <- ggplot2::get_theme()

  result <- withVisible(ojo_set_theme())

  # the documented restore pattern is `old <- ojo_set_theme()`, so the old theme
  # has to come back, invisibly
  expect_false(result$visible)
  expect_identical(result$value, before)

  # the session theme is the OPI one now: a plot that asks for nothing gets OPI
  # blue marks and Source Sans 3 type
  opi <- layer_defaults()
  expect_equal(unique(opi$col$fill), opi_blue)
  expect_equal(unique(opi$text$family), ss3_graphics_family)
  expect_equal(unique(opi$text$colour), opi_gray)
  expect_equal(unique(opi$point$colour), opi_blue)
  expect_equal(unique(opi$line$colour), opi_blue)

  # base_size is still plumbed through to the theme
  ggplot2::set_theme(result$value)
  ojo_set_theme(base_size = 10)
  expect_equal(ggplot2::get_theme()$text$size, 10)
})

test_that("putting the old theme back restores ggplot2's defaults completely", {
  local_restore_theme()
  before <- layer_defaults()

  old <- ojo_set_theme()
  expect_false(identical(layer_defaults(), before))

  ggplot2::set_theme(old)
  expect_identical(layer_defaults(), before)

  # the geom prototypes kept their from_theme() indirection instead of being
  # overwritten with the OPI family and colour
  expect_true(rlang::is_quosure(ggplot2::GeomText$default_aes$family))
  expect_true(rlang::is_quosure(ggplot2::GeomBar$default_aes$fill))

  # and no scale options were left behind
  expect_null(getOption("ggplot2.discrete.colour"))
  expect_null(getOption("ggplot2.discrete.fill"))
  expect_null(getOption("ggplot2.continuous.colour"))
  expect_null(getOption("ggplot2.continuous.fill"))
})

test_that("ojo_set_theme() only knows the opi theme", {
  expect_error(ojo_set_theme(theme = "ojo"), "must be one of")
  expect_error(ojo_set_theme(theme = "tok"), "must be one of")
})
