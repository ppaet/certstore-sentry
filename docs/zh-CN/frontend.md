# Flutter 前端开发

[English](../en/frontend.md) · [文档首页](README.md)

客户端位于 `frontend/`，需要 Flutter 3.47.1 / Dart 3.13.1 或兼容的更新 stable SDK。主要目录为 `lib/app`、`lib/core`、`lib/api`、`lib/models`、`lib/features` 和 `lib/l10n`。Riverpod 管理设置和 API 状态，go_router 管理路由，Widget 不直接发 HTTP。

```sh
cd frontend
flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter build web
```

布局按可用宽度选择：小于 640 px 使用底部导航，640–1099 px 使用 NavigationRail，1100 px 起使用固定侧栏。测试覆盖中文/英文、浅色/深色、手机/平板/桌面、200% 字体、空/加载/错误状态、过滤和详情。

设置只持久化 API 地址、语言、主题、超时和非敏感偏好。Web token 只保留在当前运行会话；原生平台通过安全存储插件保存 token。
