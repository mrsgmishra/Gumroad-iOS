# Gumroad — Sales Simulator (iOS)

Native SwiftUI recreation of the Android app **Gumroad** (`com.aistudio.gumroad.salestracker` v1.0): a local-only simulated-sales tracker with burst scheduling, auto-sales, local notifications, and a sales history log.

No network calls, no third-party dependencies. iOS 17+.

## Features

- **Product Vault** seeded with the same 6 products, search + ALL / PAID / FREE filters.
- **Tap a product card** to schedule a simulated sale burst using the selected preset:
  - `2 in 30m` (default), `+2 Min`, `+5 Min`, `+15 Min`, `3 in 15m`, `Custom Time`.
- **Burst Config** panel: alerts count (1–20), time window (1–720 min), default start lead time (1–1440 min).
- **Custom Time** picker: pick an exact hour/minute; rolls to tomorrow if the time already passed.
- **Instant test** (bolt button on a card, or "Test Alert Now" in Settings): fires a notification immediately and logs a sale. Uses a demo product ("Demo SaaS Boilerplate", $49) if the vault is empty.
- **Auto-Sales**: 3 randomized sales per hour (minutes in 0–17, 20–37, 40–57 with up to 30s jitter), materialized as a rolling 24-hour window of pending alerts and topped up on every launch/foreground.
- **Scheduled Products** sheet: pending alerts with next trigger time and per-alert cancel, plus Cancel All.
- **Sales Activity Log** sheet: every fired alert with amount, timestamp, relative time, auto-sale marker, and Clear History.
- **Settings & Products** sheet: add product (name, price, Free $0 toggle), quick-add preset ideas, notification permission hub, utilities, version.
- **Local notifications** via `UNUserNotificationCenter` (calendar triggers, foreground banners enabled).
- **Persistence** in `Application Support/Gumroad/state.json`.
- Same dark Gumroad palette (pink `#FF90E8`, yellow `#FFD026`, card `#1A1A1A`) and the original app logo/icon.

## Project layout

```
project.yml                     XcodeGen spec (app + unit test targets)
Gumroad/
  App/GumroadApp.swift          Entry point
  Core/Models.swift             Product, SalesLog, ScheduledAlert, SchedulePreset
  Core/SalesEngine.swift        Pure scheduling/auto-sales/formatting logic
  Core/GumroadStore.swift       ObservableObject state, actions, persistence, reconcile
  Core/NotificationManager.swift UNUserNotificationCenter wrapper
  UI/Theme.swift                Colors, fonts, card style, haptics
  UI/Components.swift           StatCard, ProductCard, TimeSelectController, banner, chips
  UI/DashboardView.swift        Main screen
  UI/SettingsSheet.swift        Settings & Products
  UI/ScheduleQueueSheet.swift   Scheduled Products
  UI/SalesHistorySheet.swift    Sales Activity Log
  UI/CustomTimePickerDialog.swift
  Resources/Assets.xcassets     AppIcon, Logo, AccentColor
Tests/GumroadTests/             XCTest coverage for engine + store behavior
.github/workflows/ios.yml       macOS CI: test → unsigned archive → Gumroad.ipa artifact
```

## Build & install (no Mac needed)

1. Push this folder to a GitHub repository (default branch `main`).
2. Open **Actions → iOS Build → Run workflow** (or just push). Wait ~5–10 minutes.
3. Download the **`Gumroad-ipa`** artifact from the workflow run and unzip it to get `Gumroad.ipa`.
4. On Windows, install [Sideloadly](https://sideloadly.io/) and connect your iPhone.
5. Drag `Gumroad.ipa` into Sideloadly, enter your Apple ID, and click **Start**.
   - Free Apple IDs require enabling **Developer Mode** on the iPhone (Settings → Privacy & Security → Developer Mode) and trusting the developer profile (Settings → General → VPN & Device Management).
   - Free provisioning expires after 7 days; re-sideload to renew.
6. On first launch, tap **Allow Notifications** so scheduled sale alerts appear as system notifications.

## No iPhone? Test in a virtual iPhone in your browser (free)

The workflow also produces **`Gumroad-simulator.zip`** (an iOS Simulator `.app` bundle), which can be streamed in a browser by [Appetize.io](https://appetize.io):

1. Create a free account at <https://appetize.io> (no credit card).
2. Go to <https://appetize.io/upload> and upload `Gumroad-simulator.zip` (extract it from the **`Gumroad-simulator`** artifact of the workflow run).
3. Pick an iPhone model and click **Run** — a virtual iPhone opens in your browser tab.

Free-plan limits (as of 2026): 30 streaming minutes per month, 3-minute session limit, 2 active devices. App data resets between sessions, and system notifications may not display inside the streamed simulator (in-app scheduling, banners, and the sales log all work).

## Local development (on a Mac)

```bash
brew install xcodegen
xcodegen generate
open Gumroad.xcodeproj
```

Or from the command line:

```bash
xcodebuild test -project Gumroad.xcodeproj -scheme Gumroad \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Notes on the iOS adaptation

- Android's `AlarmManager` + `WorkManager` are replaced by pre-scheduled `UNCalendarNotificationTrigger`s plus a clock-based reconcile on launch/foreground. Any pending alert whose trigger time has passed is fired into the sales log and its product's `salesCount` is incremented.
- Auto-sales are materialized as a rolling 24-hour window (3 alerts per hour) and topped up whenever the app becomes active. Disabling Auto-Sales removes all pending auto alerts.
- The Android boot receiver / exact-alarm permissions have no iOS equivalent and are not needed.
