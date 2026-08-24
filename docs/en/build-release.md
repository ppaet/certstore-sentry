# Build and release

[简体中文](../zh-CN/build-release.md)

## Backend

The repository requires Go 1.24 or newer. `make build-backend` builds the current platform, while `make cross` cross-compiles Windows and macOS amd64/arm64 targets. Run collector tests on each target before a release; successful cross-compilation does not prove access to that platform's certificate stores.

## Flutter

The frontend is verified with Flutter 3.47.1 stable and Dart 3.13.1 or newer. `make build-web` produces the Web bundle. Windows, Linux, macOS, Android, and iOS use Flutter's standard build commands. Desktop builds need their native toolchains, and iOS builds require macOS.

GitHub Actions compiles on the relevant operating systems but does not publish artifacts or create releases. Never commit `frontend/build/`, `.dart_tool/`, the Flutter SDK, Go binaries, or signing material.

## Release checks

Run `make lint`, `make test`, `make build`, and `make docs-check`; review the [acceptance report](acceptance-report.md); and confirm that the server still defaults to loopback and requires authentication for remote access. Include the license and platform notes with each release package.
