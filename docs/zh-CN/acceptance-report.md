# 验收报告

[English](../en/acceptance-report.md)

验收日期：2026-08-24。开发主机为 Windows 11 25H2；Linux 验收运行在本机 WSL2 Ubuntu。所有数据库、扫描输出、二进制和截图均写入 Git 忽略的 `.tmp/` 或 `frontend/build/`。

## 环境

| 项目 | 实际版本或状态 |
| --- | --- |
| Go | 1.24.2 windows/amd64；WSL 使用同版本项目内工具链 |
| Flutter | 3.47.1 stable，revision `6655482ec0` |
| Dart | 3.13.1 |
| 浏览器 | Chrome 151、Edge 149 |
| Windows desktop | 未安装 Visual Studio C++ workload，不能本机构建 |
| Linux desktop | WSL 未安装 GTK/CMake/Ninja/Clang 桌面工具链，不能本机构建 |
| Android | 本机无 Android SDK |
| macOS / iOS | 非 macOS 主机，不能本机构建 |

项目内 `.tooling/flutter` 仅用于本次本地验证，已由 `.gitignore` 排除。Windows 未启用 Developer Mode，因此 `flutter pub get` 在创建插件 symlink 阶段报告环境限制；依赖锁文件和 package config 已生成，后续验收使用 `--no-pub`。CI 在原生 runner 上重新执行 `flutter pub get`。

## 修改前基线

- `go test ./...` 与 `go vet ./...` 通过。
- 真实 Windows 扫描：111 张去重证书、100 条 finding、风险 high/60；9 条本地计算机 store 访问 warning；常规 JSON 中 PEM 数量为 0。
- 修改前回环 API smoke 完成 health、创建/列出扫描、证书详情、创建 baseline 与零差异 diff。

## 最终后端验收

以下命令均实际执行成功：

- `gofmt -l cmd internal tools` 无输出。
- Windows：`go test ./...`、`go vet ./...`、`go build ./cmd/certstore-sentry`。
- WSL2 Ubuntu：`go test ./...`、使用 Zig C 编译器的 `go test -race ./...`、`go vet ./...`。
- 交叉构建：Windows、Linux、macOS 的 amd64 与 arm64；产物只保存在 `.tmp/`。
- 最终真实 Windows 扫描：111 张证书、100 条 finding、high/60。
- 最终真实 Linux 扫描：121 张证书、84 条 finding、medium/25、PEM 0。
- Linux HTTP API smoke：schema 1.0、Dashboard 121 张证书、安装实例视图 242 条；服务结束后 18797 端口关闭。
- API 单元测试覆盖分页上限、排序允许名单、安装实例展开、观察时间、认证、精确 CORS、远程监听限制、异步扫描轮询与并发冲突。

`tools/acceptance/wsl-smoke.sh` 可重复执行 WSL 测试、race、真实扫描和 API smoke，要求项目内已有被忽略的 WSL Go/Zig 工具链。

## 最终 Flutter 验收

- `dart format --output=none --set-exit-if-changed .` 通过。
- `flutter analyze --no-pub`：No issues found。
- `flutter test --no-pub`：24 个常规单元、Widget 和 fake API 测试通过；真实 API 合约测试在未提供 URL 时按设计跳过。
- `flutter build web --no-pub --release`：成功生成 `frontend/build/web`，Wasm dry run 同时成功。
- 真实 API 合约：Windows 后端完成真实扫描后运行 `flutter test test/real_api_contract_test.dart --dart-define=CERTSTORE_SENTRY_E2E_URL=http://127.0.0.1:18795`，1 个测试通过。它验证版本/schema、Dashboard、扫描历史、去重与安装视图、详情首次/最近发现、findings、创建/校验/diff baseline 及批准状态；后端随后停止。
- Widget 测试覆盖中文 Dashboard 390/800/1400 px、英文深色 200% 字体、加载/空/错误状态、证书筛选和详情、finding 详情。
- ARB 测试确认中英文 key 完全一致；运行时中英文和系统/浅色/深色主题由设置页切换。

