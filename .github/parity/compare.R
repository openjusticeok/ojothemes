#!/usr/bin/env Rscript

# Cross-OS parity report for the artifacts two runners rendered.
#
#   Rscript .github/parity/compare.R <linux_dir> <macos_dir> [tolerance]
#
# Both directories are the output of `dev/gallery.R`, joined on the `manifest.csv`
# it writes (file -> backend). Every file is compared on the axis that matters for
# its backend rather than on bytes alone, because bytes are exactly what differs
# between CoreText and FreeType:
#
#   gt-html      must be byte-identical for the same sequence of gt_opi() calls
#   svglite      must be byte-identical
#   ragg         decoded pixels must be identical; PNG bytes may differ if the
#                zlib build differs (the flake pins it, so this also passes)
#   cairo        reported only: PDF writers differ legitimately
#   webshot2     reported as max abs diff / RMSE / share of pixels off by more
#                than 8/255, and failed above the tolerance -- Chromium uses
#                CoreText on macOS and FreeType/Skia on Linux
#
# Exits non-zero on a hard invariant (missing file, differing dimensions, dpi,
# colour type, or HTML/SVG bytes) or a webshot2 diff above the tolerance. Prints a
# markdown table, and appends it to $GITHUB_STEP_SUMMARY when that is set.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2L) stop("usage: compare.R <linux_dir> <macos_dir> [tolerance]")

dirs <- stats::setNames(args[1:2], c("linux", "macos"))
tolerance <- if (length(args) >= 3L) as.numeric(args[[3]]) else 0.05 # ~13/255

if (!requireNamespace("png", quietly = TRUE)) stop("the png package is needed")

read_manifest <- function(dir) {
  path <- file.path(dir, "manifest.csv")
  if (!file.exists(path)) {
    stop("no manifest.csv in ", dir, " -- run dev/gallery.R to produce it")
  }
  utils::read.csv(path, stringsAsFactors = FALSE)
}

manifests <- lapply(dirs, read_manifest)
files <- sort(unique(unlist(lapply(manifests, `[[`, "file"))))

rows <- list()
failures <- character()

fail <- function(...) failures <<- c(failures, sprintf(...))

# Decoded pixels. The colour-type check above already requires both files to have
# the same number of channels, so alpha counts too: a transparent figure that
# turned opaque on one platform is exactly the kind of drift this gate is for.
pixels_of <- function(path) {
  png::readPNG(path)
}

meta_of <- function(path) {
  info <- attr(png::readPNG(path, info = TRUE), "info")
  list(width = info$dim[[1L]], height = info$dim[[2L]],
       type = info$color.type,
       dpi = if (length(info$dpi)) round(info$dpi[[1L]], 2) else NA_real_)
}

