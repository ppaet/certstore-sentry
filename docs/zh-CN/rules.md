# 扫描与分析规则

[English](../en/rules.md) · [文档首页](README.md)

扫描产生证书事实和安装位置；分析器再运行确定性规则。当前规则 ID 为 `CSS001`–`CSS015`，覆盖过期、尚未生效、MD2/MD4/MD5、SHA-1、弱 RSA/EC、Basic Constraints/Key Usage 不一致、自签名终端证书、显式 distrust、多 scope、同 Subject 多证书、即将到期、超长有效期和解析异常。

严重级别为 `critical`、`high`、`medium`、`low`、`info`；`needs_review` 是稳定的核查状态，不等同恶意。总体 risk score 是命中 finding 的最高配置权重，默认阈值为 info 0、low 5、medium 25、high 60、critical 100，不是游戏化“安全分”。

规则输出包含事实、证据、风险解释和人工核查建议。没有高风险命中只能说明这些规则未发现相应事实，不能表述为系统绝对安全。
