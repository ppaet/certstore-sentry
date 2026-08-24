# 架构

[English](../en/architecture.md) · [文档首页](README.md)

`cmd/certstore-sentry` 是唯一产品入口，负责 CLI、退出码和 HTTP server 生命周期。`internal/service` 组织扫描；由 Go build tag 选择的 `internal/collector` 负责平台证书发现。collector 输出稳定的 `internal/model` JSON 模型，按 SHA-256 去重证书并保留全部安装位置。

`internal/analyzer`、`internal/baseline` 和 `internal/report` 是平台无关的确定性逻辑。`internal/storage` 使用 SQLite 保存扫描、finding 和基线；迁移版本当前为 2。`internal/api` 提供 schema `1.0` 的回环 API、分页过滤、Dashboard 汇总、异步扫描轮询、diff、精确 CORS 和可选 bearer 认证。

`frontend/` 使用 Material 3、Riverpod、go_router、`http`、ARB 国际化和 fl_chart。Widget 不直接发 HTTP；API、模型、设置和导出位于独立层。Web/桌面/移动端都连接 Go 后端，Flutter 不替代 collector。
