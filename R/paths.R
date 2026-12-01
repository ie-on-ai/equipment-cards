# Where things live: the repository, the data and the cache. By default the data goes to data/ and the cache to
# cache/ inside the repository (both ignored by git); set EA_DATA_ROOT or EA_CACHE to put them elsewhere.
# Data is never edited; a dataset is known by its record in datasets/, and bin/download-data.R fetches it.

ea_repo_root <- function(start = getwd()) {
  d <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(d, "R", "paths.R")) && dir.exists(file.path(d, "datasets"))) return(d)
    up <- dirname(d)
    if (identical(up, d)) stop("repo root not found above: ", start)
    d <- up
  }
}

ea_data_root <- function() {
  path.expand(Sys.getenv("EA_DATA_ROOT", unset = file.path(ea_repo_root(), "data")))
}

ea_cache_root <- function() {
  d <- path.expand(Sys.getenv("EA_CACHE", unset = file.path(ea_repo_root(), "cache")))
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  d
}

ea_dataset <- function(name) {
  f <- file.path(ea_repo_root(), "datasets", paste0(name, ".json"))
  if (!file.exists(f)) stop("no dataset record: ", f)
  d <- jsonlite::fromJSON(f, simplifyVector = FALSE)
  d[["path"]] <- file.path(ea_data_root(), d[["rel_path"]])
  d
}

ea_dataset_verify <- function(name) {
  d <- ea_dataset(name)
  if (!dir.exists(ea_data_root())) stop("data root not found: ", ea_data_root())
  if (!file.exists(d[["path"]])) stop("file not found: ", d[["path"]])
  if (!is.null(d[["bytes"]])) {
    got_bytes <- file.size(d[["path"]])
    if (!isTRUE(got_bytes == d[["bytes"]])) stop("size mismatch for ", name, ": ", got_bytes, " bytes, expected ", d[["bytes"]])
  }
  out <- if (nzchar(Sys.which("shasum"))) suppressWarnings(system2("shasum", c("-a", "256", shQuote(d[["path"]])), stdout = TRUE, stderr = FALSE)) else
    suppressWarnings(system2("sha256sum", shQuote(d[["path"]]), stdout = TRUE, stderr = FALSE))
  if (length(out) == 0L) stop("sha256 failed for ", name, " (needs shasum or sha256sum)")
  got <- sub(" .*$", "", out[[1]])
  if (!identical(got, d[["sha256"]])) stop("sha256 mismatch for ", name)
  invisible(TRUE)
}
