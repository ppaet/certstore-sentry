# 测试与验收

[English](../en/testing.md)

## 统一入口

- `make lint`：Go 格式、`go vet` 与 Flutter analyze。
- `make test`：Go、Flutter 与文档检查。
- `make test-backend`：`go test ./...`。
- `make test-frontend`：Flutter 单元、Widget 与 fake API 集成测试。
- `make docs-check`：文档配对、内部链接与 OpenAPI 基本契约检查。

Go race 检查使用 `make race`。Flutter Web 使用 `make build-web`。真实 API 合约测试需要先启动临时后端并完成扫描，再在 `frontend/` 运行：

```sh
flutter test test/real_api_contract_test.dart \
  --dart-define=CERTSTORE_SENTRY_E2E_URL=http://127.0.0.1:8787
```

具备 Chrome driver 的环境还可用 `flutter drive` 运行 `integration_test/real_api_test.dart`；Web host/port 必须固定并精确加入 CORS allowlist。浏览器端到端测试应覆盖连接、Dashboard、证书列表与详情、findings、基线、中英文切换，并在结束后停止服务。截图、数据库和扫描结果只能写入 Git 忽略目录。实际结果与平台限制见 [验收报告](acceptance-report.md)。
