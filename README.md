# CertStoreSentry

[English](README.en.md) · [中文文档](docs/zh-CN/README.md)

CertStoreSentry 是一个只读、跨平台的系统证书资产审计与确定性异常检测工具。Go 后端负责原生证书发现、规则分析、SQLite 历史、基线与 HTTP API；Flutter 客户端提供 Web、Windows、macOS、Linux、Android 和 iOS 的可视化入口。客户端只读取 API，不直接访问证书库或私钥。

finding 是可复核的事实和规则命中，不是恶意判定。企业私有 CA 不等于恶意；“未发现高风险规则”也不代表系统绝对安全。

## 快速开始

需要 Go 1.24+。完整说明见 [快速开始](docs/zh-CN/quick-start.md) 与 [CLI 文档](docs/zh-CN/cli.md)。

```sh
go build -o certstore-sentry ./cmd/certstore-sentry
./certstore-sentry scan --format table
./certstore-sentry baseline create --output baseline.json
./certstore-sentry baseline verify --baseline baseline.json
./certstore-sentry baseline diff --baseline baseline.json
./certstore-sentry serve --config configs/example.yaml
```

默认 API 监听 `127.0.0.1:8787`。远程监听必须显式配置 `remote_enabled: true`，并通过 `token_env` 指定的环境变量提供 bearer token；生产环境应使用 TLS 反向代理和精确 CORS origin。详见 [连接配置](docs/zh-CN/connections.md) 与 [安全模型](docs/zh-CN/security.md)。

## Flutter 客户端

需要 Flutter 3.47.1 stable / Dart 3.13.1 或更高的兼容版本。

```sh
cd frontend
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

首次启动时输入 Go API 地址并测试连接。Web token 仅保留在当前会话；支持的平台使用系统安全存储。页面包括 Dashboard、扫描历史、证书与安装位置、证书详情、findings、基线与差异、连接设置、关于与诊断。详见 [Flutter 开发](docs/zh-CN/frontend.md)。

## 统一命令

从仓库根目录运行：

```sh
make lint
make test
make build
make docs-check
make dev
```

`make dev` 会打印两个需要分别运行的前后端开发命令，不会遗留后台进程。所有目标见 [构建与发布](docs/zh-CN/build-release.md) 和 [测试与验收](docs/zh-CN/testing.md)。

## 安全边界

- 永不安装、删除、移动或修改系统证书，永不访问或导出私钥。
- PEM 公共证书导出默认关闭；PEM/DER 不写入 SQLite 或常规 API 响应。
- Windows 使用 Crypt32 原生 Certificate Store API；PowerShell 仅用于诊断，不是生产 collector。
- macOS 使用固定参数数组调用系统 `security`；Linux 扫描常见 trust store 与显式路径。
- 实际主机清单、数据库、基线、扫描输出、截图、SDK 和构建产物不得提交。

## 文档导航

[架构](docs/zh-CN/architecture.md) · [平台支持](docs/zh-CN/platform-support.md) · [规则](docs/zh-CN/rules.md) · [HTTP API](docs/zh-CN/api.md) · [OpenAPI](docs/openapi.yaml) · [已知限制](docs/zh-CN/limitations.md) · [贡献](docs/zh-CN/contributing.md) · [验收报告](docs/zh-CN/acceptance-report.md)

退出码：`0` 成功且未达到阈值；`1` 达到 `--fail-on` 阈值或基线存在差异；`2` 参数或配置错误；`3` 扫描或运行失败；`4` 基线校验失败。日志和 warning 写入标准错误，不污染 JSON/SARIF 标准输出。
