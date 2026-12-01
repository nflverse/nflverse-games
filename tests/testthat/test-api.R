test_that("api_fetch_games() returns nothing before a season is scheduled", {
  local_mocked_bindings(api_request_games = \(season) list())

  expect_null(api_fetch_games(2099))
})
