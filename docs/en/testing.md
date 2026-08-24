# Testing and acceptance

[简体中文](../zh-CN/testing.md)

## Unified entry points

- `make lint`: Go formatting, `go vet`, and Flutter analyze.
- `make test`: Go, Flutter, and documentation checks.
- `make test-backend`: `go test ./...`.
- `make test-frontend`: Flutter unit, widget, and fake-API integration tests.
- `make docs-check`: documentation pairing, internal links, and basic OpenAPI contract checks.

Run the Go race detector with `make race` and build Flutter Web with `make build-web`. The real API contract test requires a temporary backend with a completed scan, then this command from `frontend/`:

```sh
flutter test test/real_api_contract_test.dart \
  --dart-define=CERTSTORE_SENTRY_E2E_URL=http://127.0.0.1:8787
```

Environments with a compatible Chrome driver can also use `flutter drive` for `integration_test/real_api_test.dart`; fix the Web host/port and add that exact origin to the CORS allowlist. Browser end-to-end testing covers connection setup, Dashboard, certificate list and detail, findings, baselines, and runtime language switching. Stop all services afterward. Screenshots, databases, and scan output belong only in ignored directories. See the [acceptance report](acceptance-report.md) for actual results and platform constraints.
