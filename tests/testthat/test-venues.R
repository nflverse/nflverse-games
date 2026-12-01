test_that("the venue table is valid", {
  venues <- venues_load()

  expect_equal(anyDuplicated(venues$venue_id), 0)
  expect_match(venues$venue_id, "^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$")
  expect_match(venues$stadium_id, "^[A-Z]{3}[0-9]{2}$")
  expect_in(venues$roof, c("outdoors", "dome", "retractable"))
  expect_in(
    venues$surface,
    c(
      "grass",
      "fieldturf",
      "a_turf",
      "astroturf",
      "matrixturf",
      "sportturf",
      NA
    )
  )
})

test_that("venues_join() looks up by venue ID, not by name", {
  # Reliant Stadium was called NRG Stadium
  reliant <- "00083698-a263-8c18-f063-4dc45196bfef"
  venues <- venues_join(
    c(reliant, reliant),
    c("NRG Stadium", "Reliant Stadium")
  )

  expect_equal(venues$stadium_id, c("HOU00", "HOU00"))
  expect_equal(venues$roof, c("retractable", "retractable"))
})

test_that("venues_join() returns NA for unknown venues", {
  expect_snapshot(
    venues <- venues_join(c("new", "new", NA), c("New", "New", "None"))
  )
  expect_all_true(is.na(unlist(venues)))
})
