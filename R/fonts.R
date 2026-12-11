# Web-font plumbing for gt_opi(). The .woff2 faces are latin subsets built from
# the TTFs vendored in inst/fonts/ (inst/COPYRIGHTS records the exact command),
# so embedding a table needs no network, no fontconfig and no installed family.

# base64 of three faces is ~150 kB of string work over ~112 kB of reads; build it
# once per session and hand the same CSS to every table.
.ojothemes_state <- new.env(parent = emptyenv())

# 400 is table body text and 700 is what gt's "bold" resolves to on column
# labels, spanners and titles. 600 ships for cell styles that ask for semibold by
# name; nothing in the theme requests it yet, so browsers leave it unloaded.
ss3_woff2_files <- function() {
  c(`400` = "SourceSans3-latin-400.woff2",
    `600` = "SourceSans3-latin-600.woff2",
    `700` = "SourceSans3-latin-700.woff2")
}

# Families ojothemes has bytes for. Anything else can only be named, not
# embedded, so gt_opi() leaves it to whoever renders the table.
embeddable_families <- function() "Source Sans 3"

ss3_font_face_css <- function() {
  cached <- .ojothemes_state$font_face_css
  if (!is.null(cached)) return(cached)

  font_dir <- system.file("fonts", package = "ojothemes")
  if (!nzchar(font_dir)) return(NULL)

  files <- ss3_woff2_files()
  paths <- file.path(font_dir, files)
  if (!all(file.exists(paths))) return(NULL)

  faces <- character(length(files))
  for (i in seq_along(files)) {
    # linewidth = 0 keeps each data URI on one line. A raw newline inside url()
    # is legal CSS, but it turns a 50 kB rule into 660 lines of it.
    payload <- base64enc::base64encode(paths[[i]], linewidth = 0)
    faces[[i]] <- paste0(
      "@font-face{font-family:'", embeddable_families(), "';",
      "font-style:normal;font-weight:", names(files)[[i]], ";",
      "font-display:swap;",
      "src:url(\"data:font/woff2;base64,", payload, "\") format('woff2');}"
    )
  }

  .ojothemes_state$font_face_css <- paste(faces, collapse = "\n")
}

# gt scopes its own rules by the table id, but opt_css() text is emitted verbatim
# with no scoping at all, so an element selector like `table { ... }` would
# restyle every table in a document the moment a second one appeared. Setting the
# id ourselves (gt(id = )) is what makes it knowable: gt otherwise picks a random
# id only at render time. @font-face is the exception -- global by definition and
# impossible to scope -- but duplicate faces are deduplicated by the browser, so a
# second copy costs bytes rather than correctness.
ss3_table_css <- function(id, embed) {
  rules <- character()
  if (isTRUE(embed)) {
    face <- ss3_font_face_css()
    if (!is.null(face)) rules <- c(rules, face)
  }
  # gt already puts tabular figures on numeric columns; this rule extends them to
  # the whole table (stub, headers, source notes, character columns holding
  # numerals) so every digit shares one vertical grid. font-variant-numeric
  # inherits, so one rule on the table covers every cell in it.
  rules <- c(rules, paste0("#", id, " table{font-variant-numeric:tabular-nums;}"))
  paste(rules, collapse = "\n")
}

# Deterministic rather than random: knitting an unchanged document twice yields
# the same ids, so the HTML diffs. A session counter is unique within the
# document, which is all the scoping needs.
ojothemes_table_id <- function() {
  n <- .ojothemes_state$table_counter
  if (is.null(n)) n <- 0L
  n <- n + 1L
  .ojothemes_state$table_counter <- n
  paste0("ojothemes-table-", n)
}

# Typst has no CSS: opt_css() output is dropped on the floor, and a fallback
# stack cannot rescue anything because typst, not the browser, resolves the
# family. knitr::pandoc_to() names the format being rendered and returns NULL
# outside a knit, so non-knit callers get the HTML treatment.
is_typst_output <- function() {
  if (!requireNamespace("knitr", quietly = TRUE)) return(FALSE)
  out <- tryCatch(knitr::pandoc_to("typst"), error = function(e) FALSE)
  isTRUE(out)
}
