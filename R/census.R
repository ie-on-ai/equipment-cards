# Census: what is actually in the data, before anything is interpreted.
# Masked cells ("****") and blanks are counted and become NA; they are never read as 0.

.ea_parse <- function(x, masks) {
  x <- as.character(x)
  masked <- !is.na(x) & x %in% masks
  val <- suppressWarnings(as.numeric(x))
  list(masked = masked, val = val, bad = !is.na(x) & !masked & is.na(val))
}

# Numbers from a text column: masks and NA become NA; anything else that is not a number stops.
ea_unmask <- function(x, masks = c("****", "")) {
  p <- .ea_parse(x, masks)
  if (any(p[["bad"]])) stop("non-numeric value in ", sum(p[["bad"]]), " cells")
  p[["val"]][p[["masked"]]] <- NA_real_
  p[["val"]]
}

# One row per column: how many cells, how many missing or masked, how many distinct values,
# what share of the rest are numbers, and their range when all of them are.
ea_census <- function(dt, masks = c("****", "")) {
  data.table::rbindlist(lapply(names(dt), function(nm) {
    x <- dt[[nm]]
    p <- .ea_parse(x, masks)
    live <- !is.na(x) & !p[["masked"]]
    n_live <- sum(live)
    numeric_ok <- if (n_live == 0L) NA_real_ else if (is.numeric(x)) 1 else mean(!p[["bad"]][live])
    all_num <- !is.na(numeric_ok) && numeric_ok == 1 && !inherits(x, "POSIXct")
    v <- if (is.numeric(x)) as.numeric(x)[live] else p[["val"]][live]
    data.table::data.table(
      column = nm, class = class(x)[[1]], n = length(x),
      n_missing = sum(is.na(x)), n_masked = sum(p[["masked"]]),
      n_distinct = data.table::uniqueN(x[live]),
      numeric_ok = numeric_ok,
      min = if (all_num) min(v) else NA_real_,
      max = if (all_num) max(v) else NA_real_,
      example = if (n_live == 0L) NA_character_ else as.character(x[live][[1]]))
  }))
}

# Time must be a real timestamp with no missing value: text or NA would compare as "in order".
.ea_check_time <- function(t) {
  if (!inherits(t, "POSIXct")) stop("time must be POSIXct, got ", class(t)[[1]])
  if (anyNA(t)) stop("time has ", sum(is.na(t)), " missing values")
  invisible(TRUE)
}

# Is time non-decreasing along the row index? Rows are read in index order and never sorted
# by time, so a backward step is reported instead of hidden. The backward rows' index values
# are returned in a column named `i`.
ea_time_order <- function(dt, time_col, index_col) {
  .ea_check_time(dt[[time_col]])
  o <- order(dt[[index_col]])
  t <- dt[[time_col]][o]; idx <- dt[[index_col]][o]
  back <- which(diff(as.numeric(t)) < 0) + 1L
  per <- data.table::data.table(t = t)[, list(rows = .N), by = t]
  list(monotone = length(back) == 0L, n_backward = length(back),
       backward_rows = data.table::data.table(i = idx[back]),
       rows_per_stamp = per[, list(n_stamps = .N), keyby = rows])
}

# Stretches where consecutive times (in the order given) are further apart than the threshold.
ea_gaps <- function(times, min_gap_minutes) {
  .ea_check_time(times)
  d <- as.numeric(diff(as.numeric(times))) / 60
  k <- which(d > min_gap_minutes)
  data.table::data.table(start = times[k], end = times[k + 1L], gap_minutes = d[k])
}

# A file can be several tables stacked end to end: time then restarts at each join.
# Returns dt in index order with a `block` column that starts at 1 and goes up wherever
# time steps backward. Check this before treating any file as one time series.
ea_blocks <- function(dt, time_col, index_col) {
  .ea_check_time(dt[[time_col]])
  o <- dt[order(dt[[index_col]])]
  o[, block := 1L + cumsum(c(FALSE, diff(as.numeric(o[[time_col]])) < 0))]
  o[]
}
