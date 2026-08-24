# Repository guide

CertStoreSentry is a read-only Go security tool. Keep platform-specific certificate discovery behind `internal/collector`; analysis, reporting, baselines, storage, and API code must remain platform-neutral.

## Layout

- `cmd/certstore-sentry`: the single CLI and API server entrypoint.
- `internal/model`: stable JSON models and certificate parsing.
- `internal/collector`: platform collectors selected with Go build tags.
- `internal/analyzer`, `internal/baseline`, `internal/report`: deterministic core logic.
- `internal/storage`, `internal/api`: SQLite persistence and loopback HTTP service.
- `configs`, `docs`, `testdata`: examples, bilingual design/acceptance material, public fixtures.
- `frontend`: the Flutter API client; keep HTTP and persistence outside widgets.

## Commands

Run from the repository root: `make lint`, `make test`, `make build`, and `make docs-check`. Backend-only checks remain `go test ./...`, `go test -race ./...`, `go vet ./...`, and `go build ./cmd/certstore-sentry`. Use `gofmt -w` on edited Go files and `dart format` on edited Dart files. Cross-compile with `GOOS=<os> GOARCH=<arch> go build ./cmd/certstore-sentry`.

## Documentation and frontend

Every formal documentation change must update matching files under both `docs/zh-CN` and `docs/en`, including paired acceptance reports. Keep both versions structurally aligned and technically consistent; language-neutral artifacts such as `docs/openapi.yaml` remain shared. Run `make docs-check` after changing Markdown or OpenAPI.

Flutter is only a client for the Go API. Keep Material 3 UI responsive at phone, tablet, and desktop widths; keep API calls in `frontend/lib/api` and state in Riverpod providers. Web tokens are session-only, native tokens use secure storage, and remote non-HTTPS URLs require a visible warning.

## Safety boundaries

Never install, delete, move, or modify certificates. Never access or export private keys. Do not commit real host inventories, databases, binaries, private keys, or temporary scan output. Production Windows collection must use native Certificate Store APIs; PowerShell parsing is test/diagnostic-only. macOS `security` invocations must use fixed argument arrays. Keep API defaults loopback-only and keep PEM/DER out of persisted data and normal output.
