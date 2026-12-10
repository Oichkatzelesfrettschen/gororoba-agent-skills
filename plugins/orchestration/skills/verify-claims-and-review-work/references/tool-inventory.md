# Tool inventory: evidence storage, query, and plotting

Each row is a package this skill draws on, named as Arch Linux packages it (other
distributions rename some); none is assumed installed, so check a launcher with
`command -v` before relying on it. The
`Runs as` column is the actual launcher name, which frequently
differs from the package name -- check this column before
concluding a tool is absent. A parenthesized `Runs as` cell is a note in place of a launcher, such as how the tool is
reached (a library, binding or plugin path to import or load, where its files live, how it is built), why the row
does not apply or the package is to be avoided, or `(unknown)` for a launcher not yet identified.

A row describes a package where it is installed, and the inventory spans more than one host: `command -v LAUNCHER` on
the current host decides presence, and a step that needs an absent launcher reports `not run` with the package name.

| Package | Runs as | Purpose |
|---|---|---|
| datasette | `datasette` | Serves SQLite evidence databases for interactive local review |
| gnuplot | `gnuplot` | Quick plotting for CSV, counters, and time-series data |
| graphviz | `dot`, `circo`, `neato` | Renders call, dependency, control-flow, and evidence graphs |
| jq | `jq` | JSON query and transformation tool for trace, package, and provenance records |
| miller | `mlr` | Streaming CSV, TSV, and JSON records processor for shell ETL |
| poppler | `pdfimages`, `pdftotext` | Extracts images and text from PDFs |
| python | `python3` | Primary scripting, ETL, analysis, and scientific runtime |
| python-numpy | (python-site-packages) | Numerical arrays for counter analysis, trace reduction, and scientific calculations |
| python-pandas | (python-site-packages) | Tabular data analysis for CSV, TSV, logs, and provenance tables |
| python-scipy | (python-site-packages) | Scientific routines for statistics, signal processing, fitting, and numerical experiments |
| qsv | `qsv` | Fast CSV slicing, indexing, joins, statistics, and validation |
| sqlite | `sqlite3` | SQLite shell for provenance databases and probe-result inspection |
| sqlite-utils | `sqlite-utils` | Builds and queries SQLite databases from structured records |
| visidata | `vd` | Interactive terminal exploration for CSV, TSV, JSON, and SQLite-derived evidence |
| yq | `yq` | YAML, TOML, XML, and JSON query helper for manifests and configs |
