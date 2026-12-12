# vdiffr rewrites font families to `sans` in the SVGs it writes, and renders
# with the default session theme, so a fixture cannot show which typeface (or
# theme) a plot asked for. These tests are the real check that .onLoad() put the
# vendored families in front of the graphics devices.

test_that("Source Sans 3 resolves after the namespace loads", {
  matched <- systemfonts::match_fonts("Source Sans 3")

  expect_true(file.exists(matched$path))
  expect_match(basename(matched$path), "SourceSans3", ignore.case = TRUE)
})

test_that("the bold face resolves separately from the regular one", {
  bold <- systemfonts::match_fonts("Source Sans 3", weight = "bold")

  expect_true(file.exists(bold$path))
  expect_match(basename(bold$path), "SourceSans3-Bold", ignore.case = TRUE)
})

test_that("the semibold family resolves its italic face", {
  italic <- systemfonts::match_fonts("Source Sans 3 SemiBold", italic = TRUE)

  expect_true(file.exists(italic$path))
  expect_match(basename(italic$path), "SourceSans3-SemiboldItalic", ignore.case = TRUE)
})

test_that("the semibold family's plain face is the semibold one", {
  plain <- systemfonts::match_fonts("Source Sans 3 SemiBold")

  expect_true(file.exists(plain$path))
  expect_match(basename(plain$path), "SourceSans3-Semibold\\.ttf$", ignore.case = TRUE)
})

test_that("the faces .onLoad registers are shipped with the package", {
  font_dir <- ojo_font_dir()
  faces <- unlist(ss3_registered_families(), use.names = FALSE)

  expect_true(nzchar(font_dir))
  expect_true(all(file.exists(file.path(font_dir, faces))))
})

test_that("ojo_font_dir() is the directory the faces resolve from", {
  expect_identical(ojo_font_dir(), system.file("fonts", package = "ojothemes"))
  expect_true(dir.exists(ojo_font_dir()))
  # the helper exists so a typesetter can be pointed at these exact files
  expect_setequal(
    list.files(ojo_font_dir(), pattern = "\\.ttf$"),
    c("SourceSans3-Regular.ttf", "SourceSans3-Bold.ttf", "SourceSans3-Italic.ttf",
      "SourceSans3-BoldItalic.ttf", "SourceSans3-Semibold.ttf",
      "SourceSans3-SemiboldItalic.ttf")
  )
})

test_that("the embeddable faces ship as real woff2", {
  font_dir <- ojo_font_dir()
  faces <- ss3_web_faces()
  paths <- file.path(font_dir, faces$file)

  expect_length(paths, 4)
  expect_true(all(file.exists(paths)))
  for (path in paths) {
    expect_identical(readBin(path, "raw", 4L), charToRaw("wOF2"))
  }
})

test_that("the CSS covers the four weight/style pairs a table needs", {
  css <- ss3_font_face_css()
  pairs <- regmatches(css, gregexpr("font-style:[a-z]+;font-weight:[0-9]+", css))[[1]]

  expect_length(pairs, 4)
  expect_setequal(
    pairs,
    c("font-style:normal;font-weight:400", "font-style:normal;font-weight:600",
      "font-style:italic;font-weight:600", "font-style:normal;font-weight:700")
  )
})

test_that("the embedded payload decodes back to the shipped woff2 bytes", {
  css <- ss3_font_face_css()
  payloads <- regmatches(css, gregexpr("base64,[A-Za-z0-9+/=]+", css))[[1]]

  expect_length(payloads, 4)

  faces <- ss3_web_faces()
  paths <- file.path(ojo_font_dir(), faces$file)
  for (i in seq_along(payloads)) {
    decoded <- base64enc::base64decode(sub("^base64,", "", payloads[[i]]))
    expect_identical(decoded, readBin(paths[[i]], "raw", n = file.size(paths[[i]])))
  }
})

