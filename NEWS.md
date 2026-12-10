# riskpath (development version)

* Created an installable R package based on the Advanced Programming midterm.
* Added `my_portfolio()` to simulate up to five assets from either ticker
  symbols or a supplied historical returns matrix.
* Preserved moving block bootstrap simulation, portfolio risk summaries,
  and three visualization functions.
* Added `testthat` tests and a GitHub Actions package-check workflow.

* `my_portfolio()` now returns a combined three-panel plot in `$plot` and individual plots in `$plots`; printing the result shows drawdown metrics and plots.
* Added descriptive `probability_drawdown_ge_threshold` metric (retaining the original `probability_20pct_decline`).
