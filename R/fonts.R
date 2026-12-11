# Web-font plumbing for gt_opi(). The .woff2 faces are latin subsets built from
# the TTFs vendored in inst/fonts/ (inst/COPYRIGHTS records the exact command),
# so embedding a table needs no network, no fontconfig and no installed family.

# base64 of four faces is ~200 kB of string work over ~145 kB of reads; build it
# once per session and hand the same CSS to every table.
.ojothemes_state <- new.env(parent = emptyenv())

#' Directory holding the vendored Source Sans 3 files
#'
#' @description
#' The TTFs and the latin `.woff2` subsets ojothemes ships, as an absolute path.
#' Point a typesetter at it when it resolves fonts itself and cannot see R's
#' graphics registry: `quarto --brand`/Typst (`typst compile --font-path`) and
#' anything else that wants the faces on disk rather than registered.
#'
#' @return A length-one character vector, or `""` when the installed package has
#' no `inst/fonts` (a source checkout that was never installed, say).
#' @examples
#' ojo_font_dir()
#' list.files(ojo_font_dir(), pattern = "\\.ttf$")
#' @export
ojo_font_dir <- function() {
  system.file("fonts", package = "ojothemes")
}

# The faces a browser needs for a gt table. 400 is body text, 700 is what gt's
# "bold" resolves to on column labels, spanners and titles, and the 600 pair
# covers styles that ask for semibold by name -- gt_base()'s subtitle is italic,
# and the semibold italic is also what the registered "Source Sans 3 SemiBold"
# family hands to ggplot. Nothing in the theme requests weight 600 yet, so
# browsers leave those two unloaded until something does.
ss3_web_faces <- function() {
  data.frame(
    file = c("SourceSans3-latin-400.woff2",
             "SourceSans3-latin-600.woff2",
             "SourceSans3-latin-600-italic.woff2",
             "SourceSans3-latin-700.woff2"),
    weight = c(400L, 600L, 600L, 700L),
    style = c("normal", "normal", "italic", "normal"),
    stringsAsFactors = FALSE
  )
}

# Families ojothemes has bytes for. Anything else can only be named, not
# embedded, so gt_opi() leaves it to whoever renders the table. The canonical
# name is what gt_opi() uses: @font-face in the table's CSS overrides an installed
# copy, so the browser renders our bytes whatever the OS has. The OPI-prefixed
# alias is what R's graphics devices use, for the reason in
# ss3_registered_families().
embeddable_families <- function() c("Source Sans 3", ss3_graphics_family)

# The family name R graphics devices resolve the vendored files under. The prefix
# is deliberate: systemfonts::register_font() refuses to replace a family that is
# installed on the system, so registering the canonical name on a machine that has
# Source Sans 3 in Font Book or /usr/share/fonts silently renders from the OS copy
# -- different bytes, different glyph metrics, different line wrapping. A name no
# OS ships cannot be shadowed.
ss3_graphics_family <- "OPI Source Sans 3"
ss3_graphics_family_semibold <- "OPI Source Sans 3 SemiBold"

# The families whose plain face is the semibold weight, under both naming schemes.
ss3_semibold_families <- function() {
  c(ss3_graphics_family_semibold, "Source Sans 3 SemiBold")
}

ss3_semibold_parents <- function() {
  c(ss3_graphics_family, "Source Sans 3")
}

ss3_font_face_css <- function(family = "Source Sans 3") {
  key <- paste0("font_face_css_", family)
  cached <- .ojothemes_state[[key]]
  if (!is.null(cached)) return(cached)

  font_dir <- ojo_font_dir()
  if (!nzchar(font_dir)) return(NULL)

  faces <- ss3_web_faces()
  paths <- file.path(font_dir, faces$file)
  if (!all(file.exists(paths))) return(NULL)

  blocks <- character(nrow(faces))
  for (i in seq_len(nrow(faces))) {
    # linewidth = 0 keeps each data URI on one line. A raw newline inside url()
    # is legal CSS, but it turns a 50 kB rule into 660 lines of it.
    payload <- base64enc::base64encode(paths[[i]], linewidth = 0)
    blocks[[i]] <- paste0(
      "@font-face{font-family:'", family, "';",
      "font-style:", faces$style[[i]], ";",
      "font-weight:", faces$weight[[i]], ";",
      "font-display:swap;",
      "src:url(\"data:font/woff2;base64,", payload, "\") format('woff2');}"
    )
  }

  css <- paste(blocks, collapse = "\n")
  .ojothemes_state[[key]] <- css
  css
}

