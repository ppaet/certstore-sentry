# CLI 使用

[English](../en/cli.md) · [文档首页](README.md)

```text
certstore-sentry <scan|inspect|baseline|serve|version> [options]
```

`scan` 支持 `--config`、`--store`、`--scope`、`--timeout`、`--format table|json|sarif`、`--output`、`--include-pem` 和 `--fail-on`。`inspect <SHA-256>` 重新扫描并输出一个证书，不包含 PEM。`baseline create|verify|diff` 管理文件基线。`serve` 支持 `--config`、`--listen` 和 `--database`。

退出码：`0` 成功且未达到阈值；`1` 达到 `--fail-on` 或 diff 有变化；`2` 参数/配置错误；`3` 扫描或运行失败；`4` 基线校验失败。warning 和日志写入 stderr，JSON/SARIF stdout 保持可解析。

`scan --include-pem` 仅导出公开证书；HTTP API 不返回 PEM。不要把真实扫描、数据库或基线提交到仓库。
