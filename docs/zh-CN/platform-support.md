# 平台支持

[English](../en/platform-support.md) · [文档首页](README.md)

Go 后端：Windows 使用原生 Crypt32 Certificate Store API；Linux 扫描常见 CA bundle、锚目录和显式 `scan.paths`；macOS 使用固定参数数组调用系统 `security find-certificate -a -p`。Windows 当前用户 store 已真实运行；本地计算机 store 可能需要提升读取权限。Linux 已真实运行。macOS 已交叉构建并模拟解析，但尚未在真实 macOS 主机运行。

Flutter 目标平台为 Web、Windows、macOS、Linux、Android 和 iOS。当前 Windows 主机已实测 analyze、test、Web build、Chrome 运行和真实 API 连接；缺少 Visual Studio C++ 与 Android SDK，因此 Windows desktop 和 Android 未本机构建。Linux/macOS/iOS 及其他原生目标由 GitHub Actions 验证，真实设备仍需人工验收。
