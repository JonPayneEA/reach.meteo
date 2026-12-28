# reach.meteo 0.5.1

* A product and an ensemble file print what they are, not their raw structure.

# reach.meteo 0.5.0

* The charts are drawn in the `reach.viz` style, which is now needed.
* `plot_ensemble_series()` and `plot_ensemble_cumulative()` no longer lose members. They gave each
  realisation a line type of its own and ran out after 13, so some of an 18-member ensemble was
  not drawn. Members are now coloured by dispatch only.
* Dispatches are listed in order of time. They were in order of their text, which put 1 September
  before 31 August.
* `plot_ensemble_summary()` has a key for its bands and lines.
* `plot_member_availability()` counts from zero.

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
