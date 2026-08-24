# Documentation

[简体中文](../zh-CN/README.md)

CertStoreSentry consists of a read-only Go backend and a Flutter client. The backend owns certificate discovery, analysis, history, baselines, and the API. Flutter consumes that API and never reads certificate stores directly.

- [Quick start](quick-start.md)
- [Architecture](architecture.md)
- [Threat model](threat-model.md)
- [Platform support](platform-support.md)
- [Scanning and analysis rules](rules.md)
- [CLI](cli.md)
- [HTTP API](api.md) and the shared [OpenAPI 3 file](../openapi.yaml)
- [Flutter development](frontend.md)
- [Local and remote connections](connections.md)
- [Security model](security.md)
- [Design decisions](decisions.md)
- [Build and release](build-release.md)
- [Testing and acceptance](testing.md)
- [Known limitations](limitations.md)
- [Contributing](contributing.md)
- [Acceptance report](acceptance-report.md)
