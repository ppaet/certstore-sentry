# 已知限制

[English](../en/limitations.md)

- “系统证书”没有跨平台统一边界。Firefox/NSS、Java、Node、容器和应用私有 store 可能不在默认扫描范围；可用 `scan.paths` 明确补充公开证书路径。
- Linux 信任库碎片化。无法由 collector 可靠确认原生信任时，状态是 `unknown`，不是“不受信任”。
- macOS collector 依赖系统 `security` 命令；当前 Windows 开发环境只能交叉编译和模拟测试。
- 客户端展示 finding 和基线差异，不会安装、删除或修改证书，也不会读取私钥。
- 基线表达某一时刻批准的本地状态，不是公共 CA 真相来源。
- API 令牌是静态 bearer token。生产远程访问应放在 TLS 反向代理后，配置精确 CORS origin，并自行处理轮换、访问控制与审计。
- 异步扫描 job 状态保存在进程内；服务重启后应从已持久化的扫描历史查看完成结果。
- Web 端令牌只保留在当前会话内；刷新页面后可能需要重新输入。
- 客户端当前只导出已加载页的 JSON/CSV，并明确标注范围。

这些边界不应被描述成“系统绝对安全”或“finding 证明恶意”。
