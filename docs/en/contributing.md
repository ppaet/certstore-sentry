# Contributing

[简体中文](../zh-CN/contributing.md)

Changes must preserve read-only safety boundaries and deterministic behavior. Platform certificate discovery belongs only in `internal/collector`; analysis, reporting, baselines, storage, and API code stay platform-neutral. Do not commit real host inventories, databases, scan output, certificate files, private keys, tokens, SDKs, or build products.

After changing Go code, run `gofmt`, `go test ./...`, `go test -race ./...`, and `go vet ./...`. After changing Flutter, run `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test`, and the relevant target build. Formal documentation changes must update matching files under both `docs/zh-CN/` and `docs/en/`, followed by `make docs-check`.

API changes should preserve existing routes and update API tests, the [OpenAPI document](../openapi.yaml), and both [API guides](api.md). Validate new query parameters, cap pagination, and use an allowlist for sort fields. The UI must not expose certificate mutations that the backend does not support.

Pull requests should describe security impact, commands actually tested, unverified platforms, and manual verification steps.
