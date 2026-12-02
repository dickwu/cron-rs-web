# Changelog

cron-rs-web shares version numbers with cron-rs.

## Unreleased

- Release workflow: the Homebrew step updates all four formula entries (macOS
  arm64/x86_64, Linux arm64/x86_64) from the published assets, using
  `scripts/update-tap.sh`, and pushes to dickwu/homebrew-tap. It now fails
  loudly when `HOMEBREW_TAP_TOKEN` is missing instead of passing green
  (`continue-on-error` removed). CI shellchecks the script and renders the
  formula for the latest release.

## 0.1.8

- Release workflow: the macOS builds use `macos-15-intel` (x86_64) and `macos-15` (arm64). The `macos-14` image is no longer supported, so the v0.1.7 release run failed and published nothing; 0.1.8 replaces it.

## 0.1.7

- All npm dependencies updated to latest: TypeScript 7, @types/node 26, Next 16.4, React 19.3. `server/` crates updated with `cargo update`.
- GitHub Actions moved to current majors; builds run on Node 24.

## 0.1.6

- Faster run-log loading (virtualized viewer, byte-range fetches), hook management UI, and code-review fixes.
