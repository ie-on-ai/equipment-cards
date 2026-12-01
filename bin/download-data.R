#!/usr/bin/env Rscript
# Download every dataset the cases use, from its original source, into the data folder (data/ in this
# repository, or EA_DATA_ROOT), and check each file's size and sha256 against its record in datasets/.
# Run from anywhere inside the repository:  Rscript bin/download-data.R
# A file already present and matching is left as it is. Nothing is unpacked; the cases read the files as
# downloaded. Read each source's terms (in the record and on its page) before using the data.
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)][[1]])))
source(file.path(here, "..", "R", "paths.R"))
setwd(file.path(here, ".."))
options(timeout = max(3600, getOption("timeout")))
for (f in sort(list.files("datasets", pattern = "[.]json$"))) {
  name <- sub("[.]json$", "", f); d <- ea_dataset(name)
  ok <- file.exists(d[["path"]]) && isTRUE(tryCatch(ea_dataset_verify(name), error = function(e) FALSE))
  if (ok) { message("present and verified: ", name); next }
  dir.create(dirname(d[["path"]]), recursive = TRUE, showWarnings = FALSE)
  message("downloading ", name, " from ", d[["download_url"]])
  tmp <- paste0(d[["path"]], ".part")
  utils::download.file(d[["download_url"]], tmp, mode = "wb", quiet = TRUE)
  file.rename(tmp, d[["path"]])
  ea_dataset_verify(name)
  message("verified: ", name, " (", d[["bytes"]], " bytes)")
}
message("all datasets present and verified under ", ea_data_root())
