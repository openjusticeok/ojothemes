#' gt_base Function
#'
#' @param data A data frame to be converted into a gt table.
#' @param title Optional. A title for the table. Default is NA.
#' @param subtitle Optional. A subtitle for the table. Default is NA.
#' @param font_size The font size for the table. Default is 14.
#' @param format_cols Should gt::fmt_auto() be applied to all cols?
#' @param analyst_name The name of the analyst to credit in the footnote
#' @param source The source / domain of the data
#' @param id Optional. Passed to [gt::gt()] as `id`. Defaults to `NULL`, in which
#'   case gt assigns a random id; `gt_opi()` supplies a session-unique
#'   `ojothemes-table-N` so the CSS it injects has a known anchor.
#'
#' @return A gt table based on the input data frame with specified modifications.
#' @examples
#' \dontrun{
#' gt_base(data = mtcars, title = "Motor Trend Car Road Tests", subtitle = "From mtcars")
#' }
#' @export
#'
gt_base <- function(data,
                    title = NA, subtitle = NA,
                    font_size = 14,
                    format_cols = TRUE,
                    analyst_name = NA, source = NA,
                    id = NULL
){
  x <- data |>
    gt::gt(id = id) |>
    gt::cols_label_with(
      columns = dplyr::everything(),
      fn = snakecase::to_title_case
    ) |>
    gt::tab_options(
      heading.align = "left",
      column_labels.border.top.style = "none",
      table.border.top.style = "none",
      column_labels.border.bottom.width = 3,
      heading.border.bottom.style = "none",
      data_row.padding = gt::px(7),
      column_labels.font.size = gt::px(font_size),
      table.border.bottom.style = "none",
      # body cells, source notes and footnotes inherit this
      table.font.color = opi_gray
    ) |>
    gt::tab_options(
      column_labels.font.size = "medium",
      table.font.size = "medium",
      heading.title.font.size = "medium",
      heading.subtitle.font.size = "small"
    ) |>
    # Bold / uppercase column names
    gt::tab_style(
      style = gt::cell_text(color = opi_gray,
                            transform = "uppercase",
                            weight = "bold"),
      locations = gt::cells_column_labels(tidyselect::everything())
    ) |>
    # Bold / big / left title
    gt::tab_style(
      style = list(
        gt::cell_text(weight = "bold",
                      align = "left",
                      size = gt::px(font_size * 2))
      ),
      locations = gt::cells_title(groups = "title")
    ) |>
    # Semibold italic subtitle, one step down in size
    gt::tab_style(
      style = list(
        gt::cell_text(weight = 600,
                      style = "italic",
                      color = opi_gray,
                      size = gt::px(font_size * 1.25))
      ),
      locations = gt::cells_title(groups = "subtitle")
    ) |>
    gt::tab_style(
      style = gt::cell_text(color = opi_gray,
                            transform = "uppercase",
                            weight = "bold"),
      locations = gt::cells_column_spanners(tidyselect::everything())
    )


  # Add title / subtitle?
  if (!is.na(title) | !is.na(subtitle)) {
    x <- x |>
      gt::tab_header(title = title,
                     subtitle = subtitle)
  }

  # Add col formatting?
  if (format_cols) {
    x <- x |>
      gt::fmt_auto(lg_num_pref = "suf")
  }

  if (!is.na(analyst_name) | !is.na(source)) {
    x <- x |>
      ojo_gt_captions(analyst_name = analyst_name,
                      source = source)
  }

  return(x)
}

