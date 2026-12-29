# Guard: "Unrecognised precipitation units: m s-1", from every MOGREPS-UK file
test_that("a rate in metres a second is converted", {
  # 1e-6 m/s is 1e-3 mm/s, or 3.6 mm/h. 1 kg/m2/s is 1 mm/s.
  x <- data.frame(value = c(1e-6, 1e-3, 2), units = c("m s-1", "kg m-2 s-1", "mm h-1"))
  expect_equal(convert_precipitation_rate(x)$rate_mm_per_hour, c(3.6, 3.6, 2))
  expect_error(convert_precipitation_rate(data.frame(value = 1, units = "m")), "Unrecognised")
})

# Guard: the start time was NA for a file download_data() had saved
test_that("a downloaded file knows when its forecast started", {
  folder <- file.path(tempfile(), "20261228T2000Z")
  dir.create(folder, recursive = TRUE)
  file <- file.path(folder, "20261228T2115Z-PT0001H15M-rainfall_rate.nc")
  file.create(file)
  expect_equal(reach.meteo:::.parse_file_identity(file)$forecast_reference_time,
               as.POSIXct("2026-12-28 20:00:00", tz = "UTC"))
})

# Guard: the last hour by the clock, whether there or not
test_that("the latest forecast is the newest that is all there", {
  start <- as.POSIXct("2026-12-29 00:00:00", tz = "UTC")
  hours <- start + 3600 * 0:9
  x <- structure(list(
    product = mogreps_uk(),
    records = data.table::data.table(dispatch = hours, run_type = "ensemble",
                                     prefix = format(hours, "uk-ensemble/%Y/%m/%d/T%H%MZ/"))
  ), class = "reach_meteo_dispatches")
  # 09:00 is not there, 08:00 has only its first hour, and 05:00 failed part way.
  asked <- character()
  local_mocked_bindings(.list_s3_objects = function(endpoint, prefix, ...) {
    asked <<- c(asked, prefix)
    hour <- as.integer(sub(".*/T(\\d{2})00Z/.*", "\\1", prefix, perl = TRUE))
    there <- hour != 9 && (!grepl("PT0126H00M", prefix) || !hour %in% c(5, 8))
    data.table::data.table(object = rep("file", there))
  })
  hour <- function(d) as.integer(format(d$records$dispatch, "%H", tz = "UTC"))
  expect_equal(hour(select_dispatches(x)), 7)
  # 7 hours after 28 December plus 126 hours is 13:00 on 3 January.
  expect_equal(asked[3], "uk-ensemble/2026/12/29/T0700Z/20270103T1300Z-PT0126H00M")
  expect_length(asked, 3)
  expect_equal(hour(select_dispatches(x, "latest_six")), c(1, 2, 3, 4, 6, 7))
  expect_equal(hour(select_dispatches(x, complete = FALSE)), 8)
  expect_equal(hour(select_dispatches(x, dispatch = hours[9])), 8)
  x$records <- x$records[1:3]
  expect_error(select_dispatches(x, "latest_six"), "Only 3 of the 6")
})

# Guard: every file was dated midnight
test_that("the store's listing keeps the time each file was last changed", {
  listing <- paste0(
    "<ListBucketResult><IsTruncated>false</IsTruncated><Contents><Key>a.nc</Key><Size>12</Size>",
    "<LastModified>2026-12-29T01:02:03.000Z</LastModified></Contents></ListBucketResult>")
  httr2::local_mocked_responses(list(httr2::response(body = charToRaw(listing))))
  files <- reach.meteo:::.list_s3_objects("https://example.com", "a")
  expect_equal(files$key, "a.nc")
  expect_equal(files$last_modified, as.POSIXct("2026-12-29 01:02:03", tz = "UTC"))
})
