# 构建与发布

[English](../en/build-release.md)

## 后端

仓库要求 Go 1.24 或更高版本。`make build-backend` 构建当前平台，`make cross` 交叉构建 Windows 与 macOS 的 amd64/arm64 目标。正式发布前应在目标系统运行 collector 测试；交叉编译成功不等于真实证书库访问已经验证。

## Flutter

前端最低以 Flutter 3.47.1 stable、Dart 3.13.1 验证。`make build-web` 生成 Web 产物。Windows、Linux、macOS、Android 和 iOS 使用 Flutter 标准构建命令；桌面构建需要各平台原生工具链，iOS 构建只能在 macOS 上完成。

GitHub Actions 在各目标操作系统执行编译检查，但不发布产物或创建 Release。仓库不得提交 `frontend/build/`、`.dart_tool/`、Flutter SDK、Go 二进制或签名材料。

## 发布检查

运行 `make lint`、`make test`、`make build` 和 `make docs-check`，复核 [验收报告](acceptance-report.md)，并确认配置仍默认回环监听且远程访问需要认证。发布包应分别附带许可证与对应平台说明。
