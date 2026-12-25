# Practical integration

## 1. Static site deployment
Generate a baseline after all URL and content rewriting, using the final staging directory.
Then inspect the actual local directory that will be uploaded.

    mirrorledger snapshot staging > baseline.json
    mirrorledger --diff-only verify baseline.json actual-deploy

Exit 0 means identical, 1 means a real difference, 2 means an invalid or unreadable input.
Store baseline.json outside both directories and keep it with build metadata.

## 2. Disaster recovery check
A clean backup can be restored to a temporary local directory, compared to the original
recorded baseline, and checked before switching traffic. Avoid destructive cleanup:
MirrorLedger never deletes files; it only reports differences.

    mirrorledger --details --diff-only verify baseline.json restored-site

The evidence contains the expected and actual byte counts and SHA-256 hashes (null on
the side where a file does not exist). Report counts still include unchanged files.

## 3. Two static artifacts with no direct access to the origin
Generate a manifest in each environment and copy just the JSON files to an offline
machine. The file contents never need to be sent to the checking machine.

    mirrorledger baseline.json candidate.json

Hashes reveal equality but are not encryption or proof of authenticity. Obtain
the trusted baseline through an authenticated release process. This tool does not
check live HTTP, signatures, redirects or dynamic web application state.

## Running without a prebuilt executable
Replace each mirrorledger invocation with: moon run cmd/main --target native --
from the project directory. The GitHub Actions workflow additionally builds a Linux
executable when the tests pass. Snapshot traversal rejects symlinks and special
files; use a stable directory rather than an actively changing deployment.

## Data protection
Reports contain relative file paths and hashes. Review them before sharing;
do not snapshot private documents for a public bug report.
