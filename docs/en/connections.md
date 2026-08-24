# Local and remote connections

[简体中文](../zh-CN/connections.md) · [Documentation home](README.md)

Local mode does not require a token. A typical configuration is:

```yaml
api:
  listen: 127.0.0.1:8787
  remote_enabled: false
  token_env: CERTSTORE_SENTRY_API_TOKEN
  allowed_origins:
    - http://localhost:18793
```

A Flutter Web origin must appear exactly in `allowed_origins`. The default list is empty, so CORS is off by default. Preflight permits only GET, POST, and OPTIONS with Authorization, Content-Type, and Prefer headers.

Remote mode requires explicit `remote_enabled: true`, a non-loopback `listen` address, and a non-empty token in the environment variable named by `token_env`. Point clients at HTTPS and terminate TLS at a managed reverse proxy. Never commit tokens, put them in query strings, or expose `0.0.0.0` by default.

Use [the local configuration](../../configs/local.yaml) for loopback development and copy [the remote HTTPS example](../../configs/remote-https.example.yaml) only when remote access is required. The backend does not load `.env` automatically; export the token variable in the process environment or inject it through the service manager.
