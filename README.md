# riskpath

`riskpath` simulates possible future portfolio values by sampling **consecutive
blocks of historical daily returns** (moving block bootstrap). It preserves
contemporaneous relationships among assets and within-block serial dependence.
This is an R package adaptation of the author's PHS 7045 midterm project:
https://github.com/mzhou79/Advanced-Programming-Midterm

## Installation

Install package-development tools once:

```r
install.packages(c("devtools", "roxygen2", "testthat"))
```

From a local clone of this repository, open `riskpath.Rproj` in RStudio and run:

```r
devtools::install(dependencies = TRUE)
library(riskpath)
```

After this project is published to `mzhou79/riskpath`, users can also install it
using `devtools::install_github("mzhou79/riskpath")`.

## Main functions

`riskpath` has three main functions:

| Function | What it does |
|---|---|
| `my_portfolio()` + `plot_portfolio()` | Simulate the risk of a portfolio you specify, then plot it |
| `build_portfolio()` | Find the weights for a set of tickers that minimize drawdown risk |
| `compare_portfolio()` | Simulate two portfolios and compare their risk side by side |

All three accept either **ticker symbols** (1–5 per portfolio) or a numeric
**matrix of daily simple returns**, and share the same simulation settings:
`initial_value`, `horizon` (trading days, at most 500), `n_sim`, and
`block_size`.

### 1. Simulate risk for a given portfolio

```r
library(riskpath)

set.seed(123)
results <- my_portfolio(
  returns = c("GS", "VOO", "SCHD"),
  weights = c(0.3, 0.4, 0.3),
  initial_value = 10000,
  horizon = 200,
  n_sim = 5000,
  block_size = 10
)

# Risk measures: 95% VaR, 95% ES, mean maximum drawdown,
# and probability of a drawdown >= 20%
print(results$metrics)

# Three-panel figure: simulated paths, terminal losses, maximum drawdowns
plot_portfolio(results)
```

`plot_portfolio()` builds its plots from the paths stored in `results`, so it
does not rerun the simulation. The raw simulated paths are in
`results$paths`, a `(horizon + 1)` × `n_sim` matrix.

### 2. Find the optimal weights for a set of tickers

```r
set.seed(123)
result2 <- build_portfolio(
  returns = c("QQQ", "VOO", "SCHD"),
  initial_value = 10000,
  horizon = 252,
  n_sim = 5000,
  block_size = 10
)

print(result2$weights)   # optimal weights
print(result2)           # weights plus VaR, ES, drawdown statistics, mean ending amount
```

`build_portfolio()` searches every long-only allocation in 5% steps, with at
least 5% in each asset. It picks the allocation with the **lowest simulated
probability of a maximum drawdown of 20% or more**. Every candidate is
evaluated on the same bootstrap scenarios, so the comparison between
allocations is fair. Ties go to the allocation with the lower mean maximum
drawdown, then the higher mean ending value.

### 3. Compare two portfolios

```r
set.seed(123)
results3 <- compare_portfolio(
  returns1 = c("QQQ", "VOO", "SCHD"),
  weights1 = c(0.3, 0.4, 0.3),

  returns2 = c("QQQ", "VOO", "SCHD"),
  weights2 = c(0.5, 0.3, 0.2),

  initial_value = 10000,
  horizon = 200,
  n_sim = 5000,
  block_size = 10
)

print(results3)          # side-by-side table of risk measures
results3$summary         # the same comparison as a data frame
plot_portfolio(results3$portfolio1)   # full results for either portfolio
```

The two portfolios may hold different tickers. Both are simulated with the
same `initial_value`, `horizon`, `n_sim`, and `block_size`, but each
portfolio gets its own bootstrap draws. Small differences between them can
therefore reflect simulation noise, so increase `n_sim` when the portfolios
are close.

### Data source

For ticker inputs, these functions download **adjusted closing prices from
Yahoo Finance for the preceding five years**. They align trading days
across instruments and compute simple daily returns. This requires an
internet connection and the `quantmod` package. Prices are downloaded each
time you run a function, so results can change. For a reproducible
analysis, save the returns and pass them in as a matrix instead.

## Reproducible offline example

```r
set.seed(123)
history <- matrix(rnorm(900, 0.0003, 0.012), ncol = 3)
result <- my_portfolio(
  returns = history,
  weights = c(0.3, 0.4, 0.3),
  initial_value = 10000,
  horizon = 100,
  n_sim = 500,
  block_size = 10
)
result$metrics
result$plot
```

## Parameters

* `returns`: 1–5 ticker symbols **or** a numeric historical-return matrix with
  1–5 columns; matrix entries must be finite simple daily returns greater than
  `-1` (e.g., 0.01 means a 1% gain).
* `weights`: numeric nonnegative portfolio weights in asset order; must sum to 1.
* `initial_value`: starting portfolio amount; positive.
* `horizon`: simulated future trading days; positive integer.
* `n_sim`: number of simulated paths; positive integer.
* `block_size`: trading days per historical block; positive integer not greater
  than the number of available historical returns.

The main output is a `riskpath_result` list containing a matrix of paths with
`horizon + 1` rows and `n_sim` columns, plus risk metrics and the combined three-panel `plot`. `VaR` and `ES` are
terminal losses expressed as fractions of the starting balance. A negative VaR
means even that selected loss quantile represents a gain. Drawdown statistics
measure maximum peak-to-trough declines within each simulated trajectory.

## Development cycle

```r
devtools::load_all()  # Work on the package without installing it
# Edit R/ code, and add roxygen2 documentation above functions
devtools::document()  # Regenerate man/ and NAMESPACE
devtools::test()      # Run tests/testthat
devtools::check()     # Run R CMD check
```

Each function is written, documented, tested, checked, then committed.
The package uses `testthat` edition 3. See `tests/testthat/`.

## Assumptions and limitations

* Holdings are rebalanced **daily to fixed weights**.
* Blocks are drawn with replacement from overlapping historical blocks.
* No trading costs, fees, or taxes are included.
* This is a simulation of historical-return patterns, **not** a guarantee of
  future outcomes. Results depend strongly on the chosen historical period and
  block length.

## Risk statistics and combined plot

`result$metrics` contains `VaR` and `ES` (terminal losses relative to the
starting investment), `mean_max_decline` (mean of each path's maximum
peak-to-trough decline), and `probability_20pct_decline` (fraction of paths
with maximum drawdown at least 20%). Values are proportions, so multiply
by 100 to express them as percentages. The general name
`probability_drawdown_ge_threshold` is also available when calling
`riskpath_metrics()` with a different threshold.

`result$plot` contains all three plots in one vertical figure via
`patchwork`. Calling `print(result)` displays the summary metrics and this
figure. Assigning a result to a variable in R does not automatically print
it; call `print(result)` or `result$plot` to display it.
