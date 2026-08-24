# Quick start

[简体中文](../zh-CN/quick-start.md) · [Documentation home](README.md)

Use Go 1.23 or newer. The locally verified client SDK is Flutter 3.47.1 with Dart 3.13.1; CI tracks Flutter stable.

```sh
go build -o certstore-sentry ./cmd/certstore-sentry
./certstore-sentry scan --format table
./certstore-sentry serve --listen 127.0.0.1:8787 --database certstore-sentry.db
```

The backend listens on `127.0.0.1:8787` by default. On first launch, point Flutter at `http://127.0.0.1:8787`, test the connection, and save it. You can then trigger scans from the Dashboard and inspect certificates, findings, and baselines.

```sh
cd frontend
flutter pub get
flutter run -d chrome
```

Inventories, SQLite databases, and local baselines contain asset metadata. Keep them in controlled, ignored locations. `--include-pem` exports public certificates only and is disabled by default; no code path accesses private keys.
