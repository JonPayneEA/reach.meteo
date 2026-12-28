# ============================================================
# Tool: MOGREPS ensemble plots
# Description: Creates ggplot2 member, summary, availability and cumulative charts.
# Flode Module: reach.io / reach.ensemble / reach.viz
# Author: Jonathan Payne, jon.payne@environment-agency.gov.uk
# Created: 2026-09-22
# Modified: 2026-09-22 - JP: Initial GitHub-ready implementation
#           2026-12-28 - JP: Drawn in the reach.viz style
# Tier: 2
# Inputs: Long ensemble data or summary tables.
# Outputs: ggplot objects.
# Dependencies: ggplot2; scales; data.table; reach.viz.
# ============================================================


#' Plot ensemble member series
#' @param x Long ensemble data.
#' @param value_column Numeric value column.
#' @param y_label Y-axis label.
#' @param title Plot title.
#' @return A ggplot object.
#' @export
plot_ensemble_series <- function(x, value_column, y_label = value_column, title = NULL) {
  data_dt <- data.table::as.data.table(data.table::copy(x))
  data.table::set(data_dt, j = ".plot_value", value = data_dt[[value_column]])
  # `$` gives NULL for a column that is not there.
  data.table::set(data_dt, j = "dispatch_label",
                  value = .dispatch_factor(data_dt$forecast_reference_time, data_dt$dispatch_label))
  style <- .dispatch_style(nlevels(data_dt$dispatch_label))
  ggplot2::ggplot(data_dt, ggplot2::aes(
    x = valid_time, y = .plot_value, group = member_id,
    colour = dispatch_label, linetype = dispatch_label
  )) +
    ggplot2::geom_line(linewidth = 0.5, alpha = 0.8, na.rm = TRUE) +
    ggplot2::scale_colour_manual(values = style$colour) +
    ggplot2::scale_linetype_manual(values = style$lty) +
    .valid_time_axis() +
    ggplot2::labs(title = title, subtitle = "One line for each member, coloured by dispatch (UTC)",
                  x = "Valid time (UTC)", y = y_label) +
    reach.viz::theme_flood()
}

#' Plot ensemble percentile bands
#' @param x Summary returned by [summarise_ensemble()].
#' @param y_label Y-axis label.
#' @param title Plot title.
#' @return A ggplot object.
#' @export
plot_ensemble_summary <- function(x, y_label, title = NULL) {
  bands <- c("10 to 90%", "25 to 75%")
  lines <- c("Median", "Mean")
  ggplot2::ggplot(x, ggplot2::aes(x = valid_time)) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = p10, ymax = p90, fill = "10 to 90%")) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = p25, ymax = p75, fill = "25 to 75%")) +
    ggplot2::geom_line(ggplot2::aes(y = median, colour = "Median", linetype = "Median"),
                       linewidth = 0.9) +
    ggplot2::geom_line(ggplot2::aes(y = mean, colour = "Mean", linetype = "Mean"),
                       linewidth = 0.7) +
    ggplot2::scale_fill_manual(values = stats::setNames(.colour(c("outer", "inner")), bands),
                               breaks = bands) +
    ggplot2::scale_colour_manual(values = stats::setNames(.colour(c("median", "mean")), lines),
                                 breaks = lines) +
    ggplot2::scale_linetype_manual(values = c(Median = "solid", Mean = "dashed"),
                                   breaks = lines) +
    .valid_time_axis() +
    ggplot2::labs(title = title, x = "Valid time (UTC)", y = y_label, fill = NULL, colour = NULL,
                  linetype = NULL) +
    reach.viz::theme_flood()
}

#' Plot cumulative ensemble members
#' @param x Accumulated ensemble data.
#' @param title Plot title.
#' @return A ggplot object.
#' @export
plot_ensemble_cumulative <- function(x, title = NULL) {
  plot_ensemble_series(x, "cumulative_precipitation_mm", "Cumulative precipitation (mm)", title)
}

#' Plot cumulative ensemble summary
#' @param x Accumulated ensemble data.
#' @param require_members Required member count.
#' @param title Plot title.
#' @return A ggplot object.
#' @export
plot_cumulative_summary <- function(x, require_members = 18L, title = NULL) {
  summary_dt <- summarise_ensemble(x, "cumulative_precipitation_mm", require_members)
  plot_ensemble_summary(summary_dt, "Cumulative precipitation (mm)", title)
}

#' Plot member availability
#' @param x Time-lagged ensemble data.
#' @param required_members Required member count.
#' @return A ggplot object.
#' @export
plot_member_availability <- function(x, required_members = 18L) {
  availability_dt <- attr(x, "member_availability")
  if (is.null(availability_dt)) {
    availability_dt <- data.table::as.data.table(x)[, .(members = data.table::uniqueN(member_id)), by = valid_time]
  }
  ggplot2::ggplot(availability_dt, ggplot2::aes(valid_time, members)) +
    ggplot2::geom_hline(yintercept = required_members, colour = .colour("required"),
                        linetype = "dashed", linewidth = 0.8) +
    ggplot2::geom_step(colour = .colour("members"), linewidth = 0.8) +
    # From zero, so losing one member does not look like losing them all.
    ggplot2::scale_y_continuous(breaks = scales::breaks_extended(Q = c(1, 5, 2, 4, 3)),
                                limits = c(0, NA)) +
    .valid_time_axis() +
    ggplot2::labs(title = "MOGREPS-UK member availability",
                  subtitle = paste("Dashed: the", required_members, "members needed"),
                  x = "Valid time (UTC)", y = "Members") +
    reach.viz::theme_flood()
}

#' Plot final cumulative totals by member
#' @param x Accumulated ensemble data.
#' @return A ggplot object.
#' @export
plot_final_member_totals <- function(x) {
  totals_dt <- data.table::as.data.table(x)[, .(
    final_total_mm = tail(cumulative_precipitation_mm, 1L),
    forecast_reference_time = tail(forecast_reference_time, 1L)
  ), by = member_id]
  totals_dt[, member_order := factor(member_id, levels = member_id[order(final_total_mm)])]
  totals_dt[, dispatch_label := .dispatch_factor(forecast_reference_time)]
  # Bars cannot take a line type, so past six dispatches the colours repeat.
  style <- .dispatch_style(nlevels(totals_dt$dispatch_label))
  ggplot2::ggplot(totals_dt, ggplot2::aes(member_order, final_total_mm, fill = dispatch_label)) +
    ggplot2::geom_col(width = 0.8) + ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(values = style$colour) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.05))) +
    ggplot2::labs(title = "Final cumulative totals", subtitle = "Coloured by dispatch (UTC)",
                  x = "Time-lagged member", y = "Cumulative precipitation (mm)") +
    reach.viz::theme_flood(grid = "x")
}
