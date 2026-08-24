# Threat model

[简体中文](../zh-CN/threat-model.md) · [Documentation home](README.md)

Protected assets include certificate inventory metadata, scan history, approved baselines, static API tokens, and the default local-only service boundary. Relevant threats include malicious or malformed public certificates, oversized file trees, unauthorized remote API access, cross-origin browser requests, unsafe SQL parameters, log disclosure, and baseline tampering.

Controls include read-only collectors; input size, depth, and count limits; a hard pagination ceiling of `200`; sort allowlists; a 1 MiB request-body limit; CORS disabled by default; explicit `remote_enabled: true` plus a non-empty token for non-loopback listening; hash-based constant-time token comparison without token logging; and baseline digests that detect modification.

The tool does not prove absolute safety, label enterprise private CAs as malicious, access private keys, repair certificate stores, provide public TLS termination, or replace asset-owner review.
