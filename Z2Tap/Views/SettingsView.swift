import SwiftUI
import StoreKit
import WorkoutKit
import Z2Core

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.requestReview) private var requestReview
    @Environment(\.openURL) private var openURL

    @State private var showAgeSheet = false
    @State private var showTipSheet = false
    @State private var showAppleWorkoutSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.md) {
                Text("settings.title")
                    .font(DS.Typography.pageTitle)
                    .tracking(-0.8)
                    .foregroundStyle(DS.Color.ink1)
                    .padding(.top, DS.Space.sm)

                ceilingCard
                appleWorkoutCard
                alertOptionsCard
                supportCard

                Button {
                    if let url = privacyPolicyURL { openURL(url) }
                } label: {
                    Text(legalFootText)
                        .font(.system(size: 13))
                        .foregroundStyle(DS.Color.ink3)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, DS.Space.lg)
            .padding(.bottom, DS.Space.xxl)
        }
        .background(DS.Color.canvas.ignoresSafeArea())
        .sheet(isPresented: $showAgeSheet) {
            AgeCeilingSheet { store.applyAgePreset($0) }
                .presentationDetents([.medium])
                .presentationCornerRadius(DS.Radius.sheet)
        }
        .sheet(isPresented: $showTipSheet) {
            TipJarSheet(tipJar: store.tipJar)
                .presentationDetents([.height(420)])
                .presentationCornerRadius(DS.Radius.sheet)
        }
        .sheet(isPresented: $showAppleWorkoutSheet) {
            AppleWorkoutExportSheet(range: store.settings.zone2Range, rangeLabel: store.settings.zone2RangeLabel)
                .presentationDetents([.medium])
                .presentationCornerRadius(DS.Radius.sheet)
        }
    }

    private var ceilingCard: some View {
        VStack(alignment: .leading, spacing: DS.Space.sm) {
            HStack {
                Text("settings.ceiling_title").font(DS.Typography.caption).foregroundStyle(DS.Color.ink3)
                Spacer()
                Button { showAgeSheet = true } label: {
                    Image(systemName: "info.circle").font(.system(size: 18, weight: .medium)).foregroundStyle(DS.Color.ink3)
                }
                .buttonStyle(.plain)
            }

            HeroStepperControl(
                valueText: "\(store.settings.ceilingBPM)",
                unitKey: "settings.bpm_unit",
                onDecrement: { store.adjustCeiling(by: -1) },
                onIncrement: { store.adjustCeiling(by: 1) }
            )

            HStack(spacing: 6) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(DS.Color.heartLight)
                Text(String(format: NSLocalizedString("settings.zone2_range_fmt", comment: ""), store.settings.zone2RangeLabel))
                    .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(DS.Color.zone2iOS)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(DS.Color.zone2iOS.opacity(0.09))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            if store.settings.ceilingSource != .autoHealth {
                HStack {
                    Text(customSourceText).font(.system(size: 13)).foregroundStyle(DS.Color.ink3)
                    Spacer()
                    Button { store.resetToAutoCeiling() } label: {
                        Text("settings.reset_auto").font(.system(size: 13.5, weight: .bold)).foregroundStyle(DS.Color.zone2iOS)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
        }
        .padding(DS.Space.lg)
        .background(DS.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
    }

    private var appleWorkoutCard: some View {
        Button { showAppleWorkoutSheet = true } label: {
            HStack(spacing: DS.Space.md) {
                Image(systemName: "applewatch.radiowaves.left.and.right")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(DS.Color.zone2iOS)
                    .frame(width: 34, height: 34)
                    .background(DS.Color.zone2iOS.opacity(0.11))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("settings.apple_workout_title")
                        .font(DS.Typography.body)
                        .foregroundStyle(DS.Color.ink1)
                    Text(String(format: NSLocalizedString("settings.apple_workout_sub_fmt", comment: ""), store.settings.zone2RangeLabel))
                        .font(DS.Typography.subtext)
                        .foregroundStyle(DS.Color.ink3)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(.systemGray3))
            }
            .padding(DS.Space.lg)
            .background(DS.Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var alertOptionsCard: some View {
        VStack(spacing: 0) {
            chipRow("settings.workout_title", sub: "settings.workout_sub", chip: NSLocalizedString("workout.\(store.settings.selectedWorkoutKind.rawValue)", comment: "")) {
                store.updateSettings { $0.selectedWorkoutKind = $0.selectedWorkoutKind.nextWatchSelectable() }
            }
            Divider().overlay(DS.Color.hairline)

            chipRow("settings.haptic_title", sub: "settings.haptic_sub", chip: NSLocalizedString("haptic.\(store.settings.hapticStrength.rawValue)", comment: "")) {
                store.updateSettings { $0.hapticStrength = $0.hapticStrength.next() }
            }
            Divider().overlay(DS.Color.hairline)

            toggleRow("settings.voice_title", sub: "settings.voice_sub", isOn: Binding(
                get: { store.settings.voiceCuesEnabled },
                set: { val in store.updateSettings { $0.voiceCuesEnabled = val } }
            ))
            Divider().overlay(DS.Color.hairline)

            chipRow("settings.repeat_title", sub: "settings.repeat_sub", chip: repeatIntervalText) {
                store.updateSettings { $0.repeatInterval = $0.repeatInterval.next() }
            }
            Divider().overlay(DS.Color.hairline)

            toggleRow("settings.alert_only_title", sub: "settings.alert_only_sub", isOn: Binding(
                get: { store.settings.alertOnlyMode },
                set: { val in store.updateSettings { $0.alertOnlyMode = val } }
            ))
        }
        .padding(.horizontal, DS.Space.lg).padding(.vertical, 6)
        .background(DS.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
    }

    private var supportCard: some View {
        VStack(spacing: 0) {
            supportRow("support.review") { requestReview() }
            Divider().overlay(DS.Color.hairline)
            supportRow("support.feedback") { if let url = feedbackURL { openURL(url) } }
            Divider().overlay(DS.Color.hairline)
            supportRow("support.tip") { showTipSheet = true }
        }
        .padding(.horizontal, DS.Space.lg).padding(.vertical, 4)
        .background(DS.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
    }

    private func chipRow(_ title: LocalizedStringKey, sub: LocalizedStringKey, chip: String, action: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(DS.Typography.body)
                Text(sub).font(DS.Typography.subtext).foregroundStyle(DS.Color.ink3)
            }
            Spacer()
            Button(action: action) {
                Text(chip).font(.system(size: 14, weight: .bold).monospacedDigit()).foregroundStyle(DS.Color.ink1)
                    .padding(.horizontal, 14).frame(height: 34).background(DS.Color.canvas)
                    .clipShape(RoundedRectangle(cornerRadius: DS.Radius.chip, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 13)
    }

    private func toggleRow(_ title: LocalizedStringKey, sub: LocalizedStringKey, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(DS.Typography.body)
                Text(sub).font(DS.Typography.subtext).foregroundStyle(DS.Color.ink3)
            }
        }
        .tint(DS.Color.zone2iOS)
        .padding(.vertical, 11)
    }

    private func supportRow(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(DS.Typography.body).foregroundStyle(DS.Color.ink1)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(.systemGray3))
            }
            .padding(.vertical, 15).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var customSourceText: String {
        switch store.settings.ceilingSource {
        case .autoHealth: return ""
        case .manual: return NSLocalizedString("settings.source.manual", comment: "")
        case .agePreset: return NSLocalizedString("settings.source.age_\(store.settings.agePresetIndex ?? 1)", comment: "")
        }
    }

    private var repeatIntervalText: String {
        store.settings.repeatInterval == .off
            ? NSLocalizedString("common.off", comment: "")
            : String(format: NSLocalizedString("unit.sec_fmt", comment: ""), store.settings.repeatInterval.rawValue)
    }

    private var isKorean: Bool { Locale.current.language.languageCode?.identifier == "ko" }
    private var legalFootText: String {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.1"
        return NSLocalizedString("settings.legal_foot", comment: "").replacingOccurrences(of: "1.0.0", with: ver)
    }
    private var feedbackURL: URL? { URL(string: "https://song-hee-1.github.io/zonetwo/") }
    private var privacyPolicyURL: URL? { URL(string: "https://song-hee-1.github.io/zonetwo/privacy.html") }
}
