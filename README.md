# Equipment cards: the analyses behind the numbers

The equipment cards and the blog post on equipment utilization quote numbers from analyses of public equipment data. This repository holds those analyses: the write-ups, the code, the result tables and the figures. Anyone can rerun them from the original public data and check every number.

| Case | Equipment and question | Data |
|---|---|---|
| [`cases/2026-11-23-metropt3-compressor`](cases/2026-11-23-metropt3-compressor) | A metro train's air compressor: what normal operation looks like, and do the reported air leaks show beforehand? | MetroPT-3 (UCI, CC BY 4.0) |
| [`cases/2026-11-23-heavy-clay-line`](cases/2026-11-23-heavy-clay-line) | A brick production line: where is OEE lost, and does the plant's figure agree with its stop list? | Heavy clay OEE and downtime (Zenodo, CC BY 4.0) |
| [`cases/2026-11-30-secom-yield`](cases/2026-11-30-secom-yield) | A semiconductor line: do its process signals tell the entities that fail line test from those that pass, later in production? | SECOM (UCI, CC BY 4.0) |
| [`cases/2026-12-01-metropt-learned-detectors`](cases/2026-12-01-metropt-learned-detectors) | The same metro compressor: do learned anomaly detectors, fitted on 2020, catch the 2022 failures with fewer false alerts than a rule? | MetroPT-3 (UCI) and MetroPT, MetroPT2 (Zenodo), CC BY 4.0 |

Each case folder has its own README: what each file is, and where the numbers quoted on the cards and in the post come from.

## How the cases were run

- **Context first.** Each case starts from the machine and the data's reach (the census), before any statistics.
- **Data held back before the first look.** Where the data allowed, part of it was set aside before anything was read. Of that part, only the shape (rows, dates, columns) was looked at.
- **Rules fixed before each test.** Each hypothesis's deciding number and its lines for "supported", "rejected" and "cannot tell" were written in the case's `checkpoint.md` and committed before the data that judges them was read: the held-back part, or, for the compressor, the reported failure windows. Verdicts are written to files by the test scripts, not by hand.
- **Labelled after-the-test work.** Anything looked at after a verdict is in separate scripts and is called "described after the tests".
- **One independent review per case.** A separate instance of the AI assistant was given the case but not its conclusions. It reran the case, recomputed key numbers another way and looked for claims beyond the tests. Its findings were applied in the write-up. See `CONTRIBUTING.md` for how the work was done.

The write-ups and scripts mention commit hashes (for example `5fef500`). Those point to the author's private working history, where the rules were committed before each test. That history is not part of this repository.

## Rerunning

Requirements:
- **R** (the cases were run with R 4.6.1);
- **R packages:** `data.table`, `ggplot2` and `jsonlite`, plus `gghanji` for the chart theme;
- **`unzip` and `cut`** on the command line, and `shasum` or `sha256sum`;
- **for the learned-detector case:** the R package `isotree`, and [`uv`](https://docs.astral.sh/uv/) with Python 3.13, which installs the autoencoder's pinned PyTorch from the case's `py/uv.lock` on first use;
- **for `bin/ea`:** `git` and Rust's `cargo` ([rustup.rs](https://rustup.rs)).

`gghanji` is the author's MIT-licensed chart theme, in [github.com/iParkHanji/colorscheme-hanji](https://github.com/iParkHanji/colorscheme-hanji) (folder `gghanji`). To install it:

```r
install.packages(c("data.table", "ggplot2", "jsonlite", "isotree", "remotes"))
remotes::install_github("iParkHanji/colorscheme-hanji", subdir = "gghanji")
```

**With one command.** `bin/ea reproduce CASE` downloads the case's data from UCI and Zenodo, checks each file's size and sha256 against its record in `datasets/`, rebuilds the case from an empty cache, and compares the result with the published one:

```sh
bin/ea reproduce 2026-11-30-secom-yield
```

It ends with one verdict: `reproduced exactly` (every compared file identical), `reproduced` (the same verdicts, and table numbers equal to 9 significant digits), `verdicts reproduced, tables differ`, or `not reproduced`. `bin/ea` builds the tool, `ea`, from [github.com/ie-on-ai/engineer-ontology](https://github.com/ie-on-ai/engineer-ontology) at the commit `tools/ea.pin` names, once, outside this folder. `bin/ea steps CASE` prints the steps to do the same by hand.

**By hand**, from this folder:

```sh
Rscript bin/download-data.R                          # fetch the data from UCI and Zenodo, check each file's sha256
Rscript cases/2026-11-23-metropt3-compressor/run.R   # rebuild one case: out/, figures/ and case.json
Rscript cases/2026-11-23-heavy-clay-line/run.R
Rscript cases/2026-11-30-secom-yield/run.R
Rscript cases/2026-12-01-metropt-learned-detectors/run.R   # needs the 2022 files (about 2.9 GB)
```

**Where files go:**
- The data goes to `data/` and derived caches to `cache/`. Both are ignored by git. Set `EA_DATA_ROOT` or `EA_CACHE` to put them elsewhere.
- Each `run.R` rewrites its case's `out/`, `figures/` and `case.json`. `git diff` then shows anything that differs from the published results.

On the author's machine, a rerun from a fresh download reproduced every result table and figure byte for byte. Other machines, R versions or package versions may differ in the last digits or in the figures' pixels.

If a source changes its files, `bin/download-data.R` stops at the checksum. The records in `datasets/` give the size and sha256 of each file as it was used.

## Licences

- **Code** (`R/`, `bin/`, every `run.R`, `scripts/` and `py/`): MIT, see [`LICENSE`](LICENSE).
- **Text and figures** (the write-ups, checkpoints, READMEs, result tables and figures): Creative Commons Attribution 4.0 International, see [`LICENSE-TEXT.md`](LICENSE-TEXT.md).
- **Data:** not included. Each dataset keeps its own licence, given in its record in `datasets/` and below. Cite the datasets when you use them:
  - **MetroPT-3:** Davari, N., Veloso, B., Ribeiro, R., & Gama, J. (2023). MetroPT-3 Dataset. UCI Machine Learning Repository. https://doi.org/10.24432/C5VW3R. Licence: Creative Commons Attribution 4.0 International (CC BY 4.0), as stated on the UCI page.
  - **Heavy clay:** Ntoas, P. (2025). Overall Equipment Effectiveness and Downtime datasets in Heavy Clay production line (1.0). Zenodo. https://doi.org/10.5281/zenodo.17855209. Licence: Creative Commons Attribution 4.0 International (CC BY 4.0), as stated on the Zenodo page and in its README.md.
  - **SECOM:** McCann, M., & Johnston, A. (2008). SECOM [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C54305. Licence: Creative Commons Attribution 4.0 International (CC BY 4.0), as stated on the UCI page.
  - **MetroPT and MetroPT2 (2022):** Veloso, B., Ribeiro, R. P., Gama, J., & Pereira, P. M. (2022). The MetroPT dataset for predictive maintenance. Scientific Data, 9, 764. https://doi.org/10.1038/s41597-022-01877-3. Data: Zenodo, https://doi.org/10.5281/zenodo.6854240 and https://doi.org/10.5281/zenodo.7766691. Licence: Creative Commons Attribution 4.0 International (CC BY 4.0), as stated on the Zenodo record.

Copyright © 2026 Kay Park.
