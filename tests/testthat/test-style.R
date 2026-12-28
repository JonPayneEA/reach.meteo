# ============================================================ #
# Tool:         Chart style tests
# Description:  The chart style: colours from reach.viz only, and charts that draw what they are given
# Flode Module: reach.meteo
# Author:       Jonathan Payne
# Created:      2026-12-28
# Tier:         2
# Inputs:       Small made-up data
# Outputs:      testthat expectations
# Dependencies: testthat, reach.viz
# ============================================================ #

test_that("no colour is written outside the style file", {
  folder <- testthat::test_path("..", "..", "R")
  skip_if_not(file.exists(file.path(folder, "style.R")), "the source is not here")
  files <- setdiff(list.files(folder, "[.]R$"), "style.R")
  code <- unlist(lapply(file.path(folder, files), readLines, encoding = "UTF-8"))
  found <- grep("#[0-9A-Fa-f]{6}\\b|[\"']gr[ea]y[0-9]*[\"']|steelblue|darkred|theme_(bw|minimal|void)",
                code, value = TRUE)
  expect_equal(found, character(0))
})

# Six dispatches an hour apart from 21:00 on 31 August, three members each, two times.
members <- function() {
  d <- data.table::CJ(member = 1:18, hour = 1:2)
  start <- as.POSIXct("2026-08-31 21:00", tz = "UTC")
  data.table::data.table(
    valid_time = as.POSIXct("2026-09-01 06:00", tz = "UTC") + 3600 * d$hour,
    forecast_reference_time = start + 3600 * ((d$member - 1) %/% 3),
    member_id = sprintf("m%02d", d$member), realisation = d$member,
    value = d$member * d$hour, cumulative_precipitation_mm = d$member * d$hour)
}

test_that("every one of 18 members is drawn", {
  drawn <- ggplot2::layer_data(plot_ensemble_series(members(), "value"), 1)
  expect_false(anyNA(drawn$linetype))
  expect_equal(length(unique(drawn$group)), 18)
  expect_equal(length(unique(drawn$colour)), 6)
})

test_that("dispatches are in order of time, not of their text", {
  first <- c("31 Aug 21:00", "31 Aug 22:00", "31 Aug 23:00", "01 Sep 00:00", "01 Sep 01:00",
             "01 Sep 02:00")
  expect_equal(levels(plot_ensemble_series(members(), "value")$data$dispatch_label), first)
  expect_equal(levels(plot_final_member_totals(members())$data$dispatch_label), first)
  # Labels of the user's own are kept.
  own <- members()[, dispatch_label := paste("Run", 1 + (realisation - 1) %/% 3)]
  expect_equal(levels(plot_ensemble_series(own, "value")$data$dispatch_label), paste("Run", 1:6))
})

test_that("the other charts build, and leave the data as they found them", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  d <- members()
  before <- data.table::copy(d)
  for (p in list(plot_ensemble_cumulative(d), plot_cumulative_summary(d),
                 plot_member_availability(d), plot_final_member_totals(d))) {
    expect_silent(ggplot2::ggplot_build(p))
  }
  expect_equal(d, before)
  # The median and the mean each have one entry in the key.
  key <- ggplot2::get_guide_data(plot_cumulative_summary(d), "colour")
  expect_equal(key$.label, c("Median", "Mean"))
  expect_false(anyDuplicated(.dispatch_style(24)) > 0)
})
