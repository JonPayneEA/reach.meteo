# ============================================================
# Tool: reach.meteo package
# Description: Package documentation and the data.table import.
# Flode Module: reach.meteo
# Author: Jonathan Payne, jon.payne@environment-agency.gov.uk
# Created: 2026-12-23
# Tier: 2
# Inputs: None.
# Outputs: None.
# Dependencies: data.table.
# ============================================================

# Without this import data.table treats the package as unaware of it, and
# dt[column == value] fails inside the package's own functions.
#' @import data.table
#' @keywords internal
"_PACKAGE"
