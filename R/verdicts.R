# Verdicts: a hypothesis is decided by a rule fixed before its test runs. Each test writes a
# one-row verdict file; the assembler puts those files into case.json, so no verdict is typed.

# A share against two fixed lines: supported at or above hi, rejected at or below lo,
# cannot_tell between them, when the share is missing, or when there are too few to judge.
ea_verdict <- function(share, n, hi, lo, n_min) {
  if (is.na(share) || n < n_min) return("cannot_tell")
  if (share >= hi) return("supported")
  if (share <= lo) return("rejected")
  "cannot_tell"
}

.ea_verdicts <- c("supported", "rejected", "cannot_tell")

ea_write_verdict <- function(id, verdict, number, text, dir = "out") {
  if (!(verdict %in% .ea_verdicts)) stop("verdict must be supported, rejected or cannot_tell, got: ", verdict)
  data.table::fwrite(data.table::data.table(hypothesis = id, verdict = verdict, deciding_number = number, deciding_text = text),
                     file.path(dir, paste0("verdict-", id, ".csv")))
}

# tests: a table with columns hypothesis, script, output (one row per hypothesis with a verdict).
# Touches only: tests, verdicts, and each hypothesis's status. A hypothesis still proposed or agreed
# with no verdict file (a new hypothesis written after an earlier test, not yet run) is left as it is;
# any other hypothesis without one stops the assembly.
ea_assemble <- function(case_json, verdict_dir, tests) {
  x <- jsonlite::fromJSON(case_json, simplifyVector = FALSE)
  ids <- vapply(x[["hypotheses"]], function(h) h[["id"]], "")
  have <- sub("^verdict-(.*)[.]csv$", "\\1", list.files(verdict_dir, pattern = "^verdict-.*[.]csv$"))
  extra <- setdiff(have, ids)
  if (length(extra)) stop("verdict file with no hypothesis: ", paste(extra, collapse = ", "))
  tl <- list(); vl <- list()
  for (k in seq_along(ids)) {
    id <- ids[[k]]
    f <- file.path(verdict_dir, paste0("verdict-", id, ".csv"))
    if (!file.exists(f)) {
      if (identical(x[["hypotheses"]][[k]][["status"]], "proposed") || identical(x[["hypotheses"]][[k]][["status"]], "agreed")) next
      stop("missing verdict for ", id)
    }
    v <- data.table::fread(f)
    if (nrow(v) > 1L) stop("more than one verdict row for ", id)
    if (nrow(v) == 0L || !identical(as.character(v[["hypothesis"]][[1L]]), id)) stop("missing verdict for ", id)
    if (!(v[["verdict"]][[1L]] %in% .ea_verdicts)) stop("unknown verdict for ", id, ": ", v[["verdict"]][[1L]])
    tt <- tests[tests[["hypothesis"]] == id, ]
    if (nrow(tt) != 1L) stop("no single test listed for ", id)
    tid <- paste0("T", sub("^H", "", id))
    tl[[length(tl) + 1L]] <- list(id = tid, hypothesis = id, script = tt[["script"]][[1L]], output = tt[["output"]][[1L]])
    vl[[length(vl) + 1L]] <- list(hypothesis = id, verdict = v[["verdict"]][[1L]], deciding_number = v[["deciding_number"]][[1L]],
                    deciding_text = v[["deciding_text"]][[1L]], test = tid)
    x[["hypotheses"]][[k]][["status"]] <- "tested"
  }
  x[["tests"]] <- tl; x[["verdicts"]] <- vl
  x
}

ea_assemble_write <- function(case_json, verdict_dir, tests) {
  x <- ea_assemble(case_json, verdict_dir, tests)
  writeLines(jsonlite::toJSON(x, auto_unbox = TRUE, pretty = 2, null = "null", na = "null", digits = NA), case_json)
  invisible(x)
}
