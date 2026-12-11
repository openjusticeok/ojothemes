# Two things the fixture cannot show. vdiffr renders with ggplot2's default
# session theme, so anything applied through set_theme() -- which is how
# ojo_set_theme() works -- never reaches the SVG. And vdiffr rewrites font
# families to `sans`. So the theme is attached to the plot object explicitly
# below, and the typography and the geom defaults are asserted on theme_opi()
# and on ggplot_build() rather than on the fixture.

demo_theme_data <- function() {
  tibble::tibble(
    county = c("Tulsa", "Oklahoma"),
    variable1 = c(95, 85),
    variable2 = c(4.25, 3.12),
    variable3 = c("factor1", "factor2")
  )
}

built <- function(plot) ggplot2::ggplot_build(plot)$data[[1]]

test_that("theme_opi() carries the style guide typography", {
  th <- theme_opi()

  # subtitle: the registered semibold family, italic
  expect_equal(th$plot.subtitle$family, ss3_graphics_family_semibold)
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

test_that("theme_opi() is a plain ggplot2 theme, not a classed list", {
  th <- theme_opi()

  expect_true(inherits(th, "ggplot2::theme"))
  expect_s3_class(th, "theme")

  # the wrapper that smuggled the scales alongside the theme is gone, and with it
  # the `$.theme_opi` method that used to read through to the theme's elements
  expect_false(inherits(th, "theme_opi"))

  # elements read natively, and theme additions layer on top of a real theme
  expect_equal(th$plot.subtitle$family, ss3_graphics_family_semibold)
  expect_s3_class(th + ggplot2::theme(legend.position = "bottom"), "theme")
  expect_equal((th + ggplot2::theme(legend.position = "bottom"))$legend.position,
               "bottom")
})

test_that("the palettes live in the theme, not in pre-attached scales", {
  many <- data.frame(x = 1:8, y = 1:8, g = factor(letters[1:8]))

  colour_plot <- ggplot2::ggplot(many, ggplot2::aes(x, y, colour = g)) +
    ggplot2::geom_point() +
    theme_opi()
  fill_plot <- ggplot2::ggplot(many, ggplot2::aes(x, y, fill = g)) +
    ggplot2::geom_col() +
    theme_opi()

  # nothing is added to the plot's scale list: the theme supplies the palette
  expect_null(colour_plot$scales$get_scales("colour"))
  expect_null(colour_plot$scales$get_scales("fill"))

  # ... and it is the extended palette, not a five-colour subset
  expect_equal(unique(built(colour_plot)$colour), palette_opi_extended[1:8])
  expect_equal(unique(built(fill_plot)$fill), palette_opi_extended[1:8])
})

test_that("the continuous palette is the OPI blue ramp", {
  d <- data.frame(x = 1:2, y = c(0, 1))

  fill <- built(
    ggplot2::ggplot(d, ggplot2::aes(x, y, fill = y)) +
      ggplot2::geom_col() +
      theme_opi()
  )$fill

  # endpoints of the two-colour ramp the theme declares
  expect_equal(toupper(fill[1]), toupper(opi_blue_light))
  expect_equal(toupper(fill[2]), toupper(opi_blue))
})

# The theme's geom defaults are opt-in per mark family, so these tests pin both
# halves of that contract: the data marks are blue, and everything the root
# element reaches (type, labels, structural marks) stays ink on paper.

test_that("primary data marks draw in OPI blue with no ojo_set_theme() call", {
  d <- demo_theme_data()

  # bars: blue fill from the theme alone, and no outline, which would show as a
  # hairline once fill is mapped to a scale
  col_data <- built(
    ggplot2::ggplot(d, ggplot2::aes(variable3, variable1)) +
      ggplot2::geom_col() +
      theme_opi()
  )
  expect_equal(unique(col_data$fill), opi_blue)
  expect_true(all(is.na(col_data$colour)))

  # the package's own GeomColOPI gets there through `fill %||% accent` in its own
  # default_aes, so it needs no element of its own
  expect_equal(
    unique(built(
      ggplot2::ggplot(d, ggplot2::aes(variable3, variable1)) +
        geom_col() +
        theme_opi()
    )$fill),
    opi_blue
  )

  # geom.path carries line, step and freqpoly
  for (geom in list(ggplot2::geom_point(), ggplot2::geom_line(),
                    ggplot2::geom_step(), ggplot2::geom_path())) {
    expect_equal(
      unique(built(
        ggplot2::ggplot(d, ggplot2::aes(variable1, variable2, group = county)) +
          geom +
          theme_opi()
      )$colour),
      opi_blue
    )
  }

  # geom.area carries density, which keeps its ink outline
  density_data <- built(
    ggplot2::ggplot(d, ggplot2::aes(variable1)) +
      ggplot2::geom_density() +
      theme_opi()
  )
  expect_equal(unique(density_data$fill), opi_blue)
  expect_equal(unique(density_data$colour), opi_gray)
})

test_that("type and labels stay ink on paper", {
  d <- demo_theme_data()

  text_data <- built(
    ggplot2::ggplot(d, ggplot2::aes(variable3, variable1, label = variable1)) +
      ggplot2::geom_text() +
      theme_opi()
  )
  expect_equal(unique(text_data$family), ss3_graphics_family)
  expect_equal(unique(text_data$colour), opi_gray)

  label_data <- built(
    ggplot2::ggplot(d, ggplot2::aes(variable3, variable1, label = variable1)) +
      ggplot2::geom_label() +
      theme_opi()
  )
  expect_equal(unique(label_data$colour), opi_gray)
  expect_equal(unique(label_data$fill), "#FFFFFF")
})

test_that("structural marks stay neutral gray, not mark blue", {
  d <- demo_theme_data()

  # reference lines and errors are not data: blue would read as a series
  for (layer in list(
    ggplot2::geom_hline(yintercept = 90),
    ggplot2::geom_vline(xintercept = 1),
    ggplot2::geom_errorbar(ggplot2::aes(ymin = variable1 - 1,
                                       ymax = variable1 + 1))
  )) {
    expect_equal(
      unique(built(
        ggplot2::ggplot(d, ggplot2::aes(variable3, variable1)) +
          layer +
          theme_opi()
      )$colour),
      opi_gray
    )
  }

  # a smooth is accent (OPI blue) with a neutral ribbon, not a solid blue band
  smooth_data <- built(
    ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
      ggplot2::geom_smooth(method = "lm", formula = y ~ x) +
      theme_opi()
  )
  expect_equal(unique(smooth_data$colour), opi_blue)
  expect_false(any(toupper(smooth_data$fill) == toupper(opi_blue)))
})

test_that("filled marks keep their edge so no line vanishes into the fill", {
  d <- demo_theme_data()

  # the boxplot median and box edge are drawn in `colour`, so a blue-on-blue
  # outline would erase the median
  boxplot_data <- built(
    ggplot2::ggplot(d, ggplot2::aes(variable3, variable1)) +
      ggplot2::geom_boxplot() +
      theme_opi()
  )
  expect_equal(unique(boxplot_data$fill), opi_blue_light)
  expect_equal(unique(boxplot_data$colour), opi_gray)

  # crossbar's middle line has the same problem: paper fill, ink outline
  crossbar_data <- built(
    ggplot2::ggplot(
      d,
      ggplot2::aes(variable3, variable1,
                   ymin = variable1 - 1, ymax = variable1 + 1)
    ) +
      ggplot2::geom_crossbar() +
      theme_opi()
  )
  expect_equal(unique(crossbar_data$colour), opi_gray)
  expect_true(all(is.na(crossbar_data$fill)))

  # tiles and rects keep ggplot2's flat, outline-free default
  tile_data <- built(
    ggplot2::ggplot(d, ggplot2::aes(variable3, variable1, fill = variable1)) +
      ggplot2::geom_tile() +
      theme_opi()
  )
  expect_true(all(is.na(tile_data$colour)))
})

test_that("opi_subhead_text() degrades for other families", {
  expect_equal(opi_subhead_text()$family, ss3_graphics_family_semibold)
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

  # and an explicit scale wins over the theme's palette
  expect_equal(unique(built(colour_plot)$colour), palette_opi_extended[1:8])
})

test_that("theme_opi is stable", {
  vdiffr::expect_doppelganger("demo-theme_opi", {
    ggplot2::ggplot(
      demo_theme_data(),
      ggplot2::aes(x = variable1, y = variable2, group = variable3)
    ) +
      # no fill on the layer: the theme's geom defaults are what make the bars
      # OPI blue
      geom_col() +
      theme_opi()
  })
})
