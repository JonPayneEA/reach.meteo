# reach.meteo (development version)

* Import data.table. Without it `accumulate_ensemble()` and `compose_time_lagged_ensemble()`
  stopped with "object not found" in the installed package.
* Add the help pages.

# reach.meteo 0.4.0

- Added MOGREPS-UK nested dispatch discovery.
- Added internal NetCDF realisation reading.
- Added six-cycle, 18-member time-lagged ensemble composition.
- Added point extraction, unit-safe rate conversion and accumulation.
- Added ggplot2 member, summary, availability and cumulative plots.
- Added restartable downloads, examples, tests and GitHub Actions checks.
