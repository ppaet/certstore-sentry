# 安全模型

[English](../en/security.md) · [文档首页](README.md)

CertStoreSentry 的不可变边界是只读：不安装、删除、移动或修改证书，不读取或导出私钥。生产 Windows collection 使用原生 API；PowerShell 仅可用于测试诊断。macOS 命令使用固定参数数组。SQLite 和正常输出不保存 PEM/DER。

HTTP server 设置 read-header、read、write、idle timeout 和 header/body 大小限制，默认回环监听、无 CORS。远程访问要求显式开关和 token；认证值先做 SHA-256，再执行等长常量时间比较。错误和日志不包含 token。

Flutter 默认不请求 PEM，不提供“一键删除证书”。远程非 HTTPS 地址会明确警告；loopback HTTP 可用于本地开发。风险等级同时用文字、图标和颜色，`needs_review` 不作恶意判定，没有高风险命中也不表述为绝对安全。
