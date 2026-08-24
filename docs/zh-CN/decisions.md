# 设计决策

[English](../en/decisions.md)

- Go 后端是唯一证书发现与分析边界；Flutter 始终作为 API 客户端。
- 本地优先：默认 `127.0.0.1:8787`，CORS 默认关闭，远程监听需要显式启用和 bearer token。
- 证书以 SHA-256 去重，同时保留全部安装位置；API 可用 `view=installation` 按位置展开。
- SQLite 只持久化解析后的公开元数据、findings、扫描历史与基线；不保存 PEM/DER 或私钥。
- Material 3、Riverpod、go_router 和 `http` 提供轻量、可测试的多端客户端，不引入业务代码生成。
- 中英文正式文档以同名文件成对维护，OpenAPI 等语言无关产物共享。
