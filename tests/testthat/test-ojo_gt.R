# as_raw_html(inline_css = FALSE) keeps opt_css() rules as rules, so the
# selectors can be asserted rather than their inlined result.
gt_opi_html <- function(...) {
  as.character(gt::as_raw_html(gt_opi(...), inline_css = FALSE))
}

demo_table_data <- function() {
  tibble::tibble(county = c("Tulsa", "Oklahoma"),
                 variable1 = c(95, 85),
                 variable2 = c(4.25, 3.12),
                 variable3 = c("factor1", "factor2"))
}

# vdiffr is useless here: a gt table is HTML, not grid graphics, so
# write_svg() emits 0 bytes and the fixture can never fail. Assert on the markup.
test_that("gt_opi returns a gt table with the OPI styles applied", {
  table <- gt_opi(
    demo_table_data(),
    title = "A demo table",
    subtitle = "Towards beauty in our tables",
    analyst_name = "Brancen Gregory",
    source = ojo_source_text("oscn"),
    embed_fonts = FALSE
  )

  expect_s3_class(table, "gt_tbl")

  html <- as.character(gt::as_raw_html(table, inline_css = FALSE))
  # the red rule beside the title is the theme's signature, not a gt default
  expect_match(html, paste0("10px solid ", opi_red), fixed = TRUE)
  # column labels upper-cased by gt_base()
  expect_match(html, "text-transform: uppercase", fixed = TRUE)
  expect_match(html, "Towards beauty in our tables", fixed = TRUE)
  expect_match(html, "Brancen Gregory", fixed = TRUE)
})

test_that("the title and subtitle carry the style guide typography", {
  html <- gt_opi_html(demo_table_data(),
                      title = "A demo table",
                      subtitle = "Towards beauty in our tables",
                      embed_fonts = FALSE,
                      id = "typography")

  title_cell <- regmatches(
    html, regexpr('<td[^>]*class="gt_heading gt_title[^"]*"[^>]*>', html)
  )
  subtitle_cell <- regmatches(
    html, regexpr('<td[^>]*class="gt_heading gt_subtitle[^"]*"[^>]*>', html)
  )

  # title: style-guide red, bold, left
  expect_match(title_cell, "color: #972421", fixed = TRUE)
  expect_match(title_cell, "font-weight: bold", fixed = TRUE)
  expect_match(title_cell, "text-align: left", fixed = TRUE)

  # subtitle: gray, weight 600, italic -- the pair the vendored 600 italic covers
  expect_match(subtitle_cell, "color: #595959", fixed = TRUE)
  expect_match(subtitle_cell, "font-weight: 600", fixed = TRUE)
  expect_match(subtitle_cell, "font-style: italic", fixed = TRUE)
})

test_that("body, labels and notes use the style guide gray", {
  html <- gt_opi_html(demo_table_data(),
                      analyst_name = "Brancen Gregory",
                      source = ojo_source_text("oscn"),
                      embed_fonts = FALSE)

  # table.font.color is what body cells, source notes and footnotes inherit
  expect_match(html, "color: #595959", fixed = TRUE)
  expect_false(grepl("#333333", html, fixed = TRUE))
})

test_that("width presets render 453px and 215px", {
  expect_match(gt_opi_html(demo_table_data(), embed_fonts = FALSE, width = "full"),
               "width: 453px", fixed = TRUE)
  expect_match(gt_opi_html(demo_table_data(), embed_fonts = FALSE, width = "half"),
               "width: 215px", fixed = TRUE)

  # ... is applied last, so an explicit table.width replaces the preset
  override <- gt_opi_html(demo_table_data(), embed_fonts = FALSE,
                          width = "full", table.width = gt::px(600))
  expect_match(override, "width: 600px", fixed = TRUE)
  expect_false(grepl("width: 453px", override, fixed = TRUE))
})

test_that("embed_fonts = TRUE inlines all four vendored faces", {
  html <- gt_opi_html(demo_table_data(), embed_fonts = TRUE)

  expect_length(regmatches(html, gregexpr("@font-face", html, fixed = TRUE))[[1]], 4)
  for (weight in c("400", "600", "700")) {
    expect_match(html, paste0("font-weight: ", weight), fixed = TRUE)
  }
  # the semibold italic is the only italic face embedded
  expect_match(html, "font-style: italic", fixed = TRUE)
  expect_match(html, "data:font/woff2;base64,", fixed = TRUE)
  # gt's CSS pipeline reformats the rules, so match the declaration, not the
  # bytes we handed it.
  expect_match(html, 'format("woff2")', fixed = TRUE)

  # The whole point of embedding: nothing is fetched at view time.
  expect_false(grepl("fonts.googleapis.com", html, fixed = TRUE))
  expect_false(grepl("fonts.gstatic.com", html, fixed = TRUE))
})

