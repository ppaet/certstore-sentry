# CLI usage

[简体中文](../zh-CN/cli.md) · [Documentation home](README.md)

```text
certstore-sentry <scan|inspect|baseline|serve|version> [options]
```

`scan` accepts `--config`, `--store`, `--scope`, `--timeout`, `--format table|json|sarif`, `--output`, `--include-pem`, and `--fail-on`. `inspect <SHA-256>` rescans and prints one certificate without PEM. `baseline create|verify|diff` manages file baselines. `serve` accepts `--config`, `--listen`, and `--database`.

Exit codes are `0` for success below the threshold; `1` when `--fail-on` is reached or a diff exists; `2` for argument or configuration errors; `3` for scan/runtime failures; and `4` for baseline verification failures. Warnings and logs go to stderr so JSON and SARIF on stdout remain parseable.

`scan --include-pem` exports public certificates only. The HTTP API does not return PEM. Never commit real scans, databases, or local baselines.
