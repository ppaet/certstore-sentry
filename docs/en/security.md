# Security model

[简体中文](../zh-CN/security.md) · [Documentation home](README.md)

CertStoreSentry has a strict read-only boundary: it never installs, deletes, moves, or changes certificates and never reads or exports private keys. Production Windows collection uses native APIs; PowerShell is diagnostic-only. macOS commands use fixed argument arrays. SQLite and normal output do not persist PEM or DER.

The HTTP server sets header, read, write, and idle timeouts plus header and body limits. It defaults to loopback with CORS disabled. Remote access requires an explicit switch and token. Authentication hashes both values with SHA-256 before an equal-length constant-time comparison. Tokens are excluded from errors and logs.

Flutter does not request PEM by default and offers no one-click certificate deletion. It warns on non-HTTPS remote URLs while allowing loopback HTTP for development. Risk always uses text, icon, and color; `needs_review` is not treated as malicious, and no high-risk matches are never described as absolute safety.
