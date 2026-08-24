# HTTP API

[English](../en/api.md) · [文档首页](README.md) · [OpenAPI 3](../openapi.yaml)

默认地址为 `http://127.0.0.1:8787`，API schema 为 `1.0`。每个 JSON response 带 `X-CertStoreSentry-Schema-Version`；业务 response 也尽量包含 `schema_version`。错误结构固定为：

```json
{"schema_version":"1.0","error":{"code":"not_found","message":"resource not found"}}
```

核心端点：`GET /api/v1/version`、`GET /api/v1/dashboard`、`GET|POST /api/v1/scans`、`GET /api/v1/scan-jobs/{id}`、分页的 `/api/v1/certificates` 与 `/api/v1/findings`、证书详情、扫描 diff，以及基线 list/create/get/diff。兼容端点 `/api/v1/scans/{id}/certificates|findings` 仍保留。

分页从 1 开始，`page_size` 最大 200。排序使用固定允许名单。Flutter 发送 `Prefer: respond-async` 创建扫描，收到 `202` 后轮询 job；并发异步扫描返回 `409`。旧同步调用仍返回 `201`，并发限制返回 `429`。

`GET /api/v1/certificates` 支持 Subject、Issuer、Serial、SHA-256 搜索，以及 platform、store、scope、CA 类型、有效期、算法和风险级别筛选。`view=certificate` 按 SHA-256 去重；`view=installation` 每个安装位置返回一条记录。证书详情在不改变已有字段的前提下增加 `first_seen`、`last_seen`、`baseline_status` 与最新 `baseline_id`。两种视图都不返回 PEM。
