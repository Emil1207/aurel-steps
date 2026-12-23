# AUREL — Luxury Step Tracker & Native Widgets (Flutter)

A Flutter mobile app crafted in **Obsidian & Champagne Gold** with native Android Home Screen widgets (`AppWidgetProvider` + Canvas chronograph ring rendering) and hardware `Sensor.TYPE_STEP_COUNTER` integration.

## Features
- **Today**: Animated 60-tick horological chronograph ring, daily steps, distance, active energy, active minutes, quick step simulator controls, and cadence sparkline.
- **Activity**: Current & best streaks, interactive 7-day bar chart with dashed goal line, clickable hourly timeline (`7 AM – 7 PM`), and achievement milestones.
- **Widgets**: Live-synced previews with surface switcher (*Obsidian*, *Graphite*, *Ivory*) and one-tap **Add to Home Screen** pinning for:
  - **Small (2×2)** Chronograph Ring (`AurelSmallWidgetProvider`)
  - **Medium (4×2)** Daily Summary (`AurelMediumWidgetProvider`)
- **Goal**: Target slider (`4,000–25,000`), metallic finish switcher (*Champagne Gold*, *Rose Gold*, *Warm Platinum*, *Antique Bronze*), `km/mi` & `kcal/kJ` toggles, stride calibration, hardware step sensor permission toggle, and evening reminder toggle.

## Install on Your Android Phone
1. Copy `build/app/outputs/flutter-apk/app-release.apk` to your Android phone.
2. Open the APK file on your phone (enable **Install unknown apps** for your file manager/browser if prompted).
3. Tap **Install**, open **AUREL**, and go to **Goal → Phone Step Sensor → Enable** to grant **Physical Activity** permission.
4. Add a Home Screen widget either:
   - From inside the app: **Widgets → Add to Home Screen**, or
   - Long-press your Android Home Screen → **Widgets** → **AUREL**.

## Rebuild from Source
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
The compiled APK is output at `build/app/outputs/flutter-apk/app-release.apk`.

## Project Layout
- `lib/main.dart` — 4-tab luxury UI shell (`Today`, `Activity`, `Widgets`, `Goal`)
- `lib/theme.dart` — Obsidian palette, serif/tabular typography, and 4 metallic finishes
- `lib/models.dart` — `AurelState`, `StepMetrics`, and JSON persistence
- `lib/native_bridge.dart` — `MethodChannel` / `EventChannel` bridge to Kotlin
- `lib/widgets/chrono_ring.dart` — CustomPainter horological chronograph ring
- `android/app/src/main/kotlin/com/aurel/aurel_steps/MainActivity.kt` — Hardware step counter, SharedPreferences sync, and `requestPinAppWidget`
- `android/app/src/main/kotlin/com/aurel/aurel_steps/AurelWidgetRenderer.kt` — Native Canvas ring renderer and `RemoteViews` updater
- `android/app/src/main/res/layout/aurel_widget_*.xml` — Native Small & Medium widget layouts
