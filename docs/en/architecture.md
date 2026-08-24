# Architecture

[简体中文](../zh-CN/architecture.md) · [Documentation home](README.md)

`cmd/certstore-sentry` is the single product entry point and owns CLI parsing, exit codes, and the HTTP server lifecycle. `internal/service` coordinates scans. Go build tags select a platform implementation under `internal/collector`. Collectors emit stable `internal/model` JSON records; certificates are deduplicated by SHA-256 while every installation location is retained.

`internal/analyzer`, `internal/baseline`, and `internal/report` are deterministic and platform-neutral. `internal/storage` persists scans, findings, and baselines in SQLite; the current migration version is 2. `internal/api` exposes schema `1.0`, pagination and filters, dashboard aggregates, asynchronous scan polling, diffs, exact-origin CORS, and optional bearer authentication.

`frontend/` uses Material 3, Riverpod, go_router, `http`, ARB localization, and fl_chart. Widgets do not issue HTTP calls directly; API, model, settings, and export concerns live in separate layers. Web, desktop, and mobile clients all connect to the Go backend. Flutter does not replace collectors.
