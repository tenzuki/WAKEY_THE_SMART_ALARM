# Wakey – Technical Specification

## 1. Overview

Wakey is a behavioral alarm application designed to enforce wake-up actions using missions, anti-snooze mechanisms, and a personality-driven UX system.

---

## 2. Tech Stack

### Frontend

* Flutter (latest stable)
* Dart

### Backend (MVP)

* None (offline-first)

### Storage

* Hive (preferred) or SQLite

### Android Native

* AlarmManager (Exact alarms)
* Foreground Services
* BroadcastReceiver
* WorkManager (fallback)

---

## 3. Core Modules

### 3.1 Alarm Engine

Features:

* Create/Edit/Delete alarms
* Repeat scheduling (custom days)
* Multiple alarms
* Snooze control (limit/disable)
* Custom tones
* Gradual volume increase

Technical:

* Use AlarmManager.setExactAndAllowWhileIdle()
* BOOT_COMPLETED receiver to restore alarms
* Foreground service for active alarm

---

### 3.2 Alarm Trigger Flow

1. Alarm fires → BroadcastReceiver
2. Launch full-screen activity
3. Start Foreground Service
4. Play looping sound
5. Block exit until mission complete

---

### 3.3 Mission Engine

Mission Types (MVP):

* Math problems
* Shake detection

Structure:
Mission:

* id
* type
* difficulty
* config

Logic:

* Validate completion
* Retry on failure

---

### 3.4 Snooze System

* Limit snoozes (0–3)
* Increase difficulty per snooze
* Volume escalation

---

### 3.5 Anti-Cheat System

Detect:

* App force close
* Volume reduction
* Phone restart

Actions:

* Restart alarm
* Increase intensity

---

### 3.6 Personality System

States:

* Calm
* Angry
* Super Angry

Triggers:

* On-time → Calm
* Snooze → Angry
* Missed → Super Angry

Outputs:

* Character image
* Dialogue text
* UI color change

---

### 3.7 Streak System

Track:

* Daily success
* Snooze count
* Respect level

---

## 4. Data Models

Alarm:

* id
* time
* repeatDays
* isEnabled
* snoozeLimit
* missionType
* tone

UserStats:

* streak
* missedDays
* respectLevel

Mission:

* type
* difficulty
* config

---

## 5. Permissions Required

* RECEIVE_BOOT_COMPLETED
* WAKE_LOCK
* FOREGROUND_SERVICE
* POST_NOTIFICATIONS
* ACTIVITY_RECOGNITION

---

## 6. Performance Requirements

* Alarm latency < 1 second
* Works offline
* Survives app kill & reboot

---

## 7. Folder Structure

lib/
core/
data/
features/
ui/

---

## 8. MVP Scope

* Alarm engine
* 2 mission types
* Basic UI
* Local storage only

---

## 9. Future Enhancements

* AI insights
* Cloud sync
* Smartwatch integration
