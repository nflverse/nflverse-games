# Reads a csv file with exactly the columns and types in `types`. Warnings are
# errors, because read.csv() only warns if a file ends in a quoted value.
csv_read <- function(path, types) {
  out <- tryCatch(
    utils::read.csv(
      path,
      colClasses = types,
      # otherwise short rows are filled, and long rows shift the columns
      fill = FALSE,
      row.names = NULL,
      encoding = "UTF-8"
    ),
    # in this order, because the last handler is the outer one
    error = \(e) csv_fail(path, conditionMessage(e)),
    warning = \(w) csv_fail(path, conditionMessage(w))
  )
  if (!setequal(names(out), names(types))) {
    csv_fail(path, "unexpected columns")
  }
  out[names(types)]
}

csv_fail <- function(path, reason) {
  # downloads of GitHub have a token in the URL
  reason <- gsub("https?://[^[:space:]]+", "<URL>", reason)
  message <- paste0("Can't read ", basename(path), ": ", reason)
  stop(errorCondition(message, class = "csv_error"))
}

# Writes a csv file that csv_read() gives back unchanged. The file is written
# next to `path` first, so that a crash can't leave half a file.
csv_write <- function(x, path) {
  # in other locales, write.csv() silently changes special characters
  if (!l10n_info()[["UTF-8"]]) {
    stop("Writing a csv file needs a UTF-8 locale.", call. = FALSE)
  }
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile("write_", tmpdir = dirname(path), fileext = ".csv")
  on.exit(unlink(tmp))
  utils::write.csv(
    x,
    tmp,
    row.names = FALSE,
    eol = "\n",
    fileEncoding = "UTF-8"
  )

  rownames(x) <- NULL
  types <- vapply(x, \(col) class(col)[1], "")
  if (!identical(csv_read(tmp, types), x)) {
    stop(basename(path), " wouldn't give the same values.", call. = FALSE)
  }
  if (!suppressWarnings(file.rename(tmp, path))) {
    stop("Can't write ", basename(path), ".", call. = FALSE)
  }
  invisible(x)
}
