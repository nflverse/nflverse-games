read_fixture <- function(name, ...) {
  jsonlite::fromJSON(test_path("fixtures", name), ...)
}
