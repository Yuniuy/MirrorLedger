# Test results (2026-12-26, China Standard Time)

## Observed online, official MoonBit Language Tour
- comparison: PASS: diff, duplicates, empty
- input validation: PASS: strict paths, sha256, sizes
- JSON round-trip: {"status":"identical","counts":{"unchanged":1},"paths":["a"]}
- real SHA-256 sample, combined comparator plus JSON parsing/output: see demo/report.json (observed 1 missing, 1 unexpected, 1 modified, 1 unchanged).

The browser compiles to JS locally. These tests used equivalent combined core source pasted into the official editor, not a project-level native build.

## Observed local Python
4 tests passed (hash/size, sorting/unicode, symlink rejection, empty directory).

## Not yet verified
- Native build and package imports, filesystem adapter, exit codes.
- Running the seven project test declarations with moon test.
- GitHub Actions execution, formal event eligibility and official acceptance.

## Public submission
Initial source publication on GitHub authorized; formal registration pending. Official rules require public development history, readable documentation, runnable examples, tests, recognized license and the participant understanding AI-assisted work. Registration/acceptance exact dates are per official organizer notice, not confirmed.
