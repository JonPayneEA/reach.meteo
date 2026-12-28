# ============================================================ #
# Tool:         style
# Description:  What each colour means in this package's charts, on top of the Flode chart style
# Flode Module: reach.meteo
# Author:       Jonathan Payne
# Created:      2026-12-28
# Tier:         2
# Inputs:       Names of roles
# Outputs:      Colours, line types and scales
# Dependencies: reach.viz; ggplot2
# ============================================================ #

# The colours come from reach.viz, and no other file here holds one: a test checks that. These
# are functions, not constants, so a change there needs no rebuild here.

.colours <- function() {
  flood <- reach.viz::flood_colours()
  c(median = flood[["simulated"]], mean = flood[["alternative"]],
    inner = flood[["band_inner"]], outer = flood[["band_outer"]],
    members = flood[["simulated"]], required = flood[["threshold"]])
}

.colour <- function(which) unname(.colours()[which])

# Dispatches, earliest first. Past six the colours start again with the next line type.
.dispatch_style <- function(n) {
  colours <- unname(reach.viz::flood_palette())
  place <- seq_len(n) - 1L
  data.frame(colour = colours[place %% 6L + 1L],
             lty = c("solid", "dashed", "dotdash", "dotted")[(place %/% 6L) %% 4L + 1L])
}

# The time of each dispatch as a factor in order of time: as text, 01 Sep comes before 31 Aug.
.dispatch_factor <- function(reference_time, label = NULL) {
  if (is.null(label)) label <- format(reference_time, "%d %b %H:%M", tz = "UTC")
  if (is.null(reference_time)) return(factor(label))
  factor(label, levels = unique(label[order(reference_time)]))
}

.valid_time_axis <- function() {
  ggplot2::scale_x_datetime(date_breaks = "12 hours", date_labels = "%d %b\n%H:%M",
                            timezone = "UTC")
}
