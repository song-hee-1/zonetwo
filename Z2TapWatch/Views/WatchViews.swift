import SwiftUI
import Z2Core

struct WatchReadyView: View {
    @EnvironmentObject private var store: WatchWorkoutStore

    var body: some View {
        ZStack {
            DS.Color.oled.ignoresSafeArea()

            Button { Task { await store.startRun() } } label: {
                Text("watch.start")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 102, height: 102)
                    .background(DS.Color.zone2iOS)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(DS.Color.zone2iOS.opacity(0.24), lineWidth: 10))
            }
            .buttonStyle(.plain)
        }
        .overlay(alignment: .topLeading) {
            HStack(spacing: 4) {
                Image(systemName: "heart.fill").font(.system(size: 10)).foregroundStyle(DS.Color.heartWatch)
                Text(String(format: NSLocalizedString("watch.limit_fmt", comment: ""), store.settings.ceilingBPM))
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.75))
            }
            .padding(.leading, 8).padding(.top, 2)
        }
        .overlay(alignment: .bottom) {
            if store.settings.alertOnlyMode {
                Text("watch.alert_only").font(.system(size: 11, weight: .semibold)).foregroundStyle(DS.Color.zone3).padding(.bottom, 6)
            }
        }
    }
}

struct WatchRunningPagerView: View {
    @State private var selectedPage = 1

    var body: some View {
        TabView(selection: $selectedPage) {
            WatchControlsView(onResume: { selectedPage = 1 }).tag(0)
            WatchLiveBPMView().tag(1)
        }
        .tabViewStyle(.page)
    }
}

struct WatchLiveBPMView: View {
    @EnvironmentObject private var store: WatchWorkoutStore
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @State private var isPulsing = false

    private var zone: HeartRateZone { store.currentZone }
    private var isOverLimit: Bool { zone.isAboveTargetCeiling }

    var body: some View {
        ZStack {
            DS.Color.oled.ignoresSafeArea()

            RadialGradient(
                colors: [accentColor.opacity(isLuminanceReduced ? 0.10 : glowOpacity), .clear],
                center: .center, startRadius: 8, endRadius: 110
            )
            .ignoresSafeArea()

            if isOverLimit && !isLuminanceReduced {
                ContainerRelativeShape()
                    .strokeBorder(rimColor.opacity(isPulsing ? 0.40 : 0.92), lineWidth: rimWidth)
                    .ignoresSafeArea()
            }

            Text(store.currentBPM > 0 ? "\(store.currentBPM)" : "--")
                .font(DS.Typography.watchBPM)
                .tracking(-2)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .overlay(alignment: .topLeading) {
            Circle()
                .fill(accentColor)
                .frame(width: zone.rawValue >= 4 ? 10 : 8, height: zone.rawValue >= 4 ? 10 : 8)
                .shadow(color: accentColor.opacity(0.8), radius: 6)
                .padding(.leading, 10).padding(.top, 6)
        }
        .overlay(alignment: .bottom) {
            HStack(spacing: 5) {
                if isOverLimit {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 14))
                }
                Text(zone.displayName).font(.system(size: 15, weight: .bold)).foregroundStyle(labelColor)
            }
            .lineLimit(1).padding(.bottom, 10)
        }
        .onChange(of: zone) { _, updated in updatePulse(for: updated) }
        .onAppear { updatePulse(for: zone) }
    }

    private func updatePulse(for z: HeartRateZone) {
        if z.rawValue >= 4 {
            withAnimation(.easeInOut(duration: z == .zone5 ? 0.45 : 0.7).repeatForever(autoreverses: true)) { isPulsing = true }
        } else {
            withAnimation(.default) { isPulsing = false }
        }
    }

    private var accentColor: Color { DS.Color.forZone(zone, isWatch: true) }
    private var rimColor: Color { zone == .zone3 ? DS.Color.zone3 : DS.Color.zone5 }

    private var glowOpacity: Double {
        switch zone {
        case .zone1, .zone2: return 0.22
        case .zone3:         return 0.28
        case .zone4:         return 0.48
        case .zone5:         return 0.68
        }
    }

    private var rimWidth: CGFloat {
        switch zone {
        case .zone3: return 2.5
        case .zone4: return 4.0
        case .zone5: return 5.0
        default:     return 0
        }
    }

    private var labelColor: Color {
        switch zone {
        case .zone1: return Color(hex: 0x93C5FD)
        case .zone2: return Color(hex: 0x6EE7B7)
        case .zone3: return Color(hex: 0xFCD34D)
        case .zone4: return Color(hex: 0xFCA5A5)
        case .zone5: return .white
        }
    }
}

struct WatchControlsView: View {
    @EnvironmentObject private var store: WatchWorkoutStore
    let onResume: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text(store.formattedElapsed)
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(.white.opacity(0.65))

            HStack(spacing: 12) {
                controlButton(
                    icon: store.isPaused ? "play.fill" : "pause.fill",
                    title: store.isPaused ? "watch.resume" : "watch.pause",
                    tint: Color(hex: 0xFCD34D), bg: DS.Color.zone3.opacity(0.22)
                ) {
                    store.togglePause()
                    if !store.isPaused { onResume() }
                }

                controlButton(icon: "stop.fill", title: "watch.end", tint: Color(hex: 0xFCA5A5), bg: DS.Color.zone5.opacity(0.24)) {
                    store.endRun()
                }
            }
            .padding(.horizontal, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DS.Color.oled.ignoresSafeArea())
    }

    private func controlButton(icon: String, title: LocalizedStringKey, tint: Color, bg: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 18, weight: .bold))
                Text(title).font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
            .background(bg).clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}
