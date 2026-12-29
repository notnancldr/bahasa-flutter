<div align="center">

# Basa

**An offline-first, AI-enhanced language learning and flashcard application built with Flutter, Clean Architecture, and peer-to-peer collaboration.**

<p align="center">
  <a href="https://bahasa-web.vercel.app" target="_blank">
    <img src="https://img.shields.io/badge/🌐_Visit_Website-bahasa--web.vercel.app-5889A2?style=for-the-badge&logoColor=white" alt="Visit Website" height="42" />
  </a>
  &nbsp;&nbsp;
  <a href="https://github.com/notnancldr/bahasa-flutter/releases/latest">
    <img src="https://img.shields.io/badge/Download_on_GitHub-BASA.apk-181717?style=for-the-badge&logo=github&logoColor=white" alt="Download on GitHub" height="42" />
  </a>
</p>

### 🌐 Live Web Preview
<a href="https://bahasa-web.vercel.app" target="_blank">
  <img src="https://api.microlink.io/?url=https%3A%2F%2Fbahasa-web.vercel.app&screenshot=true&meta=false&embed=screenshot.url" alt="Basa Website Preview" width="100%" style="border-radius: 12px;" />
</a>

<sub>👆 Click the preview above to explore <b><a href="https://bahasa-web.vercel.app">bahasa-web.vercel.app</a></b> & the <code>.euy</code> Deck Inspector</sub>

</div>

---

## Basa v4.1.0

This source version adds [local Flashcard audio](docs/SUARA.md), optional audio in `.euy` decks, and motion feedback for studying, generating decks and checking API keys. The app respects the system preference for reduced motion. For local audio, restart the app from the updated project so the Android or iOS player can report playback events.

The APK link above points to the latest published Android package. Its version can differ from the source tag.

## Contributor guide

[Agent quick start](agent.md) · [Architecture](docs/ARSITEKTUR.md) · [Phase 1](docs/FASE-1.md) · [Security](docs/KEAMANAN.md) · [Audit results](docs/AUDIT.md)

**Android updates.** Basa v3.1.0 is signed with the same key as v2.1.0 and v1.1.0, so it can update those installations. The earlier v0.1.0 used a different key and cannot be updated in place. Keep that installation if you need its local study data. Uninstalling it can erase that data. Profile transfer and multiplayer require compatible protocols on both devices.

To sign a release, configure the ignored `android/key.properties` locally with `storeFile` (absolute path), `storePassword`, `keyAlias` and `keyPassword`. Keep the keystore and passwords out of Git. Without these settings, Gradle leaves release builds unsigned. The ARM64 release command is `flutter build apk --release --target-platform android-arm64 --split-per-abi`.

The linked website is maintained separately. This repository contains the native Flutter client. The `web/` folder alone does not make the native storage, networking and AI integrations browser-compatible.

## Overview

**Basa** is designed to provide an interactive, flexible, and privacy-respecting language learning experience. Whether studying solo with animated flashcards and timed quizzes, collaborating in real-time with a peer over local Wi-Fi, or generating tailored vocabulary decks using Cloud or On-Device AI, Basa delivers a fluid and modern mobile experience.

---

## ✨ Features

### 🎴 Study Modes
- **Interactive Flashcards:** Smooth card flip animations powered by `flutter_animate`, self-assessment tracking, and instant feedback.
- **Timed Quizzes:** Multiple-choice quiz sessions with countdown timers, dynamic scoring, and answer review.
- **Progress Tracking & Analytics:** Track study streaks, deck mastery levels, accuracy rates, and historical study logs.
- **Smart Recommendations:** Context-aware study reminders based on spaced review and recent activity.

### 🤖 Hybrid AI Deck Generation
- **Online AI with your own key** supports Groq, Gemini, Claude and OpenRouter on Android and iOS. Model lists come from each provider. Provider quotas and charges still apply.
- **Custom deck size** lets you choose a preset or enter a positive whole number on the review screen. Basa has no daily limit or cooldown for either AI mode. It saves a deck only when it has exactly the requested number of valid, unique cards.
- **Local On-Device AI (Gemma via LiteRT-LM):** After downloading the model, generate decks on compatible devices using `flutter_litert_lm`.
- **Integrated Model Downloader:** Streamed background downloading and lifecycle management for local AI models directly in Settings.

### 👥 Cooperative Multiplayer ("Latihan Bersama")
- **Zero-Cloud Local Wi-Fi Play:** 2-player cooperative study sessions connected directly via local Wi-Fi / Hotspot using an embedded TLS server and Server-Sent Events (SSE).
- **QR Code Joining:** Instant room pairing with QR code generation and integrated camera scanning (`mobile_scanner`).
- **Real-Time Co-Op Mechanics:** Simultaneous question answering, shared combo streaks, cooperative star score tallying, and session recaps.

### 📦 Deck Management & Import/Export
- **Isolated SQLite Storage:** Every deck operates within its own SQLite database (`deck_<uuid>.sqlite`), ensuring clean data boundaries and snappy queries.
- **Flashcard audio on Android and iOS.** Select automatic, natural or device speech in the deck review or in Settings. The app queues pronunciation clips after saving the deck. Follow progress or resume in Deck Details. The speaker plays a local clip first, then tries installed device speech.
- **Portable decks.** Open legacy UTF-8 JSON `.euy` files or export a deck with its available AAC clips from Deck Details on mobile. The limit is 8 MiB including encoded audio. Export before transferring a profile if you need to keep the clips. See [voice packages, cache and setup](docs/SUARA.md).
- **Batch Operations:** Multi-select deck deletion, search filtering, and flag palette dynamic theming.

