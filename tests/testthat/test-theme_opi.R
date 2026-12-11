# Two things the fixture cannot show. vdiffr renders with ggplot2's default
# session theme, so theming applied through theme_set() -- which is how
# ojo_set_theme() works -- never reaches the SVG: the previous fixture drew
# theme_grey's 11px base and only looked OPI because ojo_set_theme() had also set
# geom default colours. And vdiffr rewrites font families to `sans`. So the theme
# is attached to the plot object explicitly below, and the typography is asserted
# on the theme object rather than on the fixture.

demo_theme_data <- function() {
  tibble::tibble(
    county = c("Tulsa", "Oklahoma"),
    variable1 = c(95, 85),
    variable2 = c(4.25, 3.12),
    variable3 = c("factor1", "factor2")
  )
}

test_that("theme_opi() carries the style guide typography", {
  th <- theme_opi()

  # subtitle: the registered semibold family, italic
  expect_equal(th$plot.subtitle$family, "Source Sans 3 SemiBold")
  expect_equal(th$plot.subtitle$face, "italic")
  expect_equal(th$plot.subtitle$colour, opi_gray)
  expect_equal(th$plot.subtitle$hjust, 0)

  # title: bold, style-guide red, left
  expect_equal(th$plot.title$face, "bold")
  expect_equal(th$plot.title$colour, opi_red)
  expect_equal(th$plot.title$hjust, 0)
  expect_equal(th$plot.title.position, "plot")

  # base text, axes and caption: regular weight, style-guide gray
  expect_equal(th$text$colour, opi_gray)
  expect_equal(th$text$face, "plain")
  expect_equal(th$axis.title$face, "plain")
  expect_equal(th$plot.caption$face, "plain")
  expect_equal(th$plot.caption$hjust, 0)
  expect_equal(th$plot.caption.position, "plot")

  # legend: top, left, no title
  expect_equal(th$legend.position, "top")
  expect_equal(th$legend.justification, "left")
  expect_s3_class(th$legend.title, "element_blank")

  # white page, no outline
  expect_equal(th$plot.background$fill, "#FFFFFF")
  expect_true(is.na(th$plot.background$colour))
})

test_that("theme_opi() still brings the scales when added to a plot", {
  plot <- ggplot2::ggplot(
    demo_theme_data(),
    ggplot2::aes(variable1, variable2, colour = variable3)
  ) +
    ggplot2::geom_point() +
    theme_opi()

  # the class lets `$` read through to the theme while `+` still sees a list
  expect_equal(plot$theme$plot.subtitle$family, "Source Sans 3 SemiBold")
  expect_false(is.null(plot$scales$get_scales("colour")))
  expect_false(is.null(plot$scales$get_scales("fill")))
})

test_that("opi_subhead_text() degrades for other families", {
  expect_equal(opi_subhead_text()$family, "Source Sans 3 SemiBold")
  expect_equal(opi_subhead_text("Source Sans 3")$family, "Source Sans 3 SemiBold")
  expect_equal(opi_subhead_text("Source Sans 3")$face, "italic")

  # no registered semibold family for anything else: italic only
  expect_equal(opi_subhead_text("Inter")$family, "Inter")
  expect_equal(opi_subhead_text("Inter")$face, "italic")

  expect_equal(opi_subhead_text("Source Sans 3", colour = "#123456")$colour, "#123456")
})

test_that("the palettes are the guide's five and fourteen", {
  expect_length(palette_opi_main, 5)
  expect_length(palette_opi_extended, 14)
  expect_identical(palette_opi_main, palette_opi_extended[1:5])
  expect_equal(palette_opi_main[3], "#972421")
})

test_that("scale_*_opi() still works past the five core colours", {
  many <- data.frame(x = 1:8, y = 1:8, g = factor(letters[1:8]))

  colour_plot <- ggplot2::ggplot(many, ggplot2::aes(x, y, colour = g)) +
    ggplot2::geom_point() +
    scale_color_opi()
  fill_plot <- ggplot2::ggplot(many, ggplot2::aes(x, g, fill = g)) +
    ggplot2::geom_col() +
    scale_fill_opi()

  # a five-colour palette would fail here with "Insufficient values"
  expect_silent(ggplot2::ggplot_build(colour_plot))
  expect_silent(ggplot2::ggplot_build(fill_plot))
})

test_that("theme_opi is stable", {
  vdiffr::expect_doppelganger("demo-theme_opi", {
    ggplot2::ggplot(
      demo_theme_data(),
      ggplot2::aes(x = variable1, y = variable2, group = variable3)
    ) +
      # fill set on the layer rather than via ojo_set_theme(): that helper mutates
      # ggplot2's global geom defaults, which would leak into any ggplot test that
      # runs after this one
      geom_col(fill = opi_blue) +
      # explicit, so the fixture does not depend on theme_set() side effects
      theme_opi()
  })
})
