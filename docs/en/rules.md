# Scanning and analysis rules

[简体中文](../zh-CN/rules.md) · [Documentation home](README.md)

Collection records certificate facts and installation locations. The deterministic analyzer then evaluates rules `CSS001` through `CSS015`: expired or not-yet-valid certificates; MD2/MD4/MD5 and SHA-1 signatures; weak RSA or EC keys; inconsistent Basic Constraints or Key Usage; self-signed end entities; explicit distrust; multiple scopes; duplicate subjects; upcoming expiry; unusually long validity; and parse anomalies.

Stable severities are `critical`, `high`, `medium`, `low`, and `info`. `needs_review` is a review state, not a malicious verdict. The aggregate risk score is the highest configured finding weight—by default 0, 5, 25, 60, and 100 respectively—not a gamified safety score.

Every finding carries an observed fact, evidence, a risk explanation, and review guidance. An absence of high-risk findings means only that these rules did not observe those facts; it must not be presented as proof of absolute safety.
