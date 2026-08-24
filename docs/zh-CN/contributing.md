# 贡献指南

[English](../en/contributing.md)

变更应保持只读安全边界和可确定行为。平台证书发现只放在 `internal/collector`；分析、报告、基线、存储和 API 保持平台无关。不要提交真实主机清单、数据库、扫描输出、证书文件、私钥、token、SDK 或构建产物。

修改 Go 文件后运行 `gofmt`、`go test ./...`、`go test -race ./...`、`go vet ./...`。修改 Flutter 后运行 `dart format --set-exit-if-changed .`、`flutter analyze`、`flutter test` 和相关目标构建。正式文档必须同时更新 `docs/zh-CN/` 与 `docs/en/` 中同名文件，并运行 `make docs-check`。

API 变更应兼容已有路由、更新 API 测试、[OpenAPI](../openapi.yaml) 及双语 [API 文档](api.md)。新查询参数必须验证；分页有上限；排序字段使用允许名单。UI 不得提供后端未支持的证书修改操作。

Pull request 请说明安全影响、实际测试、未验证的平台及人工复验方法。