test_that("the face CSS is built once and reused", {
  first <- ss3_font_face_css()

  expect_identical(ss3_font_face_css(), first)
  expect_identical(first, .ojothemes_state$font_face_css)
})

# svglite names the family but ships no bytes, so an SVG opened on a machine
# without Source Sans 3 re-lays-out its textLength-pinned text in a fallback sans.
# The rules here are what the file needs to render as it was drawn.
test_that("an SVG gets one @font-face rule per weight/style the theme asks for", {
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
    ggplot2::geom_point() +
    ggplot2::theme(text = ggplot2::element_text(family = "Source Sans 3"))

  rules <- ss3_svg_web_fonts(plot)
  # svglite::font_face() returns a classed character vector, one rule each
  css <- unlist(rules, use.names = FALSE)

  expect_length(rules, 4)
  expect_s3_class(rules[[1]], "font_face")
  expect_match(css, 'font-family: "Source Sans 3"', all = TRUE)
  expect_setequal(
    paste(sub(".*font-weight: ([0-9]+).*", "\\1", css),
          sub(".*font-style: ([a-z]+).*", "\\1", css)),
    c("400 normal", "600 normal", "600 italic", "700 normal")
  )
})

test_that("a plot that asks for none of our faces embeds nothing", {
  plain <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
    ggplot2::geom_point() +
    ggplot2::theme_bw()

  # theme_grey()'s empty family string is the common case; embedding faces the
  # plot will not use is 200 kB of dead weight
  expect_null(ss3_svg_web_fonts(plain))
  expect_false(plot_uses_vendored_font(plain))
})

test_that("a partial theme is resolved against the session theme", {
  withr::defer(ggplot2::set_theme(ggplot2::theme_get()))
  ggplot2::set_theme(
    ggplot2::theme_grey() + ggplot2::theme(text = ggplot2::element_text(family = "Source Sans 3"))
  )

  partial <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()

  expect_true(plot_uses_vendored_font(partial))
})

# Registration lives in .onLoad(), not .onAttach(), so a session that only ever
# touches ojothemes:: must still get the fonts. That distinction is invisible
# from inside an already-loaded test session, hence the subprocess.
run_fresh_session <- function(lines) {
  installed <- Filter(
    function(lib) file.exists(file.path(lib, "ojothemes", "DESCRIPTION")),
    .libPaths()
  )
  if (length(installed) == 0) return(NA_character_)

  script <- tempfile(fileext = ".R")
  on.exit(unlink(script))
  writeLines(c(
    'if (!requireNamespace("ojothemes", quietly = TRUE)) { cat("PKG-MISSING"); quit(save = "no") }',
    'stopifnot(!"package:ojothemes" %in% search())',
    lines
  ), script)

  out <- suppressWarnings(
    system2(file.path(R.home("bin"), "Rscript"),
            c("--vanilla", shQuote(script)),
            stdout = TRUE, stderr = FALSE)
  )
  paste(out, collapse = " ")
}

test_that("a namespaced-only session resolves the font without library()", {
  skip_on_cran()
  out <- run_fresh_session(
    'cat(basename(systemfonts::match_fonts("Source Sans 3")$path))'
  )
  skip_if(is.na(out), "ojothemes is not installed in a library path (pkgload dev session)")
  skip_if(grepl("PKG-MISSING", out), "the child session could not load ojothemes")

  expect_match(out, "SourceSans3", ignore.case = TRUE)
})

test_that("a namespaced-only session resolves the semibold italic face", {
  skip_on_cran()
  out <- run_fresh_session(
    'cat(basename(systemfonts::match_fonts("Source Sans 3 SemiBold", italic = TRUE)$path))'
  )
  skip_if(is.na(out), "ojothemes is not installed in a library path (pkgload dev session)")
  skip_if(grepl("PKG-MISSING", out), "the child session could not load ojothemes")

  expect_match(out, "SourceSans3-SemiboldItalic", ignore.case = TRUE)
})
