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
