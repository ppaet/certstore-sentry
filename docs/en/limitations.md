# Known limitations

[简体中文](../zh-CN/limitations.md)

- “System certificates” have no universal cross-platform boundary. Firefox/NSS, Java, Node, containers, and private application stores may be outside the default scan. Add explicit public-certificate paths through `scan.paths` when needed.
- Linux trust stores are fragmented. When the collector cannot establish native trust reliably, the status is `unknown`, not “untrusted.”
- The macOS collector depends on the system `security` command. The current Windows development environment can only cross-compile it and run simulated tests.
- The client displays findings and baseline differences. It cannot install, delete, or modify certificates and never reads private keys.
- A baseline represents an approved local state at one point in time; it is not a source of public-CA truth.
- API authentication uses a static bearer token. Put production remote access behind a TLS reverse proxy, configure exact CORS origins, and provide your own rotation, access control, and audit trail.
- Asynchronous scan-job state is process-local. After a server restart, use persisted scan history to find completed results.
- Web tokens are session-only and may need to be entered again after a page reload.
- Client-side JSON/CSV export contains only the currently loaded page and labels that scope.

These limits must not be represented as proof that a system is “absolutely safe” or that a finding proves malicious intent.
