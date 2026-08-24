# Flutter development

[简体中文](../zh-CN/frontend.md) · [Documentation home](README.md)

The client lives under `frontend/` and is verified with Flutter 3.47.1 and Dart 3.13.1; a compatible newer stable SDK may also work. The main layers are `lib/app`, `lib/core`, `lib/api`, `lib/models`, `lib/features`, and `lib/l10n`. Riverpod manages settings and API state, go_router owns navigation, and widgets do not issue HTTP requests directly.

```sh
cd frontend
flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter build web
```

Layout responds to available width: below 640 px uses bottom navigation, 640–1099 px uses NavigationRail, and 1100 px or wider uses a fixed sidebar. Tests cover Chinese and English, light and dark themes, phone/tablet/desktop widths, 200% text, empty/loading/error states, filters, and details.

Only the API address, language, theme, timeout, and non-sensitive preferences are persisted. Web tokens remain in the current runtime session. Native platforms use secure storage for tokens.
