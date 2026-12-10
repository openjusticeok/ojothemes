# ojothemes 1.1.3

# ojothemes 2.0.0

* BREAKING: removes the OJO theme (`theme_ojo()`, `theme_ojo_base()`, `gt_ojo()`, `scale_color_ojo()`, `scale_fill_ojo()`) together with the `palette_ojo_*` palettes. Open Justice Oklahoma branding is retired; `theme_okpi()` and `theme_tok()` remain.
* BREAKING: `ojo_set_theme()` no longer accepts `theme = "ojo"`.
* The `ojo_*` helper functions (`ojo_labs()`, `ojo_gt_captions()`, `ojo_source_text()`, etc.) are unchanged.

# ojothemes 1.1.3 (2025-08-06)

* Fixes a bug that prevented spanner lines from showing up in `gt_okpi()`, etc.

# ojothemes 1.1.2 (2025-07-28)

* No really, it really does that now, trust me bro
* Uses `gt::cols_label_with` to change column name appearance to title case without changing underlying column names

# ojothemes 1.1.1 (2025-04-20)

* Actually does that...

# ojothemes 1.1.0 (2025-04-20)

* Brings clean "Title Case" to column headers created by gt_* functions using `{snakecase}` 
