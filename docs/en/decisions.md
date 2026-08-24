# Design decisions

[简体中文](../zh-CN/decisions.md)

- The Go backend is the only certificate-discovery and analysis boundary; Flutter is always an API client.
- The product is local-first: it defaults to `127.0.0.1:8787`, CORS is disabled by default, and remote listening requires explicit enablement plus a bearer token.
- Certificates are deduplicated by SHA-256 while retaining every installation location; `view=installation` expands records by location.
- SQLite stores parsed public metadata, findings, scan history, and baselines. It does not persist PEM, DER, or private keys.
- Material 3, Riverpod, go_router, and `http` provide a small, testable multiplatform client without business-code generation.
- Formal Chinese and English documentation uses matching filenames; language-neutral artifacts such as OpenAPI are shared.
