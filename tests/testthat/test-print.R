test_that("the product prints what it is and the variables asked for", {
  out <- utils::capture.output(print(mogreps_uk()))
  expect_equal(trimws(out[c(1, 2, 4)]),
               c("<reach.meteo product>", "Product: mogreps-uk", "Variables: all"))
  out <- utils::capture.output(print(mogreps_uk(c("a", "b"))))
  expect_equal(trimws(out[4]), "Variables: a, b")
})

test_that("an ensemble file prints its times, lead and number of realisations", {
  file <- structure(list(
    data = NULL, realisations = 0:17, source_file = "/data/one/file.nc",
    valid_time = as.POSIXct("2026-12-28 06:00", tz = "UTC"), lead_time_hours = 3,
    forecast_reference_time = as.POSIXct("2026-12-28 03:00", tz = "UTC"),
    variable = "rainfall_rate"
  ), class = "reach_meteo_ensemble_file")
  out <- trimws(utils::capture.output(print(file)))
  expect_equal(out[2:6], c("Variable: rainfall_rate", "Forecast from: 2026-12-28 03:00 UTC",
                           "Valid at: 2026-12-28 06:00 UTC (3 h ahead)", "Realisations: 18",
                           "File: file.nc"))
})
