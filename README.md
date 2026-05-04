<div align="center">

<img src="screenshots/banner.png" alt="Wakey Banner" width="100%"/>

# 🌅 WAKEY — The Smart Alarm

### *The alarm app that makes sure you actually wake up.*

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Android](https://img.shields.io/badge/Android-API%2021+-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://android.com)
[![Kotlin](https://img.shields.io/badge/Kotlin-Native-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white)](https://kotlinlang.org)
[![AdMob](https://img.shields.io/badge/AdMob-Monetized-EA4335?style=for-the-badge&logo=google&logoColor=white)](https://admob.google.com)
[![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)](LICENSE)

**Available on Google Play** — Closed Beta

</div>

---

## 🧠 What is Wakey?

**Wakey** is a behavioral smart alarm app powered by a grumpy grandma mascot who *will not let you sleep in*. Unlike regular alarms, Wakey forces you to complete a **cognitive mission** before you can dismiss it — math problems, memory games, and more — ensuring you're genuinely awake, not just half-conscious.

After your alarm, Wakey seamlessly chains into your **morning rituals**, helping you build lasting wake-up habits with streaks, stats, and gamified progress.

> 🏆 No snooze. No cheating. Just waking up — for real.

---

## 📱 Screenshots

<div align="center">

| Home | Rituals | Progress | Settings |
|:----:|:-------:|:--------:|:--------:|
| <img src="screenshots/home.png" width="180"/> | <img src="screenshots/rituals.png" width="180"/> | <img src="screenshots/stats.png" width="180"/> | <img src="screenshots/settings.png" width="180"/> |

</div>

---

## ✨ Features

### 🔔 Smart Alarm System
- **Exact alarm scheduling** with Android `AlarmManager`
- **Foreground service** ensures the alarm fires even from the background
- **Gradual volume ramp-up** — starts soft, gets louder
- **Anti-Cheat / Strict Mode** — blocks volume buttons during alarm
- **Full-screen alarm popup** — wakes over the lock screen

### 🧩 Cognitive Wake-Up Missions
| Mission | How It Works |
|---------|-------------|
| 🔢 **Math** | Solve arithmetic problems — no cheating! |
| 🧠 **Memory** | Memorize and recall a sequence |
| 📝 **Shake** | Physical shake to prove you're up |

### 🌅 Morning Rituals
- Schedule daily rituals to run **right after your alarm**
- Ritual fires automatically on the success screen — zero friction
- Track your **ritual streak** and build lasting habits

### 👵 Grandma Personality System
- **10-level alarm tone system** — from gentle whispers to full scolding
- Each level uses a custom grandma voice generated in Python
- Tone preview before setting your alarm

### 📊 Progress & Gamification
- **Respect Level** — earned by waking on time
- **Wake Streak** — consecutive days woken on time
- **Weekly activity chart** — visualize your progress
- **On-time rate** tracking

### 💎 Premium Features
- **Lifetime Premium** — unlimited alarms & missions
- **Monthly Premium** — subscription plan
- **Remove Ads** — clean ad-free experience
- **24-hour trial** via rewarded ad

### ⚙️ Advanced Settings
- Alarm difficulty & mission type selector
- Battery optimization bypass guide
- Notification permission manager
- Exact alarm permission handler

---

## 🏗️ Tech Stack

```
Frontend:  Flutter (Dart) + Riverpod + Hive
Backend:   Native Kotlin (Android Foreground Service)
Audio:     Python-generated grandma tones → MediaPlayer (FileDescriptor)
Storage:   Hive (local) + SharedPreferences (native bridge)
Ads:       Google AdMob (Banner + Rewarded)
Billing:   Google Play Billing
```

### Architecture
```
┌─────────────────────────────────────────┐
│              Flutter UI Layer           │
│  Riverpod State • Hive Persistence     │
├─────────────────────────────────────────┤
│           MethodChannel Bridge          │
├──────────────┬──────────────────────────┤
│  AlarmManager│  AlarmForegroundService  │
│  (Kotlin)    │  (Audio + Anti-Cheat)    │
├──────────────┼──────────────────────────┤
│ AlarmBroad-  │  RitualBroadcastReceiver │
│ castReceiver │  (Schedule-aware guard)  │
└──────────────┴──────────────────────────┘
```

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK `^3.11.0`
- Android Studio / VS Code
- Android device or emulator (API 21+)
- Java 17

### Setup

```bash
# Clone the repo
git clone https://github.com/tenzuki/WAKEY_THE_SMART_ALARM.git
cd WAKEY_THE_SMART_ALARM

# Install dependencies
flutter pub get

# Run in debug mode
flutter run

# Build release AAB
flutter build appbundle --release
```

### Signing (Release Builds)
Create `android/key.properties`:
```properties
storeFile=your-keystore.jks
storePassword=your-password
keyAlias=your-alias
keyPassword=your-key-password
```

---

## 📁 Project Structure

```
lib/
├── core/
│   ├── services/          # AndroidAlarmPlatform, MethodChannel
│   └── utils/             # Colors, quotes, theme
├── data/
│   ├── local/             # Hive repositories
│   └── models/            # AlarmModel, RitualModel, StatsModel
├── features/
│   ├── alarms/            # Alarm controller + scheduling
│   ├── rituals/           # Ritual controller + streak logic
│   └── stats/             # Stats controller
└── ui/
    ├── screens/           # All app screens
    └── widgets/           # Reusable components

android/app/src/main/kotlin/com/example/wakey/
├── AlarmBroadcastReceiver.kt   # Alarm trigger entry point
├── RitualBroadcastReceiver.kt  # Ritual trigger (alarm-aware guard)
├── AlarmForegroundService.kt   # Audio + volume ramp + anti-cheat
├── AlarmScheduler.kt           # Native alarm scheduling
├── RitualScheduler.kt          # Native ritual scheduling
└── MainActivity.kt             # Flutter ↔ Native bridge
```

---

## 🔐 Key Engineering Decisions

### 1. Race-Condition-Free Alarm Priority
When alarm and ritual are scheduled for the same time, `RitualBroadcastReceiver` reads the stored alarm schedule and yields if any alarm fires within ±10 minutes — completely immune to Android broadcast ordering.

### 2. R8-Safe Audio Loading
Instead of Java reflection (`getDeclaredField`), audio resources are loaded via a compile-time `when` map — guaranteed to work in release/minified builds.

### 3. Post-Alarm Ritual Discovery
After every alarm mission success, the app scans Hive (via Riverpod) for any ritual due within the last 2 hours. Zero native coordination — pure Flutter.

---

## 📄 Privacy Policy

[View Privacy Policy](https://tenzuki.github.io)

---

## 👨‍💻 Author

**Tenzin** — [@tenzuki](https://github.com/tenzuki)

---

<div align="center">

*Built with ❤️ and a lot of grandma energy 👵*

⭐ Star this repo if Wakey made you wake up!

</div>
