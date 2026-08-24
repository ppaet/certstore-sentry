# 快速开始

[English](../en/quick-start.md) · [文档首页](README.md)

需要 Go 1.23 或更高版本。Flutter 客户端的已验证 SDK 为 Flutter 3.47.1 / Dart 3.13.1；CI 使用 stable channel。

```sh
go build -o certstore-sentry ./cmd/certstore-sentry
./certstore-sentry scan --format table
./certstore-sentry serve --listen 127.0.0.1:8787 --database certstore-sentry.db
```

后端默认只监听 `127.0.0.1:8787`。首次打开 Flutter 客户端时填写 `http://127.0.0.1:8787`，测试连接后保存。随后可从 Dashboard 触发扫描，并查看证书、findings 和基线。

```sh
cd frontend
flutter pub get
flutter run -d chrome
```

扫描结果、SQLite 数据库和本地基线包含资产元数据，应保存在受控且已忽略的目录。`--include-pem` 仅导出公开证书，默认关闭；任何路径都不访问私钥。