# The families .onLoad() registers, and the vendored file behind each slot. The
# names are the OPI-prefixed aliases (see ss3_graphics_family); .onLoad() also
# makes a best-effort attempt at the canonical names, so user code that asks for
# "Source Sans 3" still gets the vendored faces where the OS has none.
#
# register_font() takes a weight *slot*, not a weight axis, so a 600 face cannot
# sit inside the regular family next to the 400/700 pair without shadowing one of
# them; the semibold faces get their own family name instead. Within it, plain is
# the semibold weight, so `family = "OPI Source Sans 3 SemiBold"` is how a plot
# asks for 600.
ss3_registered_families <- function() {
  list(
    "OPI Source Sans 3" = c(plain = "SourceSans3-Regular.ttf",
                            bold = "SourceSans3-Bold.ttf",
                            italic = "SourceSans3-Italic.ttf",
                            bolditalic = "SourceSans3-BoldItalic.ttf"),
    "OPI Source Sans 3 SemiBold" = c(plain = "SourceSans3-Semibold.ttf",
                                     bold = "SourceSans3-Bold.ttf",
                                     italic = "SourceSans3-SemiboldItalic.ttf",
                                     bolditalic = "SourceSans3-BoldItalic.ttf")
  )
}

# The canonical name behind an alias, for the best-effort compat registration.
ss3_compat_family <- function(family) sub("^OPI ", "", family)

# Faces we can embed in an SVG. svglite resolves the family through systemfonts and
# then writes the *font file's own* family name plus weight/style axes into the SVG
# ("Source Sans 3" with `font-weight: 600; font-style: italic` for a subtitle set
# in the semibold alias), so the @font-face rules have to declare that canonical
# name. Our OPI-prefixed alias exists for device-side resolution and never reaches
# the file.
ss3_svg_faces <- function() {
  faces <- ss3_web_faces()
  faces$family <- "Source Sans 3"
  faces
}

# Which vendored faces a plot asks for. A partial theme only carries the elements
# it sets, so the session theme fills in the rest. A plot that names a family we
# have no bytes for gets no rules at all rather than a payload it will not use.
plot_uses_vendored_font <- function(plot) {
  collect <- function(theme) {
    if (is.null(theme)) return(character())
    families <- unlist(
      lapply(unclass(theme), function(element) {
        tryCatch(element$family, error = function(e) NULL)
      }),
      use.names = FALSE
    )
    unique(families[!is.na(families) & nzchar(families)])
  }

  declared <- collect(plot$theme)
  if (length(declared) == 0L) declared <- collect(ggplot2::theme_get())
  # nothing asks for a family anywhere: theme_grey()'s empty family string is the
  # common case, and embedding faces nothing will use is 200 kB of dead weight
  if (length(declared) == 0L) return(FALSE)

  known <- c(ss3_semibold_parents(), ss3_semibold_families())
  any(declared %in% known)
}

# svglite wants a font_face() per weight/style, with the font data itself in the
# rule. Passing the .woff2 path would emit a reference to a file on this machine.
ss3_svg_web_fonts <- function(plot) {
  if (!plot_uses_vendored_font(plot)) return(NULL)

  font_dir <- ojo_font_dir()
  if (!nzchar(font_dir)) return(NULL)

  faces <- ss3_svg_faces()
  rules <- list()
  for (i in seq_len(nrow(faces))) {
    path <- file.path(font_dir, faces$file[[i]])
    if (!file.exists(path)) next
    payload <- base64enc::base64encode(path, linewidth = 0)
    rules[[length(rules) + 1L]] <- svglite::font_face(
      family = faces$family[[i]],
      woff2 = paste0("data:font/woff2;base64,", payload),
      weight = faces$weight[[i]],
      style = faces$style[[i]]
    )
  }

  if (length(rules) == 0L) NULL else rules
}

register_ss3_family <- function(name, faces, font_dir) {
  # file.path() drops names, and the slots are looked up by name below
  paths <- file.path(font_dir, faces)
  names(paths) <- names(faces)
  if (!all(file.exists(paths))) return(invisible(FALSE))

  tryCatch(
    {
      systemfonts::register_font(name = name,
                                 plain = paths[["plain"]],
                                 bold = paths[["bold"]],
                                 italic = paths[["italic"]],
                                 bolditalic = paths[["bolditalic"]])
      invisible(TRUE)
    },
    error = function(e) {
      # register_font() refuses to shadow an existing family. Benign when the OS
      # or an earlier load already provides it, so only complain when the family
      # is available from neither source.
      available <- c(systemfonts::system_fonts()$family,
                     systemfonts::registry_fonts()$family)
      if (!name %in% available) {
        warning("ojothemes: could not register ", name, " (",
                conditionMessage(e),
                "); plots will fall back to the default sans.",
                call. = FALSE)
      }
      invisible(FALSE)
    }
  )
}

# gt scopes its own rules by the table id, but opt_css() text is emitted verbatim
# with no scoping at all, so an element selector like `table { ... }` would
# restyle every table in a document the moment a second one appeared. Setting the
# id ourselves (gt(id = )) is what makes it knowable: gt otherwise picks a random
# id only at render time. @font-face is the exception -- global by definition and
# impossible to scope -- but duplicate faces are deduplicated by the browser, so a
# second copy costs bytes rather than correctness.
ss3_table_css <- function(id, embed, family = "Source Sans 3") {
  rules <- character()
  if (isTRUE(embed)) {
    face <- ss3_font_face_css(family)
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
