# archive — superseded reports

The current report is `../../REPORT.md`. This directory holds the reports it
replaced, one file per version: `v4-20261026.md`, `v3-20261016.md`, and so on.

When a new series supersedes the current one (v6, v7, …):

1. move `../../REPORT.md` to `v<series>-<YYYYMMDD>.md` in this directory;
2. put the new report at `../../REPORT.md`;
3. keep the old raw logs under `../../data/driver/v<series>-<YYYYMMDD>/`;
4. update `../../data/driver/README.md` and `../../README.md`;
5. tag the tested state (`v<series>-…`) and cite the tag, not the branch tip.
