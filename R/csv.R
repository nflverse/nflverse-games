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
