# ZoneTwo Design & Architecture Principles (v1.1)

ZoneTwo is a minimalist, privacy-first **heart-rate Zone 2 companion for every workout** (Running, Strength, Walking, Cycling) across Apple Watch and iPhone. This document is the permanent constitution for every design and engineering decision.

---

## 1. Product Boundaries (What We Build — and Never Build)

| ZoneTwo IS | ZoneTwo is NOT |
|---|---|
| 1-tap workout start & glanceable live heart-rate zone HUD | A heavy gym-log tracker (sets, reps, barbell weights) |
| Personal Zone 2 BPM range (`lower–upper`) shown everywhere | Vague percentages that force mental math mid-workout |
| Calm, anti-fatigue haptic/voice coaching | Constant nagging for going "too slow" or during heavy lifts |
| 100% on-device Apple Health + WorkoutKit native citizen | Accounts, cloud servers, ads, social feeds, or paywalls |

---

## 2. Visual & Interaction Design Principles

### Rule 1 — One Hero Per Screen
Every screen has **one unmistakable focal element**. Secondary controls must remain visually quiet (borderless or low-contrast monochrome) and never compete with the hero via heavy grey boxes or redundant text.
- **Watch Ready**: Hero = emerald `Start` circle. Workout selector = uniform Apple Fitness `figure.*` human-silhouette SF Symbols (`figure.run`, `figure.strengthtraining.traditional`, `figure.walk`, `figure.outdoor.cycle`) rendered at uniform 15pt optical height with a 4pt active emerald dot (never mix `figure.*` silhouettes with object glyphs like `dumbbell.fill`; zero text clutter). Top and bottom slots share matched vertical heights so `Start` sits at true optical center from 40mm SE to 49mm Ultra.
- **Watch Live**: Hero = large monospaced `BPM` with ambient zone glow. Top bar = `elapsed · kcal`, bottom = `Zone N · lower–upper`.
- **Watch Controls**: Icon-only rounded tiles (`50pt` tall) with labels placed **outside below** so localized text never clips on 40mm screens.
- **iOS Home**: Hero = weekly/monthly/all-time `Zone 2 minutes` + `♥ lower–upper BPM` pill.
- **iOS Settings**: Hero = `Zone 2 Ceiling` stepper + live-updating `lower–upper BPM` band.

### Rule 2 — Strictly 2 Brand Accents on Pure Neutrals
All tokens live exclusively in `Packages/Z2Core/Sources/Z2Core/DesignTokens.swift` (`DS`):
- **Neutrals**:
  - iOS Canvas `#F5F5F7`, Surface `#FFFFFF`, Ink `#111113` / `#52525B` / `#8E8E93`
  - watchOS Canvas `#000000` (true OLED black)
- **Brand Accents (2 only)**:
  - **Zone 2 Emerald**: `#18B572` (iOS) / `#2BD498` (watchOS)
  - **Heart Coral**: `#FF3E6C` (iOS) / `#FF4F79` (watchOS) — reserved strictly for heart iconography (`♥`), echoing the app icon.
- **Semantic 5-Zone Palette** (aligned with Apple Watch Workout):
  - `Z1 #60A5FA` · `Z2 #18B572/#2BD498` · `Z3 #F59E0B` · `Z4 #F97316` · `Z5 #EF4444`

### Rule 3 — Apple Native Scale & Zero-Clip Responsive Layout
- **iOS HIG Standard**: `34pt` Large Title, `46pt` Hero, `36pt` Stepper, `20pt` Sheet Title, `16pt` Body, `13.5pt` Caption, `44×44pt` minimum touch targets.
- **watchOS Responsive Sizing (`40mm SE` → `49mm Ultra`)**: Use `GeometryReader` + proportional `VStack` spacing rather than hardcoded `ZStack` overlays. Always test the smallest 40mm watch before shipping.

### Rule 4 — Mode-Aware, Anti-Fatigue Coaching
- **Cardio modes (Running · Walking · Cycling)**: Alert only when heart rate stays above Zone 2 ceiling for **10s+** (with **3 BPM hysteresis** and `.duckOthers` voice cues that never pause music).
- **Strength mode**: High heart rate spikes during heavy sets are normal — suppress "slow down" alarms and gently confirm **Zone 2 recovery** between sets while tracking live BPM, elapsed time, and active kcal.

### Rule 5 — Apple Ecosystem Native First
- **Apple HealthKit**: Single source of truth. Reads all heart-rate workouts (cardio + strength) and writes workouts + active energy so Apple Fitness rings fill identically to Apple's Workout app.
- **Apple WorkoutKit**: Export custom Zone 2 `HeartRateRangeAlert` plans straight into Apple Watch's built-in Workout app (`Send to Apple Watch Workout`).

---

## 3. Architecture & Quality Principles

1. **Pure Domain Core (`Packages/Z2Core`)**
   - Zero UIKit / WatchKit / HealthKit imports inside `Z2Core`.
   - Deterministic, unit-tested logic for `ZoneCalculator`, `CeilingAlertEngine`, `WorkoutStats`, `Z2Settings`, and `DS` tokens.
2. **Forward/Backward-Safe Persistence**
   - All `Codable` models (`Z2Settings`, `WorkoutZoneSummary`) must implement `decodeIfPresent` defaults and `WCSession` dictionary round-trip tests so app updates never lose user settings.
3. **Localization & Store Compliance Hygiene**
   - Never pass interpolated strings into SwiftUI `LocalizedStringKey("key.\(val)")` — always use `NSLocalizedString("key.\(val)", comment: "")`.
   - Never hardcode third-party trademarks in UI copy, Info.plist descriptions, or App Store metadata.
   - Always listen to `StoreKit.Transaction.updates` at launch and support automatic retry on product fetch.
4. **Pre-Release QA Gate**
   - `swift test` passes 100% in `Packages/Z2Core`.
   - Visual check across smallest-to-largest Apple Watch (`40mm SE` → `49mm Ultra`) and iPhone (`6.1"` → `6.9"`) simulators.
   - `xattr -cr` before archive + `sips -g hasAlpha` = `no` on all icons.
