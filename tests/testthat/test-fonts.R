# The vdiffr fixtures cannot guard this: vdiffr renders every plot with its own
# normalised font metrics, so a theme's typeface and sizes never reach the SVG
# (a base_size 30 theme still snapshots at 11px). These tests are the real check
# that .onLoad() put the vendored family in front of the graphics devices.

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

test_that("the faces .onLoad registers are shipped with the package", {
  font_dir <- system.file("fonts", package = "ojothemes")
  faces <- c("SourceSans3-Regular.ttf", "SourceSans3-Bold.ttf",
             "SourceSans3-Italic.ttf", "SourceSans3-BoldItalic.ttf")

  expect_true(nzchar(font_dir))
  expect_true(all(file.exists(file.path(font_dir, faces))))
})

# Registration lives in .onLoad(), not .onAttach(), so a session that only ever
# touches ojothemes:: must still get the font. That distinction is invisible from
# inside an already-loaded test session, hence the subprocess.
test_that("a namespaced-only session resolves the font without library()", {
  skip_on_cran()
  installed <- Filter(
    function(lib) file.exists(file.path(lib, "ojothemes", "DESCRIPTION")),
    .libPaths()
  )
  skip_if(length(installed) == 0,
          "ojothemes is not installed in a library path (pkgload dev session)")

  script <- tempfile(fileext = ".R")
  on.exit(unlink(script))
  writeLines(c(
    'if (!requireNamespace("ojothemes", quietly = TRUE)) { cat("PKG-MISSING"); quit(save = "no") }',
    'stopifnot(!"package:ojothemes" %in% search())',
    'invisible(ojothemes::theme_opi())',
    'cat(basename(systemfonts::match_fonts("Source Sans 3")$path))'
  ), script)

  out <- suppressWarnings(
    system2(file.path(R.home("bin"), "Rscript"),
            c("--vanilla", shQuote(script)),
            stdout = TRUE, stderr = FALSE)
  )
  out <- paste(out, collapse = " ")
  skip_if(grepl("PKG-MISSING", out), "the child session could not load ojothemes")

  expect_match(out, "SourceSans3", ignore.case = TRUE)
})
