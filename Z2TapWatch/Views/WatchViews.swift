import SwiftUI
import Z2Core

struct WatchReadyView: View {
    @EnvironmentObject private var store: WatchWorkoutStore

    var body: some View {
        GeometryReader { geo in
            let buttonSize = min(92, max(72, min(geo.size.width * 0.47, geo.size.height * 0.43)))
            let haloWidth: CGFloat = buttonSize < 80 ? 6 : 7

            VStack(spacing: 0) {
                // Top bar (optically centered on the same vertical axis as Start & workout bar)
                HStack(spacing: 4) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(DS.Color.heartWatch)
                    Text(store.settings.zone2RangeLabel)
                        .font(DS.Typography.watchMeta)
                        .foregroundStyle(.white.opacity(0.82))
                    if store.settings.alertOnlyMode {
                        Image(systemName: "bell.badge.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(DS.Color.zone3)
                            .padding(.leading, 2)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 24)

                Spacer(minLength: 8)

                Button { Task { await store.startRun() } } label: {
                    Text("watch.start")
                        .font(.system(size: buttonSize < 80 ? 16 : 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: buttonSize, height: buttonSize)
                        .background(DS.Color.zone2iOS)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(DS.Color.zone2iOS.opacity(0.24), lineWidth: haloWidth))
                }
                .buttonStyle(.plain)

                Spacer(minLength: 8)

                // Uniform Apple figure.* family workout selector with equal optical bounding boxes
                HStack(spacing: 0) {
                    ForEach(WorkoutKind.watchSelectable) { kind in
                        let selected = store.settings.selectedWorkoutKind == kind
                        Button { store.selectWorkoutKind(kind) } label: {
                            VStack(spacing: 4) {
                                Image(systemName: kind.sfSymbol)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 15)
                                    .foregroundStyle(.white.opacity(selected ? 0.96 : 0.30))
                                Circle()
                                    .fill(selected ? DS.Color.zone2Watch : Color.clear)
                                    .frame(width: 4, height: 4)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 26)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(NSLocalizedString("watch.workout.\(kind.rawValue)", comment: ""))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 2)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(DS.Color.oled.ignoresSafeArea())
    }
}

struct WatchRunningPagerView: View {
    @State private var selectedPage: Int

    init(initialPage: Int = 1) {
        _selectedPage = State(initialValue: initialPage)
    }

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

            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(accentColor)
                            .frame(width: zone.rawValue >= 4 ? 8 : 7, height: zone.rawValue >= 4 ? 8 : 7)
                            .shadow(color: accentColor.opacity(0.8), radius: 4)
                        Text(store.formattedElapsed)
                            .font(DS.Typography.watchMeta)
                            .foregroundStyle(.white.opacity(isLuminanceReduced ? 0.5 : 0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 4)
                    Text("\(store.activeCalories) kcal")
                        .font(DS.Typography.watchMeta)
                        .foregroundStyle(.white.opacity(isLuminanceReduced ? 0.45 : 0.70))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 8)
                .padding(.top, 2)

                Spacer(minLength: 4)

                Text(store.currentBPM > 0 ? "\(store.currentBPM)" : "--")
                    .font(DS.Typography.watchBPM)
                    .tracking(-2)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .padding(.horizontal, 6)

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    if isOverLimit {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .symbolRenderingMode(.multicolor)
                            .font(.system(size: 12))
                    }
                    Text("\(zone.displayName) · \(store.settings.zone2RangeLabel)")
                        .font(DS.Typography.watchLabel)
                        .foregroundStyle(labelColor)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 8)
                .padding(.bottom, 6)
            }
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
            HStack(spacing: 5) {
                Image(systemName: store.settings.selectedWorkoutKind.sfSymbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
                Text("\(store.formattedElapsed) · \(store.activeCalories) kcal")
                    .font(DS.Typography.watchMeta)
                    .foregroundStyle(.white.opacity(0.68))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)

            HStack(spacing: 10) {
                controlButton(
                    icon: store.isPaused ? "play.fill" : "pause.fill",
                    title: store.isPaused ? "watch.resume" : "watch.pause",
                    tint: Color(hex: 0xFCD34D),
                    bg: DS.Color.zone3.opacity(0.24)
                ) {
                    store.togglePause()
                    if !store.isPaused { onResume() }
                }

                controlButton(
                    icon: "stop.fill",
                    title: "watch.end",
                    tint: Color(hex: 0xFCA5A5),
                    bg: DS.Color.zone5.opacity(0.26)
                ) {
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
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(bg)
                    .clipShape(RoundedRectangle(cornerRadius: DS.Radius.watchTile, style: .continuous))

                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
        }
        .buttonStyle(.plain)
    }
}
