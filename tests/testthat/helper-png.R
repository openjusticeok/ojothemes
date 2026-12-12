# PNG metadata comes from libpng via the png package (a Suggests, and a hard
# requirement of ojo_save_table()'s PNG path). Going through a real decoder means
# the assertions can only pass on files a consumer could actually open: a broken
# pHYs chunk or a bad CRC fails here rather than in Word.

# Width, height, colour type (2 = RGB, 6 = RGBA) and the physical resolution in
# dpi. `png::readPNG(info = TRUE)` reports `dpi` as length-zero when the file has
# no pHYs chunk at all -- which is what Chromium writes, and what
# ojo_save_table() exists to fix.
png_meta <- function(path) {
  skip_if_not_installed("png")
  info <- attr(png::readPNG(path, info = TRUE), "info")

  # png names the colour type ("RGB", "RGBA", "GRAY", ...); the numbers are the
  # PNG specification's, which is what the assertions speak.
  colour_type <- if (identical(info$color.type, "RGB")) {
    2L
  } else if (identical(info$color.type, "RGBA")) {
    6L
  } else {
    NA_integer_
  }

  data.frame(
    width = as.integer(info$dim[[1]]),
    height = as.integer(info$dim[[2]]),
    colour_type = colour_type,
    dpi = if (length(info$dpi) == 0L) NA_real_ else round(info$dpi[[1]], 2),
    has_phys = length(info$dpi) > 0L,
    row.names = NULL
  )
}

# The decoded pixels. Two files are the same image when these are identical, which
# is a stronger statement than "the same bytes" -- it is also the only way to
# compare a PNG written by ragg with one re-encoded by libpng.
png_pixels <- function(path) {
  skip_if_not_installed("png")
  png::readPNG(path)
}

# Every test gets its own directory and removes it, so the suite leaves nothing
# behind.
local_plot_dir <- function(env = parent.frame()) {
  dir <- tempfile("ojothemes-plots-")
  dir.create(dir)
  withr::defer(unlink(dir, recursive = TRUE, force = TRUE), envir = env)
  dir
}

# The alpha channel of a drawn surface, via ragg (an Import), so the transparency
# contract can be asserted without a file on disk: agg_capture() returns the drawn
# pixels as colour strings and col2rgb() reads the alpha byte out of them.
capture_alpha <- function(plot, background = NA, width = 7, height = 4) {
  device <- ragg::agg_capture(width = width, height = height, units = "in",
                              res = 96, background = background)
  on.exit(grDevices::dev.off(), add = TRUE)
  print(plot)
  alpha <- grDevices::col2rgb(device(), alpha = TRUE)["alpha", ]
  c(opaque = sum(alpha == 255L),
    transparent = sum(alpha == 0L),
    partial = sum(alpha != 255L & alpha != 0L))
}
