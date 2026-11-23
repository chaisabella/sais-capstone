# How this dataset was built

This paper uses no original survey or administrative data. Every figure comes
from a published source listed in `SOURCES.md`. This file records how those
figures got into `manufacturing_employment.csv` and `key_figures.csv`, so the
provenance of each number is auditable.

## What was and was not automated

Nothing here was scraped. The two files were built in different ways, and the
difference matters for how much you should trust each.

**`manufacturing_employment.csv` is reproducible from source.** Run:

```
python code/fetch_data.py
```

This downloads both Bureau of Labor Statistics series through FRED's public
CSV endpoint, which needs no API key, keeps the January observation for each
year from 1990 to 2024, and rewrites the file. To confirm the committed file
matches FRED without overwriting it:

```
python code/fetch_data.py --check
```

The committed version of this file was originally transcribed by hand from
the FRED series pages, then spot-checked against a second independent read of
the same pages for eleven years per series (1990, 1995, 2000, 2005, 2009,
2010, 2015, 2019 or 2020, 2022, 2023, 2024). All twenty-two spot-checks
matched. `fetch_data.py` was written afterwards so the file no longer depends
on that transcription. Run `--check` before submission.

**`key_figures.csv` is a hand-compiled audit trail.** Each row records one
figure cited in the paper, with its value, period, geography, source, and a
`verification_status` field. These were read from the sources individually;
there is no script, because the sources are PDFs, news articles, and
evaluation reports with no common machine-readable format. The
`verification_status` column is the honest record of how far each figure has
been checked:

- `verified` — read directly from the cited source.
- `NEEDS VERIFICATION` — taken from a secondary compilation and not yet
  confirmed against the primary source.
- `JOURNALISTIC` — a rounded figure reported in news coverage rather than
  drawn from the underlying statistical table.

Three rows are currently not `verified`. They are listed under "Outstanding
verification" in `SOURCES.md`.

## Series choices that affect the numbers

**Seasonal adjustment.** Both series are the seasonally adjusted versions,
`CLEV439MFG` and `DETR826MFG`. FRED also publishes non-seasonally-adjusted
variants whose IDs end in `MFGN`. An earlier version of this dataset mixed the
two bases, which is not valid for a comparison between the metros. If you
re-pull these series, check the ID suffix.

**January observations.** The CSV keeps one observation per year, from
January, and the figure states this convention. A January value is not
necessarily the year's high. Detroit's highest reading since 2010 is 262,461
in December 2018, while January 2019 reads 256,434. The paper quotes the
December 2018 peak, so the text and the figure are consistent with each other
but describe different things: the figure shows the shape of the two
trajectories, the text quotes the series maximum.

**Revisions.** BLS revises these series. A `--check` run that reports
differences is not necessarily an error; it may mean the data changed after
this file was built. Record the date of any re-pull.

**Coverage at the time of writing.** Cleveland ran through December 2024 and
Detroit through October 2026. The two series end at different dates, so a
"most recent value" comparison between the metros is not like-for-like. The
paper compares them at 2010 and 2024 and reports Detroit's later figures
separately.

## Figures

`code/figures.py` builds Figure 1 from `manufacturing_employment.csv` and
Figure 2 from values hard-coded out of the DMACS (2017) transportation survey,
which publishes no downloadable dataset. Run:

```
python code/figures.py
```

An earlier version of Figure 2 charted Ford's (2018) housing-recovery shares
by area within Cuyahoga County. It was removed because Ford does not state the
baseline his percentages are calculated against, so it is not clear whether
"31 percent recovered" means values stand at 31 percent of their pre-crisis
level or that 31 percent of the lost value has been regained. The figures are
still cited in the text, attributed to Ford's measure rather than restated as
a share of anything in particular. If you obtain the full report and the
baseline is defined there, the chart can be reinstated; the code for it is in
this file's git history.

## Reproducing everything

From the repository root, with Python 3.8 or later and matplotlib installed:

```
python code/fetch_data.py --check     # confirm the data still matches FRED
python code/make_key_figures.py       # rebuild the audit trail
python code/figures.py                # rebuild both figures
```
