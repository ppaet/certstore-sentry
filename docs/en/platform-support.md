# Platform support

[简体中文](../zh-CN/platform-support.md) · [Documentation home](README.md)

The Go backend uses the native Crypt32 Certificate Store API on Windows, common CA bundles and trust-anchor directories plus explicit `scan.paths` on Linux, and fixed argument arrays for `security find-certificate -a -p` on macOS. Windows current-user stores and Linux have been exercised on real hosts. Windows local-machine stores may require elevated read access. macOS is cross-compiled and covered by simulated parser tests, but has not been run on a real Mac in this environment.

Flutter targets Web, Windows, macOS, Linux, Android, and iOS. The current Windows host verifies analyze, tests, a Web build, Chrome execution, and a real API connection. Visual Studio C++ and the Android SDK are absent, so Windows desktop and Android are not built locally. GitHub Actions covers native build targets; real-device acceptance is still required.
