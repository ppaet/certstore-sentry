# Acceptance report

[简体中文](../zh-CN/acceptance-report.md)

Acceptance date: 2026-08-24. Development ran on Windows 11 25H2, with Linux acceptance in local WSL2 Ubuntu. Databases, scan output, binaries, and screenshots were written only under ignored `.tmp/` or `frontend/build/` paths.

## Environment

| Item | Actual version or status |
| --- | --- |
| Go | 1.24.2 windows/amd64; WSL used the matching project-local toolchain |
| Flutter | 3.47.1 stable, revision `6655482ec0` |
| Dart | 3.13.1 |
| Browsers | Chrome 151 and Edge 149 |
| Windows desktop | Visual Studio C++ workload absent; no local build |
| Linux desktop | WSL lacks the GTK/CMake/Ninja/Clang desktop toolchain; no local build |
| Android | No local Android SDK |
| macOS / iOS | The host is not macOS; no local build |

The project-local `.tooling/flutter` was used only for local verification and is excluded by `.gitignore`. Windows Developer Mode is disabled, so `flutter pub get` reports an environment limitation while creating plugin symlinks. The lock file and package config were generated, and later checks used `--no-pub`. CI runs `flutter pub get` again on native runners.

## Pre-change baseline

- `go test ./...` and `go vet ./...` passed.
- A real Windows scan returned 111 deduplicated certificates, 100 findings, and high/60 risk; it reported nine local-machine store access warnings and zero PEM values in normal JSON.
- The pre-change loopback API smoke covered health, scan creation/listing, certificate detail, baseline creation, and a zero-change diff.

## Final backend acceptance

The following checks were executed successfully:

- `gofmt -l cmd internal tools` produced no output.
- Windows: `go test ./...`, `go vet ./...`, and `go build ./cmd/certstore-sentry`.
- WSL2 Ubuntu: `go test ./...`, `go test -race ./...` with the Zig C compiler, and `go vet ./...`.
- Cross-builds: amd64 and arm64 for Windows, Linux, and macOS; outputs stayed under `.tmp/`.
- Final real Windows scan: 111 certificates, 100 findings, high/60.
- Final real Linux scan: 121 certificates, 84 findings, medium/25, and zero PEM values.
- Linux HTTP API smoke: schema 1.0, 121 certificates on Dashboard, and 242 records in installation view; port 18797 was closed afterward.
- API tests cover pagination limits, the sort allowlist, installation expansion, observation timestamps, authentication, exact CORS, remote-listen restrictions, asynchronous scan polling, and scan conflicts.

`tools/acceptance/wsl-smoke.sh` repeats the WSL tests, race detector, real scan, and API smoke when the ignored project-local WSL Go/Zig toolchains are available.

## Final Flutter acceptance

- `dart format --output=none --set-exit-if-changed .` passed.
- `flutter analyze --no-pub`: No issues found.
- `flutter test --no-pub`: 24 regular unit, widget, and fake-API tests passed; the opt-in real API test skips by design without a URL.
- `flutter build web --no-pub --release`: produced `frontend/build/web`; the Wasm dry run also succeeded.
- Real API contract: after a real Windows backend scan, `flutter test test/real_api_contract_test.dart --dart-define=CERTSTORE_SENTRY_E2E_URL=http://127.0.0.1:18795` passed one test. It covers version/schema, Dashboard, scan history, certificate and installation views, first/last observation in detail, findings, baseline creation/verification/diff, and approved status. The backend then stopped.
- Widget tests cover the Chinese Dashboard at 390/800/1400 px, English dark mode at 200% text scale, loading/empty/error states, certificate filtering and detail, and finding detail.
- The ARB test confirms identical English and Chinese keys. Language and system/light/dark themes switch at runtime from settings.

## Browser end-to-end

A real Go backend, temporary SQLite database, and Flutter Web completed these interactions:

1. First-run connection to `http://127.0.0.1:18792`, including version and schema compatibility.
2. A real Windows scan triggered from the UI.
3. Real Dashboard, certificate list, certificate detail, and findings views.
4. Creation and listing of baseline `approved-2026-08-23`.
5. Runtime switch to English.
6. Phone, NavigationRail, and wide layouts covered separately by widget tests.
7. Fixes for the first-run Overlay and for an async scan using a disposed Riverpod ref after navigation; a fresh-session console contained zero logs.
8. All browser tabs and services closed; ports 18792, 18793, and 18794 were not listening.

Screenshots remain only in ignored paths: `.tmp/acceptance/flutter-web-dashboard.png`, `.tmp/acceptance/flutter-web-certificates.png`, and `.tmp/acceptance/flutter-web-findings.png`. They are not documentation build dependencies and are not committed.

An additional `flutter drive -d chrome` attempt stalled at the local debug-service connection and was terminated; it is not counted as passed. The interactive browser E2E plus the independent real API contract test are the successful evidence used here.

## Documentation and repository checks

- `go run ./tools/docscheck` checks same-name Chinese/English documents, counterpart links, local Markdown links, OpenAPI 3 parsing, and required routes.
- The root READMEs, all 14 required topics, design decisions, and this acceptance report are paired.
- OpenAPI records real routes, bearer authentication, pagination, filters, installation view, and certificate observation metadata.
- `.gitignore` excludes SDKs, Flutter/Go builds, Dart state, SQLite/WAL, scan output, screenshots, and binaries.
- Secret scanning must find no bearer token values, private-key headers, or real scan inventory. Example tokens are placeholders only.

## CI coverage and unverified platforms

`.github/workflows/ci.yml` configures:

- Go format/test/race/vet, documentation checking, and six Go target cross-builds;
- Flutter format/analyze/test/Web build;
- Windows, Linux, and macOS Flutter desktop builds;
- an Android debug APK;
- an iOS debug `--no-codesign` build;
- a Flutter API contract test after a real Linux Go scan.

Platforms actually exercised locally are Windows CLI/API/Flutter Web/Chrome and WSL2 Linux CLI/API. Windows Flutter desktop, Linux Flutter desktop, macOS, Android, and iOS are CI-configured only. This session has no GitHub runner result and does not claim those builds passed.

## Manual verification

Start at the repository root:

```sh
make docs-check
make lint
make test
make build
make dev
```

Run `make run-backend` and `make run-frontend` in separate terminals, connect to `http://127.0.0.1:8787`, and verify scan triggering, Dashboard, both certificate views, detail, findings, baseline diff, language, and theme. For remote testing, use the [remote configuration example](../../configs/remote-https.example.yaml), supply a random token through the environment, and place the API behind a TLS reverse proxy. Never use the placeholder in production.

Target-platform manual builds:

```sh
cd frontend
flutter build windows
flutter build linux
flutter build macos
flutter build apk --debug
flutter build ios --debug --no-codesign
```

Run each command only with the target's native toolchain. iOS and macOS require macOS; Windows requires Visual Studio Desktop development with C++; Linux requires GTK, CMake, Ninja, Clang, and pkg-config.

## Known limitations

See [Known limitations](limitations.md). In particular, Linux trust stores are not unified, macOS has not run on a real host, static bearer tokens need external rotation and TLS, asynchronous job state does not survive a process restart, Web tokens are session-only, and client export contains only the loaded page. A baseline is an approved-state snapshot, not a public-CA truth source.
