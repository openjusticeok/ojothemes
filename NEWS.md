# ojothemes 2.0.0

## Breaking changes

* Removes the OJO theme (`theme_ojo()`, `theme_ojo_base()`, `gt_ojo()`, `scale_color_ojo()`, `scale_fill_ojo()`) together with the `palette_ojo_*` palettes. Open Justice Oklahoma branding is retired; the Oklahoma Policy Institute theme remains.
* Removes the TOK theme (`theme_tok()`, `theme_tok_base()`, `scale_color_tok()`, `scale_fill_tok()`, `palette_tok_main`, `tok_blue`). Only the OPI theme ships for now.
* `ojo_set_theme()` accepts only `theme = "opi"`; `"ojo"` and `"tok"` are now errors. It returns the theme it replaced, invisibly, so `old <- ojo_set_theme()` … `ggplot2::set_theme(old)` puts a session back.
* Requires ggplot2 (>= 4.0.0). The theme now carries its palettes and its geom defaults, which is only possible from 4.0 on, and `ojo_set_theme()` no longer writes anything into global state.
* `ojo_set_theme()` no longer reaches outside itself: it sets the theme and stops. The `update_geom_defaults()` calls that used to change ggplot2's geom prototypes for the rest of the session (bar, col, point, line, step, path, boxplot, density, violin, label and text) and the `options(ggplot2.discrete.*)` / `options(ggplot2.continuous.*)` mutations are gone. Default scale colours and mark colours now come from the theme, so they apply to plots that use `+ theme_opi()` and to `set_theme()` alike, and nothing has to be undone afterwards.
* `geom_step()` and `geom_path()` take `linewidth` instead of `size`, matching `geom_line()` and ggplot2's own 4.0 signature. Calls that still pass `size =` keep working through `...`, with ggplot2's deprecation warning.
* Renames the `okpi` theme and palette identifiers to `opi` — `theme_okpi()` → `theme_opi()`, `gt_okpi()` → `gt_opi()`, `scale_color_okpi()`/`scale_fill_okpi()` → `scale_color_opi()`/`scale_fill_opi()`, `palette_okpi_main` → `palette_opi_main`, and `okpi_blue`/`okpi_red`/`okpi_yellow` (plus their `_light` and `_palette` companions) → `opi_blue`/`opi_red`/`opi_yellow`. The `ojo_*` helpers (`ojo_labs()`, `ojo_gt_captions()`, `ojo_source_text()`, etc.) are unchanged.
* The `opi` theme and `gt_opi()` now use Source Sans 3 instead of Roboto Condensed, and `theme_opi_base()`'s subtitle inherits `base_family` rather than hardcoding a family. `Roboto Condensed` and `Roboto Mono` are no longer registered.
* Drops `showtext` and `sysfonts`, which changes which devices render the theme font. `ggsave()` (PNG/JPEG/TIFF via ragg, SVG via svglite) and `knitr` with `dev = "ragg_png"` render Source Sans 3; default `knitr` chunks (`dev = "png"`) and `cairo_pdf()`/`pdf()` now fall back to a system sans unless Source Sans 3 is installed at the OS level. Set `dev = "ragg_png"` or install the family to keep the typeface in those outputs.
* `gt_opi()` no longer calls `gt::google_font()`, so its HTML no longer imports the family from Google Fonts at view time. The faces are embedded instead, and can be switched off (see below).
* `opi_blue`, `opi_red` and `opi_yellow` are now read from `palette_opi_extended` instead of carrying their own hex codes, which had each drifted a shade from the guide: blue `#2a5180` → `#2f507f`, red `#982422` → `#972421`, yellow `#fdbc5f` → `#febd60`. The `_light` and `_palette` companions are computed from them, so they follow. Every default mark colour the theme sets shifts with the blue, as does `gt_opi()`'s title with the red.
* `palette_opi_main` is now the five core colours (dark blue, light blue, red, yellow, grey) rather than all fourteen; the full guide palette moved to the new `palette_opi_extended`. `scale_color_opi()`, `scale_fill_opi()` and the discrete palette `theme_opi()` installs all draw from the extended palette, so plots with more than five levels keep working.

## New features