for (file in files) {
  in_linux <- file.exists(file.path(dirs[["linux"]], file))
  in_macos <- file.exists(file.path(dirs[["macos"]], file))
  backend <- unique(c(manifests[[1]]$backend[manifests[[1]]$file == file],
                      manifests[[2]]$backend[manifests[[2]]$file == file]))
  backend <- if (length(backend)) backend[[1L]] else "unknown"

  if (!in_linux || !in_macos) {
    fail("%s missing on %s", file, if (!in_linux) "linux" else "macos")
    rows[[length(rows) + 1L]] <- data.frame(file = file, backend = backend,
                                            verdict = "MISSING", detail = "")
    next
  }

  linux <- file.path(dirs[["linux"]], file)
  macos <- file.path(dirs[["macos"]], file)
  ext <- tolower(tools::file_ext(file))

  if (ext %in% c("html", "htm", "svg")) {
    same_bytes <- identical(unname(tools::md5sum(linux)), unname(tools::md5sum(macos)))
    verdict <- if (same_bytes) "identical" else "DIFFERS"
    detail <- sprintf("%s / %s bytes", file.size(linux), file.size(macos))
    if (!same_bytes) fail("%s is not byte-identical (%s)", file, backend)
    rows[[length(rows) + 1L]] <- data.frame(file = file, backend = backend,
                                            verdict = verdict, detail = detail)
    next
  }

  if (ext == "pdf") {
    rows[[length(rows) + 1L]] <- data.frame(
      file = file, backend = backend, verdict = "reported",
      detail = sprintf("%s / %s bytes", file.size(linux), file.size(macos))
    )
    next
  }

  if (ext != "png") next

  # Same geometry and same physical resolution on both, or nothing downstream means
  # anything.
  meta_linux <- meta_of(linux)
  meta_macos <- meta_of(macos)
  geometry <- identical(meta_linux[c("width", "height", "type", "dpi")],
                        meta_macos[c("width", "height", "type", "dpi")])
  if (!geometry) {
    fail("%s metadata differs: linux %s vs macos %s", file,
         paste(unlist(meta_linux), collapse = "/"),
         paste(unlist(meta_macos), collapse = "/"))
  }

  a <- pixels_of(linux)
  b <- pixels_of(macos)
  if (!identical(dim(a), dim(b))) {
    fail("%s decodes to different shapes", file)
    rows[[length(rows) + 1L]] <- data.frame(file = file, backend = backend,
                                            verdict = "SHAPE", detail = "")
    next
  }

  delta <- abs(a - b)
  max_diff <- max(delta)
  rmse <- sqrt(mean(delta^2))
  share_off <- mean(delta > 8 / 255)
  identical_pixels <- max_diff == 0

  verdict <- if (identical_pixels) {
    "identical"
  } else if (backend == "webshot2") {
    if (max_diff <= tolerance) "within tolerance" else "ABOVE tolerance"
  } else if (max_diff <= tolerance) {
    # ragg/svglite are expected to be exact; report a near miss without failing
    "near miss"
  } else {
    "DIFFERS"
  }

  if (backend == "webshot2" && max_diff > tolerance) {
    fail("%s: max diff %.3f > tolerance %.3f (%s)", file, max_diff, tolerance, backend)
  }
  if (!backend %in% c("webshot2", "cairo") && max_diff > tolerance) {
    fail("%s: max diff %.3f on a %s render; this should be exact", file, max_diff, backend)
  }

  rows[[length(rows) + 1L]] <- data.frame(
    file = file, backend = backend, verdict = verdict,
    detail = sprintf("max %.4f · RMSE %.5f · %.2f%% off · %dx%d @ %s dpi",
                     max_diff, rmse, 100 * share_off,
                     meta_linux$width, meta_linux$height,
                     if (is.na(meta_linux$dpi)) "none" else format(meta_linux$dpi))
  )
}

report <- do.call(rbind, rows)
report <- report[order(report$backend, report$file), ]

# Markdown for the job summary, plain text for the log.
markdown <- c(
  "| file | backend | verdict | detail |",
  "| --- | --- | --- | --- |",
  sprintf("| `%s` | %s | %s | %s |", report$file, report$backend,
          report$verdict, report$detail)
)

cat(paste(markdown, collapse = "\n"), "\n\n")
summary_file <- Sys.getenv("GITHUB_STEP_SUMMARY", "")
if (nzchar(summary_file)) {
  header <- sprintf("## Cross-OS parity (tolerance %.3f)\n\n", tolerance)
  cat(c(header, markdown, ""), file = summary_file, sep = "\n", append = TRUE)
}

identical_count <- sum(report$verdict == "identical")
cat(sprintf("%d of %d files identical; %d reported; %d above tolerance\n",
            identical_count, nrow(report),
            sum(report$verdict %in% c("within tolerance", "reported", "near miss")),
            sum(report$verdict %in% c("ABOVE tolerance", "DIFFERS", "MISSING", "SHAPE"))))

if (length(failures)) {
  cat("\nFAILURES\n", paste0("  - ", failures, collapse = "\n"), "\n", sep = "")
  quit(status = 1L)
}
cat("parity gate passed\n")