## 浏览器端到端

使用真实 Go 后端、临时 SQLite 和 Flutter Web 实际完成：

1. 首次连接 `http://127.0.0.1:18792`，版本与 schema 兼容检查成功。
2. 从 UI 触发真实 Windows 扫描。
3. 查看真实 Dashboard、证书列表、证书详情和 findings。
4. 创建 `approved-2026-08-23` baseline，并查看列表。
5. 在运行时切换到英文。
6. 分别验证窄屏、NavigationRail 和宽屏布局的 Widget 测试。
7. 修复首屏 Overlay 与异步扫描离页后使用已销毁 Riverpod ref 的生命周期问题；新会话控制台日志为 0。
8. 关闭全部浏览器 tab 与服务，并确认 18792、18793、18794 未监听。

截图仅在忽略目录中：`.tmp/acceptance/flutter-web-dashboard.png`、`.tmp/acceptance/flutter-web-certificates.png`、`.tmp/acceptance/flutter-web-findings.png`。它们不是文档构建依赖，也不会提交。

一次额外的 `flutter drive -d chrome` 尝试停在本机 debug service 连接阶段并被终止，不计为通过。上面的可交互浏览器 E2E 和独立真实 API 合约测试是本报告采用的成功证据。

## 文档与仓库检查

- `go run ./tools/docscheck` 检查中英文同名文档、互链、本地 Markdown 链接、OpenAPI 3 解析和关键路由。
- 根 README、14 类必需主题、设计决策和本验收报告均成对维护。
- OpenAPI 记录真实路由、bearer 认证、分页、筛选、安装视图和详情观察元数据。
- `.gitignore` 排除 SDK、Flutter/Go build、Dart 工具状态、SQLite/WAL、扫描输出、截图和二进制。
- 敏感信息静态检查不得发现 bearer token 值、私钥头或实际扫描清单；示例 token 仅为占位符。

## CI 覆盖与未实测平台

`.github/workflows/ci.yml` 已配置：

- Go format/test/race/vet、文档检查和六个 Go 目标交叉构建；
- Flutter format/analyze/test/Web build；
- Windows、Linux、macOS Flutter desktop build；
- Android debug APK；
- iOS debug `--no-codesign`；
- 真实 Linux Go 扫描后运行 Flutter API 合约测试。

本地实际运行的平台是 Windows CLI/API/Flutter Web/Chrome 与 WSL2 Linux CLI/API。Windows Flutter desktop、Linux Flutter desktop、macOS、Android 和 iOS 仅配置 CI，当前会话没有 GitHub runner 结果，不能声称构建通过。

## 人工复验

从仓库根目录开始：

```sh
make docs-check
make lint
make test
make build
make dev
```

在两个终端分别运行 `make run-backend` 和 `make run-frontend`，连接 `http://127.0.0.1:8787`，复核触发扫描、Dashboard、证书两种视图、详情、findings、baseline diff、语言与主题。远程测试使用 [远程配置示例](../../configs/remote-https.example.yaml)，通过环境变量提供随机 token，并置于 TLS 反向代理后；不得将示例占位符用于生产。

目标平台人工构建：

```sh
cd frontend
flutter build windows
flutter build linux
flutter build macos
flutter build apk --debug
flutter build ios --debug --no-codesign
```

这些命令必须在具备相应原生工具链的系统执行。iOS/macOS 只在 macOS；Windows 需要 Visual Studio Desktop development with C++；Linux 需要 GTK、CMake、Ninja、Clang 与 pkg-config。

## 已知限制

限制清单见 [已知限制](limitations.md)。特别注意：Linux trust store 不统一，macOS 未在真实主机运行，静态 bearer token 需要外部轮换与 TLS，异步 job 状态不跨进程重启，Web token 仅当前会话，客户端导出仅包含当前加载页。基线是批准状态快照，不是公共 CA 真相。
