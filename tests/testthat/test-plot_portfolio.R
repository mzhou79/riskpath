test_that("plot_portfolio returns three combined plots", {
  history <- matrix(rep(c(-0.02, 0.01), each = 20), ncol = 2)
  set.seed(42)
  results <- my_portfolio(history, c(0.5, 0.5), 100, 12, 20, 3)
  before <- results$paths
  plot <- plot_portfolio(results)
  expect_s3_class(plot, "patchwork")
  expect_true(inherits(plot, "ggplot"))
  expect_identical(results$paths, before)
  expect_false("plot" %in% names(results))
  expect_false("plots" %in% names(results))
})

test_that("plotting does not consume random numbers", {
  history <- matrix(0.01, 12, 1)
  results <- my_portfolio(history, 1, 100, 5, 3, 2)
  set.seed(99)
  before <- .Random.seed
  plot_portfolio(results)
  expect_identical(.Random.seed, before)
})

test_that("plot_portfolio requires a my_portfolio result", {
  expect_error(plot_portfolio(matrix(100, 2, 2)),
               "results must be an object returned by my_portfolio",
               fixed = TRUE)
  expect_error(plot_portfolio(NULL),
               "results must be an object returned by my_portfolio",
               fixed = TRUE)
})