* `gt_opi()` gains `embed_fonts` (default `!isTRUE(getOption("knitr.in.progress"))`), `id`, and `...`. `embed_fonts = TRUE` inlines the font into the table for self-contained HTML; it defaults to `FALSE` under knitr, where a Quarto or R Markdown document owns typography and would otherwise carry a copy per table. `id` pins the HTML id the table's CSS hangs off, and `...` is passed to `gt::tab_options()` last, so callers can override anything the theme sets.
* `gt_opi()` tags each table with its own HTML id and scopes its injected CSS to it, so several tables in one document no longer restyle each other. The default id is a session counter (`ojothemes-table-N`), which keeps knits reproducible.
* `gt_opi()` detects Typst output and passes `"Source Sans 3"` as a bare family with no CSS fallback stack, skipping the CSS it would otherwise inject; typst resolves fonts itself and discards CSS.
* `gt_opi()` gains `width`, a preset of `"auto"` (default), `"full"` (453px) or `"half"` (215px). It is applied before `...`, so a `table.width` passed through `...` still wins.
* `gt_opi()` and `gt_base()` follow the style guide typography: the title is bold, left-aligned and `opi_red`, the subtitle is weight 600 italic in `opi_gray`, and body cells, column labels, spanners, footnotes and source notes are all `opi_gray` instead of `#333333`.
* New exported `opi_gray` (`#595959`), the style-guide body-text gray. It is not `palette_opi_main`'s grey (`#7f7f7f`), which is a chart mark colour.
* New exported `palette_opi_extended`, all fourteen guide colours in order. `palette_opi_main` is defined as its first five, so the two cannot drift.
* New exported `opi_subhead_text()` returns the subtitle style the theme uses: `"Source Sans 3 SemiBold"` with `face = "italic"`, falling back to the plot's own family with `face = "italic"` when `base_family` is something else.
* New exported `ojo_font_dir()`, the absolute path of the vendored faces, for typesetters that resolve fonts themselves: `typst compile --font-path` and Quarto's brand fonts.
* New exported `ojo_plot_dims()`, the preset dimensions as numbers, in pixels or inches, so a layout can ask for the same figure size `ojo_save_plot()` writes instead of restating it.
* New exported `ojo_knitr_setup()`, which sets `dev`, `dpi`, `fig.retina`, `fig.width` and `fig.height` so a Quarto or knitr chunk renders exactly what `ojo_save_plot()` writes. A stock chunk is a 7x7 inch figure at 72 dpi -- a quarter of the pixels and a different type size relative to the canvas.
* New exported `ojo_save_plot()`, a pipe-first wrapper around `ggplot2::ggsave()` for OPI figures. It takes the plot first, knows the `"standard"` (700x400), `"wide"` (1000x400) and `"tall"` (700x500) presets in pixels at 96 dpi, which double at the default `dpi = 192`; sends PNG/JPEG/TIFF through `ragg` so the vendored Source Sans 3 renders without a system install; warns when it falls back to `pdf()`, which needs fontconfig; and invisibly returns the path it wrote, `path` joined on, so it drops into `tar_target(..., format = "file")`.
* `theme_opi()` and `theme_opi_base()` follow the style guide: title bold in `opi_red`, left, with `plot.title.position = "plot"`; subtitle semibold italic in `opi_gray`; base text, axis titles and caption regular in `opi_gray`, with the caption left-aligned at the plot edge; legend at the top, left-justified, with no title; and a white plot background with no outline.
* `theme_opi()` and `theme_opi_base()` now carry the OPI palettes (`palette.colour.discrete`/`palette.fill.discrete` are `palette_opi_extended`, plus a continuous `opi_blue_light` → `opi_blue` ramp for each aesthetic) and the OPI geom defaults, so `+ theme_opi()` is all a plot needs. `ggplot2::element_geom()` is given the semantic tokens — `ink`, `paper`, `accent`, `family` — and the primary single-series marks opt in to the OPI blue on top of them: bars, columns and histograms (`geom.bar`) get the blue fill, points, jitters and counts (`geom.point`) and lines, steps, paths and freqpolys (`geom.path`) get the blue stroke, areas and densities (`geom.area`) the blue fill with an `opi_gray` outline, and boxplots a `opi_blue_light` box with an `opi_gray` median. Everything else keeps ggplot2's own ink/paper/accent resolution, so text and labels take `opi_gray` on white without an override, rects and tiles keep their flat outline-free default, reference lines and error bars stay neutral gray rather than reading as a data series, and `geom_smooth()` keeps its accent line with a neutral ribbon instead of a solid blue band.
* `theme_opi()` returns a plain [ggplot2::theme()] object again. `theme_opi()$plot.subtitle`, `ggplot2::set_theme(theme_opi())` and `theme_opi() + ggplot2::theme(...)` all work natively, and the classed list wrapper it used to return — together with its `$.theme_opi` method — is gone. `scale_color_opi()` and `scale_fill_opi()` stay exported for pinning the palette to one aesthetic.

## Typography and rendering

* Source Sans 3 is vendored in `inst/fonts/` (SIL OFL 1.1) and registered from those files in `.onLoad()`, so R makes no network request when the package loads or when `ojothemes::` functions are called. Registration goes through `systemfonts::register_font()`, which writes to the registry that ragg and svglite read.
* `inst/fonts/` also holds latin `.woff2` subsets of the regular, semibold, semibold italic and bold faces (weights 400, 600, 600 italic, 700), generated from the vendored TTFs. `gt_opi()` base64-encodes them once per session and injects `@font-face` rules, plus a table-wide `font-variant-numeric: tabular-nums` rule, through `gt::opt_css()`. The payload is ~195 kB per table, which is what `embed_fonts` exists to control. Nothing is fetched, in R or in the browser.
* `.onLoad()` also registers `"Source Sans 3 SemiBold"`, a second family whose plain face is the semibold weight, so plots can ask for 600 by family name. The subtitle's weight 600 italic is served by its italic slot, which is the face the embedded `600 italic` `@font-face` covers too.

# ojothemes 1.1.3 (2025-08-06)

* Fixes a bug that prevented spanner lines from showing up in `gt_okpi()`, etc.

# ojothemes 1.1.2 (2025-07-28)

* No really, it really does that now, trust me bro
* Uses `gt::cols_label_with` to change column name appearance to title case without changing underlying column names

# ojothemes 1.1.1 (2025-04-20)

* Actually does that...

# ojothemes 1.1.0 (2025-04-20)

* Brings clean "Title Case" to column headers created by gt_* functions using `{snakecase}` 
