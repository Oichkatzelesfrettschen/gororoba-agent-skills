# Tool inventory: document extraction and publishing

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
| github-cli | `gh` | GitHub issue, PR, repository, and automation CLI for upstream coordination |
| ocrmypdf | `ocrmypdf` | Adds OCR text layers to PDFs for searchable documentation evidence |
| qpdf | `qpdf` | PDF structure inspection, repair, linearization, and object/page transformation |
| tesseract | `tesseract` | OCR engine for scanned manuals, schematics, and evidence images |
