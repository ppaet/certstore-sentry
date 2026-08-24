# HTTP API

[简体中文](../zh-CN/api.md) · [Documentation home](README.md) · [OpenAPI 3](../openapi.yaml)

The default endpoint is `http://127.0.0.1:8787`; the API schema is `1.0`. Every JSON response carries `X-CertStoreSentry-Schema-Version`, and normal API objects include `schema_version` where compatibility permits. Errors have a stable shape:

```json
{"schema_version":"1.0","error":{"code":"not_found","message":"resource not found"}}
```

Core routes include `GET /api/v1/version`, `GET /api/v1/dashboard`, `GET|POST /api/v1/scans`, `GET /api/v1/scan-jobs/{id}`, paginated certificate and finding collections, certificate detail, scan diff, and baseline list/create/get/diff. Compatibility routes under `/api/v1/scans/{id}/certificates|findings` remain available.

Pages start at 1 and `page_size` is capped at 200. Sort fields use allowlists. Flutter sends `Prefer: respond-async`, receives `202`, and polls the job. A conflicting asynchronous scan returns `409`. Legacy synchronous calls still return `201` and use `429` for the concurrency limit.

`GET /api/v1/certificates` supports subject/issuer/serial/SHA-256 search plus platform, store, scope, CA type, validity, algorithm, and severity filters. `view=certificate` deduplicates by SHA-256; `view=installation` returns one record for each location. Certificate detail adds `first_seen`, `last_seen`, `baseline_status`, and the latest `baseline_id` without changing existing fields. PEM is excluded from both views.
