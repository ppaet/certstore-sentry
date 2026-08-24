# 本地与远程连接

[English](../en/connections.md) · [文档首页](README.md)

本地模式无需 token，推荐配置：

```yaml
api:
  listen: 127.0.0.1:8787
  remote_enabled: false
  token_env: CERTSTORE_SENTRY_API_TOKEN
  allowed_origins:
    - http://localhost:18793
```

Flutter Web 的 origin 必须精确列入 `allowed_origins`；默认列表为空，因此 CORS 默认关闭。`OPTIONS` 只允许 GET、POST、OPTIONS 和 Authorization、Content-Type、Prefer headers。

远程模式必须显式设置 `remote_enabled: true`、非回环 `listen`，并在 `token_env` 指定的环境变量提供非空 token。客户端使用 HTTPS URL；生产环境应由受管 TLS 反向代理终止 HTTPS。不要提交 token，不要在 URL query 中携带 token，也不要默认监听 `0.0.0.0`。

回环开发可直接使用 [本地配置](../../configs/local.yaml)；只有确需远程访问时才复制 [远程 HTTPS 示例](../../configs/remote-https.example.yaml)。后端不会自动加载 `.env`；应在进程环境中导出 token，或通过服务管理器注入。
