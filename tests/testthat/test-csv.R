test_that("csv_read() returns values and types unchanged", {
  path <- withr::local_tempfile(fileext = ".csv")
  x <- data.frame(
    int = c(1L, NA, -3L),
    num = c(1, 2, NA),
    text = c("0012", "", NA),
    date = c("2026-01-01", "x ", " y"),
    quote = c("a \"b\"", "c, d", "caf\u00e9"),
    flag = c("TRUE", "T", "1e5")
  )
  types <- vapply(x, class, "")
  write.csv(x, path, row.names = FALSE, fileEncoding = "UTF-8")

  expect_identical(csv_read(path, types), x)
  expect_equal(Encoding(csv_read(path, types)$quote[3]), "UTF-8")
  # columns in the order of `types`
  expect_identical(csv_read(path, rev(types)), rev(x))

  # spaces without quotes
  writeLines(c("a,b", "1, x"), path)
  expect_equal(csv_read(path, c(a = "integer", b = "character"))$b, " x")

  write.csv(x[0, ], path, row.names = FALSE)
  expect_identical(csv_read(path, types), x[0, ])
})

test_that("csv_read() never drops rows or changes types", {
  path <- withr::local_tempfile(fileext = ".csv")
  read <- function(...) {
    writeLines(c(...), path)
    csv_read(path, c(a = "integer", b = "character"))
  }

  bad <- list(
    c("a,b", "1,x", "abc,y"),
    c("a,b", "1.5,x"),
    c("a,b", "9999999999,x"),
    c("a,b", "1,x", "2", "3,z"),
    "a",
    c("a,b,c", "1,x,y"),
    c("a,b", "1,x,y"),
    c("a,b", "1,x", "2,y,z"),
    c("a,b", "1,x", "2,\"cut off"),
    character()
  )
  for (lines in bad) {
    expect_error(read(lines), class = "csv_error")
  }
})

test_that("csv_read() doesn't take a column as row names", {
  path <- withr::local_tempfile(fileext = ".csv")
  writeLines(c("a,b", "1,x,y", "2,z,w"), path)

  expect_error(
    csv_read(path, c(a = "character", b = "character")),
    class = "csv_error"
  )
})

test_that("csv_fail() doesn't show URLs", {
  expect_snapshot(error = TRUE, {
    csv_fail("a/x.csv", "cannot open URL 'https://example.com/y?jwt=secret'")
    csv_fail("https://example.com/x.csv", "unexpected columns")
  })
})

test_that("csv_write() writes what csv_read() gives back", {
  path <- file.path(withr::local_tempdir(), "new", "x.csv")
  x <- data.frame(
    gsis = c(1L, NA),
    id = c("0012", NA),
    name = c("a \"b\", cé", ""),
    line = c(-3.5, NA)
  )

  csv_write(x, path)
  expect_identical(csv_read(path, vapply(x, class, "")), x)
  # without row names
  csv_write(x[2, ], path)
  expect_identical(csv_read(path, vapply(x, class, ""))$line, NA_real_)
  expect_equal(list.files(dirname(path)), "x.csv")
})

test_that("csv_write() fails without changing the file", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "x.csv")
  csv_write(data.frame(a = "old"), path)
  # a directory with a file can't be replaced
  blocked <- file.path(dir, "blocked")
  dir.create(blocked)
  file.create(file.path(blocked, "y"))

  expect_snapshot(error = TRUE, {
    csv_write(data.frame(a = "NA"), path)
    csv_write(data.frame(a = "new"), blocked)
  })
  expect_identical(readLines(path), c("\"a\"", "\"old\""))
  expect_setequal(list.files(dir), c("x.csv", "blocked"))
})

test_that("csv_write() needs a UTF-8 locale", {
  path <- withr::local_tempfile(fileext = ".csv")
  withr::local_locale(LC_CTYPE = "C")

  expect_snapshot(csv_write(data.frame(a = 1L), path), error = TRUE)
  expect_false(file.exists(path))
})
