# Multivariate process control: a principal component model of normal units with Hotelling's T2 and the
# residual Q, and a limit per variable as the plain rival. First written in the metal etch case
# (2026-11-30-metal-etch-pca); moved here at its second use (SECOM). Test: tests/test-pca.R.

# X: units by variables (normal units only). Variables with no spread are dropped; the rest scaled to unit
# variance. Components kept: the fewest explaining at least var_kept of the variance.
ea_pca_fit <- function(X, var_kept = 0.70) {
  mu <- colMeans(X); s <- apply(X, 2, stats::sd)
  use <- is.finite(s) & s > 0
  Z <- sweep(sweep(X[, use, drop = FALSE], 2, mu[use]), 2, s[use], "/")
  e <- eigen(stats::cov(Z), symmetric = TRUE)
  lam <- pmax(e[["values"]], 0); a <- which(cumsum(lam) / sum(lam) >= var_kept)[[1L]]
  list(mu = mu, s = s, use = use, P = e[["vectors"]][, seq_len(a), drop = FALSE], lam = lam[seq_len(a)], a = a, n = nrow(X), lam_all = lam)
}
# T2 and Q of new units; centre: an optional replacement for the model's mean (re-centring)
ea_pca_score <- function(m, X, centre = NULL) {
  mu <- if (is.null(centre)) m[["mu"]] else centre
  Z <- sweep(sweep(X[, m[["use"]], drop = FALSE], 2, mu[m[["use"]]]), 2, m[["s"]][m[["use"]]], "/")
  Tm <- Z %*% m[["P"]]
  R <- Z - Tm %*% t(m[["P"]])
  data.frame(t2 = rowSums(sweep(Tm^2, 2, m[["lam"]], "/")), q = rowSums(R^2))
}
# fold of each of n units: NULL leaves each unit out alone; k gives k folds of consecutive rows
ea_folds <- function(n, folds = NULL) if (is.null(folds)) seq_len(n) else cut(seq_len(n), folds, labels = FALSE)
# limits at level alpha each: T2 from the F distribution (new observations); Q from Box's approximation
# (g times a chi-squared on h degrees of freedom) matched to the mean and variance of the training units'
# Q, each computed with its fold left out of the fit
ea_pca_limits <- function(X, var_kept = 0.70, alpha = 0.01, folds = NULL) {
  m <- ea_pca_fit(X, var_kept); n <- nrow(X); a <- m[["a"]]
  fo <- ea_folds(n, folds)
  qloo <- numeric(n)
  for (f in unique(fo)) { i <- which(fo == f); mi <- ea_pca_fit(X[-i, , drop = FALSE], var_kept)
    mi[["P"]] <- if (mi[["a"]] >= a) mi[["P"]][, seq_len(a), drop = FALSE] else mi[["P"]]; mi[["lam"]] <- mi[["lam"]][seq_len(ncol(mi[["P"]]))]
    qloo[i] <- ea_pca_score(mi, X[i, , drop = FALSE])[["q"]] }
  g <- stats::var(qloo) / (2 * mean(qloo)); h <- 2 * mean(qloo)^2 / stats::var(qloo)
  list(model = m, t2 = a * (n - 1) * (n + 1) / (n * (n - a)) * stats::qf(1 - alpha, a, n - a), q = g * stats::qchisq(1 - alpha, h), q_loo = qloo)
}

# ---- the plain rival: a limit per variable ----
# each variable's distance from the normal units' mean in their standard deviations; a unit alarms when its
# largest distance passes the limit. ea_uni_fit's limit is the two-sided Bonferroni limit for 2 x alpha
# over the variables (a normal approximation; the metal etch case's review found it over-alarms);
# ea_uni_limit_cv sets it instead, like Q's, from the training units' largest distances with their fold
# left out: their (1 - 2 x alpha) quantile.
ea_uni_fit <- function(X, alpha = 0.01) {
  mu <- colMeans(X); s <- apply(X, 2, stats::sd); use <- is.finite(s) & s > 0
  list(mu = mu, s = s, use = use, limit = stats::qnorm(1 - 2 * alpha / (2 * sum(use))))
}
ea_uni_score <- function(u, X, centre = NULL) {
  mu <- if (is.null(centre)) u[["mu"]] else centre
  Z <- sweep(sweep(X[, u[["use"]], drop = FALSE], 2, mu[u[["use"]]]), 2, u[["s"]][u[["use"]]], "/")
  apply(abs(Z), 1L, max)
}
ea_uni_limit_cv <- function(X, alpha = 0.01, folds = NULL) {
  fo <- ea_folds(nrow(X), folds); z <- numeric(nrow(X))
  for (f in unique(fo)) { i <- which(fo == f); z[i] <- ea_uni_score(ea_uni_fit(X[-i, , drop = FALSE], alpha), X[i, , drop = FALSE]) }
  u <- ea_uni_fit(X, alpha); u[["limit"]] <- unname(stats::quantile(z, 1 - 2 * alpha)); u[["z_cv"]] <- z
  u
}
