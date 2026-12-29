# reach.meteo

`reach.meteo` finds, downloads and reads the Met Office's MOGREPS-UK ensemble forecast, and turns it
into an 18-member rain forecast at a point.

It lists what is there before it fetches anything. Nothing is downloaded until you call
`download_data()`, so you can check the number of files and their size first.

**It reads forecasts for a point only.** There is no radar, no UKV and no catchment average. For
radar rain over a catchment, use `reach.io::read_hyrad()` for a HYRAD export, or
`reach.forcing::h19_radar()` for H19.

The Met Office's public store is an unsupported service. Check that the files, their units and the
results are complete before operational use.

## Installation

```r
# install.packages("pak")
pak::pak("JonPayneEA/reach.meteo")
```

## The forecast

MOGREPS-UK starts a new forecast every hour, and each holds three members out to 126 hours. Six
forecasts in a row, lined up by the time they are for, make an 18-member ensemble.

The files are laid out by the time the forecast started:

```text
uk-ensemble/2026/09/01/T0000Z/20260901T0015Z-PT0000H15M-precipitation_rate.nc
```

The name gives the time the file is for, how far ahead that is, and the variable. Variable names
must be exact, `"precipitation_rate.nc"` and not `"precipitation"`, so that hourly maxima and
accumulations are not picked up by mistake.

## From the store to a forecast

### Choose the forecasts

```r
library(reach.meteo)

product <- mogreps_uk("precipitation_rate.nc")
dispatches <- available_dispatches(product, lookback_days = 2)
latest <- select_dispatches(dispatches, coverage = "latest_six")
```

A forecast takes an hour or two to upload. `select_dispatches()` takes the newest that are all
there; `complete = FALSE` takes part-uploaded ones too. Use `coverage = "latest"` for one forecast, or
`dispatch` to name the start times you want.

### See what there is

```r
request <- forecast_request(latest, "precipitation_rate.nc", maximum_lead_hours = 126)
remote <- catalogue(request)
remote

nrow(remote$records)                    # files
sum(remote$records$size_bytes) / 1024^3 # GiB
```

All six forecasts out to 126 hours are about 3,000 files and 6 GiB for this one variable. Lower
`maximum_lead_hours` if you need only the first day or so.

### Download and read

```r
local <- download_data(remote, "data/mogreps")

rate <- extract_ensemble_point(
  local, longitude = -0.2437, latitude = 52.5695, point_id = "Peterborough"
)
```

`download_data()` can be stopped and run again. It skips files it already has, unless
`overwrite = TRUE`, and gives a file its name only once the whole of it has arrived. It also writes a
list of the files, `download_manifest.csv`.

`rate` has a row for each member and time, with the value, its units and the file it came from. The
member numbers are read from each file, as they change from one forecast to the next.
`read_ensemble_file()` opens one file by itself.

### Make the ensemble

```r
members <- compose_time_lagged_ensemble(
  rate, dispatches = 6, require_members = 18, incomplete = "drop"
)
members <- convert_precipitation_rate(members)
```

`incomplete = "drop"` keeps only the times with all 18 members. `"retain"` keeps the rest too, and
`plot_member_availability()` shows how many each time has. The 18 run out sooner than 126 hours, because
the six forecasts started at different times.

`convert_precipitation_rate()` gives mm an hour. It stops at a unit it does not know.

### Add up the rain

```r
depth <- accumulate_ensemble(
  members, source = "rate", value_column = "rate_mm_per_hour"
)
```

Each member starts from zero at the same time. After a missing value a member's total stops, rather
than carry on too low.

The store also has rain already added up over each step, such as
`"precipitation_accumulation-PT15M.nc"`. Those are depths and not rates: convert them to mm and use
`source = "interval_accumulation"`. Prefer them where they suit, as adding up a rate is an estimate.

### Plot it

```r
plot_ensemble_series(members, "rate_mm_per_hour", "Precipitation rate (mm/h)")
plot_ensemble_cumulative(depth)
plot_cumulative_summary(depth, require_members = 18)
plot_final_member_totals(depth)

bands <- summarise_ensemble(members, "rate_mm_per_hour", require_members = 18)
plot_ensemble_summary(bands, "Precipitation rate (mm/h)")
```

Each is a `ggplot` in the `reach.viz` style, so you can add to it.

`vignette("mogreps-point-forecast")` has the same steps in one place.

## Data

Do not commit downloaded forecasts. `.gitignore` leaves out `data/` and `outputs/`.

## Licence

MIT. The Met Office's data have their own licence and terms of attribution.
