# ZoneTwo — App Store Connect 등록용 메타데이터 (KO / EN)

App Store Connect에 그대로 복사해서 붙여넣을 수 있도록 글자 수 제한까지 맞춘 완성본입니다.

---

## 1. 기본 앱 정보
- **Primary Language:** English (U.S.) + Korean (`ko`)
- **Bundle ID (iOS):** `com.z2tap.Z2Tap`
- **Bundle ID (watchOS):** `com.z2tap.Z2Tap.watchkitapp`
- **SKU:** `Z2TAP-IOS-001`
- **Category:** Primary `Health & Fitness` · Secondary `Sports`
- **Price:** Free (`₩0 / $0.00`)
- **Age Rating:** `4+` (All answers: None)

---

## 2. 한국어 (Korean — `ko`)

- **앱 이름 (30자 제한):** `ZoneTwo: 존2 심박 알림` *(16자)*
- **부제목 (30자 제한):** `애플워치 존2 상한 진동 · 주간 누적` *(20자)*
- **프로모션 텍스트 (170자 제한):**
  `달리는 동안 심박수가 Zone 2 상한을 넘었을 때만 손목을 톡. 복잡한 그래프 없이, Apple Watch에서 가장 가볍게 존2 러닝을 지켜보세요.`
- **키워드 (100자 제한, 쉼표 구분):**
  `존2,Zone2,심박수,애플워치,러닝,달리기,진동알림,심박알림,유산소,저강도,마라톤,NRC,스트라바,건강`

- **설명 (Description):**
```text
Zone 2 러닝, 시계를 계속 내려다보지 마세요.
ZoneTwo는 달리는 동안 심박수가 설정한 Zone 2 상한을 넘었을 때만 Apple Watch 진동과 짧은 음성으로 알려주는 미니멀 러닝 앱입니다.

■ 꼭 필요한 핵심 기능만
• 상한 초과 시에만 손목 진동 알림 (워밍업·신호 대기 시 불필요한 하한 알림 없음)
• 10초 지속 초과 판정 + 3 BPM 복귀 기준 적용으로 잦은 오알림 방지
• 음악을 끊지 않고 볼륨만 잠깐 낮춰 안내하는 음성 알림 (AirPods 지원)
• 5존 심박 색상 에스컬레이션 (Zone 3~5 진입 시 화면과 진동으로 즉시 인지)

■ 주간 · 월간 · 전체 Zone 2 누적 한눈에
• WHO 권장 주 150분 기본 목표 (원하는 분 단위로 자유롭게 변경)
• 최근 러닝별 5존(50–100%) 심박 비율 바 및 상세 요약
• Apple 건강(HealthKit) 나이·안정시 심박수 기반 Karvonen 상한 자동 계산 + 직접 미세 조정

■ 다른 러닝 앱과도 편하게
• 단독 실행 시 Apple 건강에 기록 저장 → Apple 피트니스 및 Strava 자동 연동
• '알림만(Alert Only)' 모드로 iPhone NRC 등과 함께 사용 시 중복 기록 방지

■ 100% 무료 · 프라이버시 우선
• 회원가입 없음 · 광고 없음 · 외부 서버 전송 없음
• 모든 건강 데이터는 오직 사용자의 iPhone과 Apple Watch 안에서만 처리됩니다.
```

---

## 3. 영어 (English U.S. — `en-US`)

- **App Name (30 chars max):** `ZoneTwo: Zone 2 HR Alert` *(24 chars)*
- **Subtitle (30 chars max):** `Apple Watch Zone 2 Wrist Tap` *(28 chars)*
- **Promotional Text (170 chars max):**
  `A gentle wrist tap only when your heart rate drifts above Zone 2. Zero clutter, zero nagging low-HR alerts—built for effortless aerobic base running.`
- **Keywords (100 chars max):**
  `zone 2,heart rate,apple watch,running,aerobic,maf,haptic,alert,pace,jogging,cardio,strava,nrc,bpm`

