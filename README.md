# ZoneTwo (iOS + watchOS)

> **Zone 2 심박수 상한을 벗어나면 손목에서 조용히 알려주는 애플워치 러닝 앱**  
> 실용적 레이어 분리 (`Z2Core` 순수 로직 + 단일 `Store` + 독립 `Services` + 선언형 `Views`) · 서버비 0원 · 한/영 동시 지원

---

## 프로젝트 구조

```text
zonetwo/
├── project.yml                         # XcodeGen 설정 (iOS + watchOS 타깃 자동 생성)
├── docs/                               # GitHub Pages 지원 페이지 & 개인정보처리방침 (한/영)
├── scripts/upload_testflight.sh        # TestFlight 아카이브 & 업로드 스크립트 (환경변수 주입)
├── Packages/Z2Core/                    # 순수 Swift 공용 코어 (HealthKit/WatchKit 의존성 0%)
│   └── Sources/Z2Core/
│       ├── Models.swift                # HeartRateZone, Z2Settings (+ clamping & codec)
│       ├── ZoneCalculator.swift        # Tanaka + Karvonen 70% 상한 + 5구간 분류
│       ├── CeilingAlertEngine.swift    # 5초 EMA + 10초 버퍼 + 3 BPM 히스테리시스 상태머신
│       ├── WorkoutStats.swift          # 5구간 집계 + 주/월/전체 통계 + UUID JSON 캐시
│       └── DesignTokens.swift          # iOS + watchOS 공용 디자인 토큰
├── Z2Tap/                              # iOS 앱 (Display Name: ZoneTwo)
│   ├── Z2TapApp.swift
│   ├── Store/AppStore.swift            # 단일 Source of Truth
│   ├── Services/                       # HealthService, WatchSyncService, TipJarService
│   ├── Views/                          # SharedComponents, HomeView/Sheets, SettingsView/Sheets
│   └── Resources/ (en.lproj / ko.lproj)
└── Z2TapWatch/                         # watchOS 단독 실행 앱 (Display Name: ZoneTwo)
    ├── Z2TapWatchApp.swift
    ├── Services/                       # WatchWorkoutStore, WatchAlertPlayer (햅틱 + 오디오 덕킹)
    ├── Views/WatchViews.swift          # 40mm 정중앙 Ready · OLED Live BPM(AOD) · 스와이프 종료
    └── Resources/ (en.lproj / ko.lproj)
```

---

## Xcode 빌드 & 실행

```bash
brew install xcodegen
xcodegen generate
open Z2Tap.xcodeproj
```

Xcode에서 `Z2Tap`, `Z2TapWatch` 타겟의 **Signing & Capabilities**에서 본인 Apple Developer Team을 선택하고 실행(`Cmd + R`)하세요.

## 코어 테스트 실행

```bash
cd Packages/Z2Core && swift test
```

## TestFlight 배포 (CLI)

민감한 인증 키(`.p8`)와 ID는 절대 커밋하지 않고 환경변수로만 주입합니다:

```bash
export ASC_KEY_PATH="$HOME/Downloads/AuthKey_XXXXXXXXXX.p8"
export ASC_KEY_ID="XXXXXXXXXX"
export ASC_ISSUER_ID="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
export APPLE_TEAM_ID="XXXXXXXXXX"
./scripts/upload_testflight.sh
```
