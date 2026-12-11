# ojothemes 2.0.0

## Breaking changes

* Removes the OJO theme (`theme_ojo()`, `theme_ojo_base()`, `gt_ojo()`, `scale_color_ojo()`, `scale_fill_ojo()`) together with the `palette_ojo_*` palettes. Open Justice Oklahoma branding is retired; the Oklahoma Policy Institute theme remains.
* Removes the TOK theme (`theme_tok()`, `theme_tok_base()`, `scale_color_tok()`, `scale_fill_tok()`, `palette_tok_main`, `tok_blue`). Only the OPI theme ships for now.
* `ojo_set_theme()` accepts only `theme = "opi"`; `"ojo"` and `"tok"` are now errors.
* Renames the `okpi` theme and palette identifiers to `opi` — `theme_okpi()` → `theme_opi()`, `gt_okpi()` → `gt_opi()`, `scale_color_okpi()`/`scale_fill_okpi()` → `scale_color_opi()`/`scale_fill_opi()`, `palette_okpi_main` → `palette_opi_main`, and `okpi_blue`/`okpi_red`/`okpi_yellow` (plus their `_light` and `_palette` companions) → `opi_blue`/`opi_red`/`opi_yellow`. The `ojo_*` helpers (`ojo_labs()`, `ojo_gt_captions()`, `ojo_source_text()`, etc.) are unchanged.
* The `opi` theme and `gt_opi()` now use Source Sans 3 instead of Roboto Condensed, and `theme_opi_base()`'s subtitle inherits `base_family` rather than hardcoding a family. `Roboto Condensed` and `Roboto Mono` are no longer registered.
* Drops `showtext` and `sysfonts`, which changes which devices render the theme font. `ggsave()` (PNG/JPEG/TIFF via ragg, SVG via svglite) and `knitr` with `dev = "ragg_png"` render Source Sans 3; default `knitr` chunks (`dev = "png"`) and `cairo_pdf()`/`pdf()` now fall back to a system sans unless Source Sans 3 is installed at the OS level. Set `dev = "ragg_png"` or install the family to keep the typeface in those outputs.
* `gt_opi()` no longer calls `gt::google_font()`, so its HTML no longer imports the family from Google Fonts at view time. The faces are embedded instead, and can be switched off (see below).

## New features

* `gt_opi()` gains `embed_fonts` (default `!isTRUE(getOption("knitr.in.progress"))`), `id`, and `...`. `embed_fonts = TRUE` inlines the font into the table for self-contained HTML; it defaults to `FALSE` under knitr, where a Quarto or R Markdown document owns typography and would otherwise carry a copy per table. `id` pins the HTML id the table's CSS hangs off, and `...` is passed to `gt::tab_options()` last, so callers can override anything the theme sets.
* `gt_opi()` tags each table with its own HTML id and scopes its injected CSS to it, so several tables in one document no longer restyle each other. The default id is a session counter (`ojothemes-table-N`), which keeps knits reproducible.
* `gt_opi()` detects Typst output and passes `"Source Sans 3"` as a bare family with no CSS fallback stack, skipping the CSS it would otherwise inject; typst resolves fonts itself and discards CSS.

## Typography and rendering

* Source Sans 3 is vendored in `inst/fonts/` (SIL OFL 1.1) and registered from those files in `.onLoad()`, so R makes no network request when the package loads or when `ojothemes::` functions are called. Registration goes through `systemfonts::register_font()`, which writes to the registry that ragg and svglite read.
* `inst/fonts/` also holds latin `.woff2` subsets of the regular, semibold and bold faces (weights 400, 600, 700), generated from the vendored TTFs. `gt_opi()` base64-encodes them once per session and injects `@font-face` rules, plus a table-wide `font-variant-numeric: tabular-nums` rule, through `gt::opt_css()`. The payload is ~150 kB per table, which is what `embed_fonts` exists to control. Nothing is fetched, in R or in the browser.

# ojothemes 1.1.3 (2025-08-06)

* Fixes a bug that prevented spanner lines from showing up in `gt_okpi()`, etc.

# ojothemes 1.1.2 (2025-07-28)

* No really, it really does that now, trust me bro
* Uses `gt::cols_label_with` to change column name appearance to title case without changing underlying column names

# ojothemes 1.1.1 (2025-04-20)

* Actually does that...

# ojothemes 1.1.0 (2025-04-20)

* Brings clean "Title Case" to column headers created by gt_* functions using `{snakecase}` 