- **Description:**
```text
Stop staring at your wrist during easy runs.
ZoneTwo is a minimalist Apple Watch companion that gently taps your wrist only when your heart rate drifts above your Zone 2 limit.

■ BUILT FOR REAL EASY RUNS
• Upper-limit alerts only—no annoying low-HR alerts during warm-ups or stoplights
• Smart 10-second sustained breach detection + 3 BPM hysteresis to prevent alert fatigue
• Optional voice cues that briefly lower your music volume instead of pausing it
• Clear high-contrast OLED screen with escalating visual & haptic cues for Zones 3–5

■ WEEKLY, MONTHLY & ALL-TIME ZONE 2 TOTALS
• Track your Zone 2 minutes against a customizable weekly goal (150 min default)
• Clean 5-zone heart rate breakdown for every recent run
• Automatic Karvonen Zone 2 limit from Apple Health (age & resting HR) with manual ±1 BPM override

■ WORKS WITH YOUR RUNNING SETUP
• Standalone mode saves workouts directly to Apple Health for seamless Apple Fitness & Strava sync
• Alert Only mode lets you pair ZoneTwo with iPhone running apps like NRC without duplicate Apple Health workouts

■ FREE & PRIVATE BY DESIGN
• No account, no subscriptions, no ads, no cloud servers
• All HealthKit data stays 100% on your iPhone and Apple Watch.
```

---

## 4. 인앱 결제 (StoreKit 2 · Consumable Tip Jar 3종)

App Store Connect → **In-App Purchases** → Type: **Consumable**

| Product ID | Reference Name | KO Display Name / Description | EN Display Name / Description | Price Tier |
|---|---|---|---|---|
| `com.z2tap.tip.small` | Tip Small (Espresso) | 아메리카노 한 잔 / 아메리카노 한 잔으로 ZoneTwo를 응원합니다. | Espresso / Support ZoneTwo with an espresso. | ₩2,200 / $1.99 |
| `com.z2tap.tip.medium` | Tip Medium (Latte) | 라떼 한 잔 / 라떼 한 잔으로 ZoneTwo를 응원합니다. | Latte / Support ZoneTwo with a latte. | ₩4,400 / $3.99 |
| `com.z2tap.tip.large` | Tip Large (Post-Run Treat) | 러닝 후 간식 / 러닝 후 간식으로 ZoneTwo를 응원합니다. | Post-Run Treat / Support ZoneTwo with a post-run treat. | ₩6,600 / $6.99 |

---

## 5. App Privacy (개인정보 보호 라벨 답변)
- **"Do you or your third-party partners collect data from this app?"** → **`No, we do not collect data from this app`**
- HealthKit, UserDefaults 모두 100% 기기 내 처리 (`PrivacyInfo.xcprivacy` 포함 완료)

---

## 6. App Review Information (심사관에게 남기는 메모)
```text
Thank you for reviewing ZoneTwo!

1. Purpose & HealthKit Usage:
   ZoneTwo is an Apple Watch + iOS Zone 2 heart rate alert companion for runners.
   - iOS reads age, resting heart rate, and running workouts from Apple Health to auto-calculate a Zone 2 upper heart rate limit and aggregate weekly/monthly/all-time Zone 2 minutes.
   - watchOS reads live heart rate via HKWorkoutSession and triggers haptic/audio alerts when the user stays above their Zone 2 limit for 10+ seconds.
   - When "Alert Only" mode is enabled in Settings, the watchOS workout session is explicitly discarded on end so no duplicate workout is saved to Apple Health.

2. Optional Tip Jar (Consumable In-App Purchases):
   All core features are 100% free. Settings → Tip Jar offers three optional consumable tips via StoreKit 2 (com.z2tap.tip.small, com.z2tap.tip.medium, com.z2tap.tip.large) with no external payment links.

3. Demo / Testing Notes:
   No sign-in or account is required. You can test the iOS home/settings UI and Tip Jar immediately, and start a watchOS workout session directly from the centered Start button on Apple Watch.
```