### 📲 Peer-to-Peer Data Migration
- On the receiving device, open profile transfer. In Share Data on the sender, scan the QR code or enter the entire address with its one-time code. Both devices need the updated protocol. The invitation QR pins an ephemeral TLS certificate. Keep it private and use a trusted private Wi-Fi network. Transfers are limited to 32 MiB including multipart framing. Verify the restored data on the receiving device.

### 🎨 Design & Experience
- **Material 3 Design:** Carefully crafted UI supporting dynamic **Light**, **Dark**, and **System** themes.
- **Flag Palette Accent Colors:** Dynamic color accents extracted from national flags using `palette_generator_master`.
- **Internationalization (i18n):** Complete bilingual support for **English (`en`)** and **Indonesian (`id`)**.

---

## 🏗️ Architecture

Basa groups code by feature and uses BLoC/Cubit for state management.

```text
lib/
├── core/                           # Shared infrastructure and utilities
│   ├── constants/                  # Configuration, route constants, and endpoints
│   ├── errors/                     # Failure definitions and error handling
│   ├── localization/               # LocaleCubit and language switcher
│   ├── router/                     # GoRouter configuration and route declarations
│   ├── server/                     # Embedded TLS server for pinned local P2P transfer
│   ├── theme/                      # AppTheme (Light & Dark), semantic colors, and typography
│   ├── utils/                      # Database loaders (MainDbLoader, DeckDbLoader) and helpers
│   └── widgets/                    # Core reusable atomic UI widgets
├── features/
│   ├── login/                      # Profile onboarding, local data migration, and AI preference
│   ├── home/                       # Dashboard, streaks, recommendations, and recent activity
│   ├── decks/                      # Deck management and sub-modules:
│   │   ├── deck_details/           # Card list, deck mastery, accuracy analytics, and stats
│   │   ├── deck_history/           # Study session logs, card answer breakdown, and filter
│   │   ├── study/                  # Interactive Flashcards & Quiz game engines
│   │   ├── generate_deck/          # AI deck generation (BYOK + Gemma LiteRT-LM)
│   │   └── import_deck/            # Portable .euy deck import and validation
│   ├── multiplayer/                # Real-time 2-player local Wi-Fi co-op quiz
│   └── settings/                   # User profile, theme, language, AI model, and data storage
├── l10n/                           # ARB localization templates and generated delegates
└── main.dart                       # App entry point, dependency injection, and bloc providers
```

### Layer Separation
1. **Domain Layer:** Pure Dart containing Entities, Use Cases, and Repository Interfaces (strictly no UI or framework dependencies).
2. **Data Layer:** Repository Implementations, Local Data Sources (SQLite via `sqlite3`, `shared_preferences`), Models, and Network/Server sources.
3. **Presentation Layer:** State management via BLoC/Cubit (`flutter_bloc`), modular screens/pages, and reusable UI components.

---

## 🛠️ Tech Stack & Dependencies

| Category | Libraries / Tools |
|---|---|
| **Framework** | Flutter 3.47.4, Dart `^3.13.3` |
| **State Management** | `flutter_bloc` |
| **Navigation** | `go_router` |
| **Local Persistence** | `sqlite3`, `shared_preferences`, `path_provider` |
| **Networking & P2P** | `shelf`, `shelf_router`, `shelf_multipart`, `network_info_plus`, SSE |
| **Artificial Intelligence** | Flutter HTTP, secure storage (BYOK), `flutter_litert_lm` (Gemma) |
| **UI, Assets & Icons** | `flutter_animate`, `material_symbols_icons`, `flutter_svg`, `country_flags` |
| **Camera & QR** | `mobile_scanner`, `pretty_qr_code` |
| **Palette Extraction** | `palette_generator_master` |
| **Localization** | `flutter_localizations`, `intl` |

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (tested with 3.47.4)
- [Dart SDK](https://dart.dev/get-dart) 3.13.3 or compatible
- Android Studio / VS Code with Flutter extensions
- Android device or emulator (Android 8.0+ recommended for LiteRT-LM support)

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/notnancldr/bahasa-flutter.git
   cd bahasa-flutter
   ```

2. **Install project dependencies:**
   ```bash
   flutter pub get --enforce-lockfile
   ```

3. **Generate localizations if you changed an ARB file**

   ```bash
   flutter gen-l10n
   ```

4. **Optional online AI**

   Open **Settings → AI Processing Mode → Online**. Enter your key and check the suggested provider and destination before connecting. Search the live catalog, select a text model and save. Keys last for the current session by default. Remembering a key uses OS-protected storage. Disconnect in **Manage connections** to remove it.

   Listing models does not run inference. Generating cards sends the deck inputs and previously generated words to the provider and may incur charges. OpenRouter may forward them to a model provider. Web supports import and practice without keys. See [the implementation plan](PLAN.md) for endpoint contracts.

5. **Launch the application:**
   ```bash
   flutter run
   ```

---

## 🧪 Testing & Code Quality

Run the test suite:
```bash
flutter test
```

Analyze the codebase for static warnings and lint rules:
```bash
flutter analyze
```

Format code according to Dart conventions:
```bash
dart format lib test
```

---

## 🤝 Contributing

Contributions, feature suggestions, and bug reports are welcome!
1. Fork the Project.
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`).
3. Commit your Changes (`git commit -m 'Add some AmazingFeature'`).
4. Push to the Branch (`git push origin feature/AmazingFeature`).
5. Open a Pull Request.

---

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.