#' gt_opi Function
#'
#' @param data A data frame to be converted into a gt table.
#' @param title Optional. A title for the table. Default is NA.
#' @param subtitle Optional. A subtitle for the table. Default is NA.
#' @param font_size The font size for the table. Default is 14.
#' @param chosen_font The font family to use. Default is Source Sans 3, the only
#'   family ojothemes ships bytes for. Any other value is named in the table's
#'   CSS but never embedded, so it has to be available to whatever renders the
#'   table.
#' @param format_cols Should gt::fmt_auto() be applied to all cols?
#' @param analyst_name The name of the analyst to credit in the footnote
#' @param source The source / domain of the data
#' @param embed_fonts Should the Source Sans 3 faces be inlined into the table as
#'   base64 `@font-face` rules? Defaults to TRUE outside knitr and FALSE inside
#'   it: a Quarto or R Markdown document owns typography and would otherwise
#'   carry a ~150 kB copy per table. Self-contained HTML (`gtsave()`, an emailed
#'   file) wants the default. Ignored for Typst output, which has no CSS.
#' @param id Optional. The HTML id the table's scoped CSS hangs off. Defaults to
#'   a session-unique `ojothemes-table-N`; set it for a stable anchor.
#' @param width Table width preset: `"auto"` (default, gt decides), `"full"`
#'   (453px) or `"half"` (215px). Applied before `...`, so a `table.width` in
#'   `...` still overrides it.
#' @param ... Additional arguments passed to [gt::tab_options()]. They are
#'   applied last, so they override anything the theme sets.
#'
#' @return A gt table based on the input data frame with specified modifications.
#' @examples
#' \dontrun{
#' gt_opi(data = mtcars, title = "Motor Trend Car Road Tests", subtitle = "From mtcars")
#' }
#' @export
gt_opi <- function(data,
                    title = NA, subtitle = NA,
                    font_size = 14,
                    chosen_font = "Source Sans 3",
                    format_cols = TRUE,
                    analyst_name = NA, source = NA,
                    embed_fonts = !isTRUE(getOption("knitr.in.progress")),
                    id = NULL,
                    width = c("auto", "full", "half"),
                    ...){

  width <- match.arg(width)
  typst <- is_typst_output()
  table_id <- if (is.null(id)) ojothemes_table_id() else id
  embed <- isTRUE(embed_fonts) && chosen_font %in% embeddable_families()

  x <- gt_base(data = data,
               title = title,
               subtitle = subtitle,
               font_size = font_size,
               format_cols = format_cols,
               analyst_name = analyst_name,
               source = source,
               id = table_id) |>
    # Typst resolves the family itself, so it gets the bare name and gt's default
    # fallback chain is dropped (add = FALSE); a CSS stack there is noise typst
    # cannot read. Everywhere else the stack keeps an unregistered family off a
    # browser default serif.
    gt::opt_table_font(font = if (typst) chosen_font else c(chosen_font, "sans-serif"),
                       add = !typst) |>
    # Format title: style-guide red, bold and left (the weight and alignment come from
    # gt_base(), this adds the colour and the rule)
    gt::tab_style(
      style = list(
        gt::cell_text(color = opi_red, weight = "bold", align = "left"),
        gt::css(padding.left = "10px",
                border.left = paste0("10px solid ", opi_red, ";"))
      ),
      locations = gt::cells_title(groups = "title")
    ) |>
    # Format subtitle: rule only, the type itself is set in gt_base()
    gt::tab_style(
      style = list(
        gt::css(padding.left = "10px",
                border.left = paste0("10px solid ", opi_red, ";"))
        ),
      locations = gt::cells_title(groups = "subtitle")
    )

  # Spent only where it does something: typst drops opt_css() output wholesale.
  if (!typst) {
    x <- gt::opt_css(x, ss3_table_css(table_id, embed = embed))
  }

  # Preset page widths, applied before ... so a caller's own table.width still wins.
  preset <- switch(width, auto = NULL, full = 453, half = 215)
  if (!is.null(preset)) {
    x <- gt::tab_options(x, table.width = gt::px(preset))
  }

  # Last, so a caller can override the theme's own tab_options() calls.
  x <- gt::tab_options(x, ...)

  # gt keeps table.width inside the built CSS rather than in `_options`, so there
  # is no way to read the width back off a finished table. ojo_save_table() needs
  # it for the browser viewport, so record the preset here.
  attr(x, "ojothemes_width") <- preset
  # The style-guide rule down the left of the title is a 10 px cell border on a
  # table whose layout is collapsible, and Chromium reports that table's box 5 px
  # narrower than the width gt declares. ojo_save_table() compensates; this flag is
  # what tells it to.
  attr(x, "ojothemes_title_rule") <- any(!is.na(c(title, subtitle)))
  x
}
