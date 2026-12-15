#include <Rcpp.h>
#include <algorithm>
#include <cmath>
#include <limits>
using namespace Rcpp;

// Historical-day indices arrive from R as 1-based matrix entries.
// The inner loops allocate no per-path vectors and store no portfolio paths.
// [[Rcpp::export]]
List riskpath_optimize_cpp(const NumericMatrix& history,
                           const IntegerMatrix& indices,
                           const NumericMatrix& weight_grid,
                           double initial_value,
                           double threshold = 0.20) {
  const int horizon = indices.nrow();
  const int simulations = indices.ncol();
  const int assets = history.ncol();
  const int candidates = weight_grid.nrow();
  if (history.nrow() < 1 || assets < 1 || candidates < 1 ||
      horizon < 1 || simulations < 1 || weight_grid.ncol() != assets ||
      !std::isfinite(initial_value) || initial_value <= 0.0 ||
       !std::isfinite(threshold) || threshold < 0.0 || threshold > 1.0) {
      stop("Invalid input to C++ portfolio optimizer");
  }
  
  int best = -1;
  int best_exceedances = simulations + 1;
  double best_mean_dd = std::numeric_limits<double>::infinity();
  double best_mean_terminal = -std::numeric_limits<double>::infinity();
  
  for (int c = 0; c < candidates; ++c) {
    int exceedances = 0;
    double sum_max_drawdown = 0.0;
    double sum_terminal = 0.0;
    for (int s = 0; s < simulations; ++s) {
      double value = initial_value;
      double peak = value;
      double max_dd = 0.0;
      for (int t = 0; t < horizon; ++t) {
        const int row = indices(t, s) - 1;
        if (row < 0 || row >= history.nrow()) stop("Invalid bootstrap index");
        double ret = 0.0;
        for (int a = 0; a < assets; ++a) {
          ret += weight_grid(c, a) * history(row, a);
        }
        value *= 1.0 + ret;
        if (value > peak) peak = value;
        const double dd = 1.0 - value / peak;
        if (dd > max_dd) max_dd = dd;
      }
      if (max_dd >= threshold - 1e-12) ++exceedances;
      sum_max_drawdown += max_dd;
      sum_terminal += value;
    }
    const double mean_dd = sum_max_drawdown / simulations;
    const double mean_terminal = sum_terminal / simulations;
    // Exact count first; tolerance resolves numerical noise on tie metrics.
    const bool better = (exceedances < best_exceedances) ||
      (exceedances == best_exceedances &&
      (mean_dd < best_mean_dd - 1e-12 ||
      (std::abs(mean_dd - best_mean_dd) <= 1e-12 &&
      mean_terminal > best_mean_terminal + 1e-9)));
    if (better) {
      best = c;
      best_exceedances = exceedances;
      best_mean_dd = mean_dd;
      best_mean_terminal = mean_terminal;
    }
  }
  return List::create(_["best_index"] = best + 1,
                      _["exceedances"] = best_exceedances,
                      _["mean_max_drawdown"] = best_mean_dd,
                      _["mean_terminal_value"] = best_mean_terminal);
}

// [[Rcpp::export]]
List riskpath_winner_cpp(const NumericMatrix& history,
                         const IntegerMatrix& indices,
                         const NumericVector& weights,
                         double initial_value) {
  const int horizon = indices.nrow();
  const int simulations = indices.ncol();
  const int assets = history.ncol();
  if (history.nrow() < 1 || assets < 1 || weights.size() != assets ||
      horizon < 1 || simulations < 1 || !std::isfinite(initial_value) ||
      initial_value <= 0.0) {
    stop("Invalid input to C++ winning-portfolio evaluator");
  }
  NumericVector terminal(simulations);
  NumericVector max_dd(simulations);
  for (int s = 0; s < simulations; ++s) {
    double value = initial_value;
    double peak = value;
    double largest_dd = 0.0;
    for (int t = 0; t < horizon; ++t) {
      const int row = indices(t, s) - 1;
      if (row < 0 || row >= history.nrow()) stop("Invalid bootstrap index");
      double ret = 0.0;
      for (int a = 0; a < assets; ++a) ret += weights[a] * history(row, a);
      value *= 1.0 + ret;
      if (value > peak) peak = value;
      largest_dd = std::max(largest_dd, 1.0 - value / peak);
    }
    terminal[s] = value;
    max_dd[s] = largest_dd;
  }
  return List::create(_["terminal_values"] = terminal,
                      _["maximum_drawdowns"] = max_dd);
}
