# CertStoreSentry

[简体中文](README.md) · [English documentation](docs/en/README.md)

CertStoreSentry is a read-only, cross-platform certificate inventory and deterministic anomaly-detection tool. The Go backend owns native discovery, rule analysis, SQLite history, baselines, and the HTTP API. A Flutter client provides visual access on Web, Windows, macOS, Linux, Android, and iOS. The client consumes the API and never reads certificate stores or private keys directly.

A finding is a reviewable fact and rule match, not a maliciousness verdict. Private enterprise CAs are not inherently malicious, and an absence of high-risk rules does not prove that a system is absolutely safe.

## Quick start

Go 1.24 or newer is required. See the [quick start](docs/en/quick-start.md) and [CLI guide](docs/en/cli.md) for complete usage.

```sh
go build -o certstore-sentry ./cmd/certstore-sentry
./certstore-sentry scan --format table
./certstore-sentry baseline create --output baseline.json
./certstore-sentry baseline verify --baseline baseline.json
./certstore-sentry baseline diff --baseline baseline.json
./certstore-sentry serve --config configs/example.yaml
```

The API listens on `127.0.0.1:8787` by default. Remote listening requires `remote_enabled: true` and a bearer token supplied through the environment variable named by `token_env`. Use a TLS reverse proxy and exact CORS origins in production. See [connection configuration](docs/en/connections.md) and the [security model](docs/en/security.md).

## Flutter client

Use Flutter 3.47.1 stable / Dart 3.13.1 or a newer compatible release.

```sh
cd frontend
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Enter and test the Go API address on first launch. Web tokens are session-only; supported native platforms use OS secure storage. The client includes Dashboard, scan history, certificate and installation views, certificate details, findings, baselines and differences, connection settings, and diagnostics. See [Flutter development](docs/en/frontend.md).

## Unified commands

Run from the repository root:

```sh
make lint
make test
make build
make docs-check
make dev
```

`make dev` prints the two backend and frontend development commands to run in separate terminals and leaves no background process. See [build and release](docs/en/build-release.md) and [testing and acceptance](docs/en/testing.md) for all targets.

## Safety boundaries

- Never install, delete, move, or modify system certificates, and never access or export private keys.
- Public PEM export is opt-in. PEM and DER are excluded from SQLite and normal API responses.
- Windows uses the native Crypt32 Certificate Store API; PowerShell is diagnostic-only, not a production collector.
- macOS calls the system `security` command with fixed argument arrays. Linux scans common trust stores and explicit paths.
- Never commit real host inventories, databases, baselines, scan output, screenshots, SDKs, or build products.

## Documentation

[Architecture](docs/en/architecture.md) · [Platform support](docs/en/platform-support.md) · [Rules](docs/en/rules.md) · [HTTP API](docs/en/api.md) · [OpenAPI](docs/openapi.yaml) · [Known limitations](docs/en/limitations.md) · [Contributing](docs/en/contributing.md) · [Acceptance report](docs/en/acceptance-report.md)

Exit codes: `0` for success below the selected threshold; `1` when `--fail-on` is reached or a baseline differs; `2` for argument or configuration errors; `3` for scan or runtime failure; and `4` for baseline verification failure. Logs and warnings go to stderr so JSON and SARIF stdout remain clean.

