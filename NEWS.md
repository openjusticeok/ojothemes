# ojothemes 2.0.0

## Breaking changes

* Removes the OJO theme (`theme_ojo()`, `theme_ojo_base()`, `gt_ojo()`, `scale_color_ojo()`, `scale_fill_ojo()`) together with the `palette_ojo_*` palettes. Open Justice Oklahoma branding is retired; the Oklahoma Policy Institute theme remains.
* Removes the TOK theme (`theme_tok()`, `theme_tok_base()`, `scale_color_tok()`, `scale_fill_tok()`, `palette_tok_main`, `tok_blue`). Only the OPI theme ships for now.
* `ojo_set_theme()` accepts only `theme = "opi"`; `"ojo"` and `"tok"` are now errors.
* Renames the `okpi` theme and palette identifiers to `opi` — `theme_okpi()` → `theme_opi()`, `gt_okpi()` → `gt_opi()`, `scale_color_okpi()`/`scale_fill_okpi()` → `scale_color_opi()`/`scale_fill_opi()`, `palette_okpi_main` → `palette_opi_main`, and `okpi_blue`/`okpi_red`/`okpi_yellow` (plus their `_light` and `_palette` companions) → `opi_blue`/`opi_red`/`opi_yellow`. The `ojo_*` helpers (`ojo_labs()`, `ojo_gt_captions()`, `ojo_source_text()`, etc.) are unchanged.
* The `opi` theme and `gt_opi()` now use Source Sans 3 instead of Roboto Condensed, and `theme_opi_base()`'s subtitle inherits `base_family` rather than hardcoding a family. `Roboto Condensed` and `Roboto Mono` are no longer registered.
* Drops `showtext` and `sysfonts`, which changes which devices render the theme font. `ggsave()` (PNG/JPEG/TIFF via ragg, SVG via svglite) and `knitr` with `dev = "ragg_png"` render Source Sans 3; default `knitr` chunks (`dev = "png"`) and `cairo_pdf()`/`pdf()` now fall back to a system sans unless Source Sans 3 is installed at the OS level. Set `dev = "ragg_png"` or install the family to keep the typeface in those outputs.

## Typography and rendering

* Source Sans 3 is vendored in `inst/fonts/` (SIL OFL 1.1) and registered from those files in `.onLoad()`, so R makes no network request when the package loads or when `ojothemes::` functions are called. Registration goes through `systemfonts`, the registry ragg and svglite read.
* `gt_opi()` passes its font through `gt::google_font()`, which emits a Google Fonts CSS import so browsers viewing the HTML load the family. Nothing is fetched in R.

# ojothemes 1.1.3 (2025-08-06)

* Fixes a bug that prevented spanner lines from showing up in `gt_okpi()`, etc.

# ojothemes 1.1.2 (2025-07-28)

* No really, it really does that now, trust me bro
* Uses `gt::cols_label_with` to change column name appearance to title case without changing underlying column names

# ojothemes 1.1.1 (2025-04-20)

* Actually does that...

# ojothemes 1.1.0 (2025-04-20)

* Brings clean "Title Case" to column headers created by gt_* functions using `{snakecase}` 
