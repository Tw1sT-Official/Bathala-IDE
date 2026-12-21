# Bathala IDE

**Bathala IDE** is a modern, offline-first **Pocket Android IDE** by **Tw1sT** with a built-in **Free BYOK AI Coding Agent** and on-device **APK Compiler & Signer**.

## Features

- **100% Offline APK Compiler & v2/v3 Signer**: Compiles projects directly on Android into standalone, installable `.apk` files with custom App Name and Package ID (`com.bathalaide.<app>`).
- **Native Android Bridge (`BathalaBridge`)**: Apps built with Bathala IDE run full-screen and can call `BathalaBridge.showToast(msg)`, `BathalaBridge.vibrate(ms)`, and `BathalaBridge.getDeviceInfo()`.
- **Mobile-First Code Editor**: Syntax highlighting, synchronized line numbers, Find & Replace, auto-save, and a Quick-Symbol Accessory Bar (`TAB`, `{ }`, `( )`, `< >`, `/`, `=`, `"`, `;`).
- **Offline Live Preview + Console**: Run and test your app instantly offline with `console.log`/`warn`/`error` streamed directly into the IDE console.
- **Starter Templates**: New Project Wizard with beginner-friendly templates (*Starter Interactive App*, *Neon Dodge Arcade Game*, *Offline Notes & Checklist*, *Blank Android App*).
- **Free BYOK AI Coding Agent (`BathalaAI`)**: Bring your own free API key for **Google Gemini**, **Groq**, **OpenRouter Free Models**, or **Custom OpenAI / Local Ollama** — with 1-tap **"Apply to File"** code buttons.
- **Tw1sT Sidebar & Permissions Manager**: Full-screen immersive display, global file search, collapsed-by-default accordions, built-in APK sharing, and one-tap Android permissions management.

## Downloads

Grab the latest compiled APK from the [GitHub Releases](https://github.com/Tw1sT-Official/Bathala-IDE/releases) page.

## Build From Source

```bash
flutter pub get
flutter build apk --release
```
