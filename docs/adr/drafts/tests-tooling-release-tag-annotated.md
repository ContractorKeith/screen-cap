# NNNN. Releases are cut from annotated tags whose message is the release notes

- Status: Accepted
- Date: 2026-11-28
- Code: `.github/workflows/release.yml`

## Context
The release workflow runs on a pushed `v<version>` tag.

## Decision
Push an annotated tag (`git tag -a v0.1.0 -m "notes" && git push origin v0.1.0`). The tag message becomes the release notes. `actions/checkout@v4` can leave a lightweight copy of the tag, so the workflow fetches the annotated object with `git fetch --force origin "refs/tags/$GITHUB_REF_NAME:refs/tags/$GITHUB_REF_NAME"`.

## Consequences
A lightweight tag, or skipping the forced fetch, produces notes taken from the commit message instead of the tag message.