test_that("embed_fonts = FALSE spends nothing on the font payload", {
  html <- gt_opi_html(demo_table_data(), embed_fonts = FALSE)

  expect_false(grepl("@font-face", html, fixed = TRUE))
  expect_false(grepl("base64", html, fixed = TRUE))
  # 11 kB with the CSS alone against ~164 kB with the faces inlined.
  expect_lt(nchar(html), 50 * 1024)
})

test_that("each table scopes its CSS to its own id", {
  first <- gt_opi_html(demo_table_data(), embed_fonts = FALSE)
  second <- gt_opi_html(demo_table_data(), embed_fonts = FALSE)
  id_first <- regmatches(first, regexpr("ojothemes-table-[0-9]+", first))
  id_second <- regmatches(second, regexpr("ojothemes-table-[0-9]+", second))

  expect_false(identical(id_first, id_second))
  # gt reformats opt_css() text into a block, so match declaration, not bytes
  scoped_rule <- function(id) paste0("#", id, " table\\s*\\{\\s*font-variant-numeric")
  expect_match(first, scoped_rule(id_first))
  # The second table's rule must not restyle the first.
  expect_false(grepl(scoped_rule(id_second), first))
})

test_that("id = pins the anchor the CSS hangs off", {
  html <- gt_opi_html(demo_table_data(), embed_fonts = FALSE, id = "my-table")

  expect_match(html, 'id="my-table"', fixed = TRUE)
  expect_match(html, "#my-table table", fixed = TRUE)
})

test_that("... is forwarded to tab_options()", {
  html <- gt_opi_html(demo_table_data(), embed_fonts = FALSE,
                      table.width = gt::px(500))

  expect_match(html, "500px", fixed = TRUE)
})

test_that("Typst output drops the CSS and the fallback stack", {
  local_mocked_bindings(is_typst_output = function() TRUE, .package = "ojothemes")

  html <- gt_opi_html(demo_table_data(), embed_fonts = TRUE, id = "typst-table")

  # typst discards opt_css() output, so none should be paid for. gt's own rules
  # are id-scoped too, hence matching the declaration rather than the selector.
  expect_false(grepl("@font-face", html, fixed = TRUE))
  expect_false(grepl("#typst-table table\\s*\\{\\s*font-variant-numeric", html))
  # bare family, no CSS fallbacks for a renderer that cannot read them
  expect_match(html, "font-family: 'Source Sans 3'", fixed = TRUE)
  expect_false(grepl("system-ui", html, fixed = TRUE))
})

test_that("table type is the theme's type scale, in points", {
  html <- gt_opi_html(demo_table_data(), title = "T", subtitle = "S",
                      source = "ocdc", embed_fonts = FALSE)
  sizes <- unique(unlist(regmatches(html, gregexpr("font-size: [0-9.]+pt", html))))

  # every size is set explicitly, in points, so gt cannot fall back to its own
  # 125% / 85% / 90% relative overrides
  expect_setequal(sizes, c("font-size: 17.6pt", "font-size: 12.65pt",
                           "font-size: 11pt", "font-size: 9.35pt"))

  # and they are the points the plot resolves to: 11 pt base times the shared
  # scale. CSS and ragg both put a point at 4/3 px at 96 dpi, which is what makes
  # a table and a figure sit at the same glyph height in a document.
  theme_sizes <- vapply(
    c("plot.title", "plot.subtitle", "text", "plot.caption"),
    function(element) ggplot2::calc_element(element, theme_opi())$size,
    numeric(1)
  )
  expect_equal(unname(theme_sizes), c(17.6, 12.65, 11, 9.35))
})

test_that("font_size is one knob over the whole table", {
  html <- gt_opi_html(demo_table_data(), title = "T", embed_fonts = FALSE,
                      font_size = 22)
  sizes <- unique(unlist(regmatches(html, gregexpr("font-size: [0-9.]+pt", html))))

  expect_setequal(sizes, c("font-size: 35.2pt", "font-size: 25.3pt",
                           "font-size: 22pt", "font-size: 18.7pt"))
})

test_that("every entry point defaults to the same base size", {
  # the defaults are the symbol `opi_base_size`, so evaluate it where it lives
  default_of <- function(f, arg) eval(formals(f)[[arg]], environment(f))

  expect_identical(default_of(theme_opi, "base_size"), 11)
  expect_identical(default_of(gt_base, "font_size"), 11)
  expect_identical(default_of(gt_opi, "font_size"), 11)
  expect_identical(default_of(ojo_set_theme, "base_size"), 11)
})
