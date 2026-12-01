# Cycles of an on/off state, from real timestamps. One cycle = a stretch with the state on and the
# stretch with it off that follows. A hole in the record longer than max_gap_s ends a cycle there
# instead of bridging it; a cycle whose end is not seen is kept and marked open.
# t in seconds, on = logical, value = a reading taken along (its level at switch-on and its peak
# while on are returned).
ea_cycles <- function(t, on, value, max_gap_s = 5) {
  if (anyNA(t) || anyNA(on)) stop("time or state has missing values")
  seg <- cumsum(c(TRUE, diff(t) > max_gap_s))
  run <- data.table::rleid(seg, on)
  x <- data.table::data.table(t = t, on = on, value = value, seg = seg, run = run)
  r <- x[, list(on = on[1L], seg = seg[1L], t0 = t[1L], t1 = t[.N], v0 = value[1L], peak = max(value)), by = run]
  r[, next_t0 := data.table::shift(t0, -1L)]; r[, next_seg := data.table::shift(seg, -1L)]; r[, next_on := data.table::shift(on, -1L)]
  r[, nn_t0 := data.table::shift(t0, -2L)]; r[, nn_seg := data.table::shift(seg, -2L)]
  o <- r[on == TRUE]
  o[, heat_ended := !is.na(next_seg) & next_seg == seg & next_on == FALSE]
  o[, cool_ended := heat_ended & !is.na(nn_seg) & nn_seg == seg]
  data.table::data.table(t_on = o[["t0"]],
             heat_s = ifelse(o[["heat_ended"]], o[["next_t0"]] - o[["t0"]], o[["t1"]] - o[["t0"]]),
             cool_s = ifelse(o[["cool_ended"]], o[["nn_t0"]] - o[["next_t0"]], NA_real_),
             closed = o[["heat_ended"]], temp_at_on = o[["v0"]], temp_peak = o[["peak"]])
}
