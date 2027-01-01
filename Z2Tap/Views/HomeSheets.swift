import SwiftUI
import Z2Core

struct ZoneGuideSheet: View {
    let ceilingBPM: Int
    let restingHR: Double
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            SheetHeader(titleKey: "guide.title") { dismiss() }
            Text("guide.desc").font(.system(size: 15)).foregroundStyle(DS.Color.ink2)

            VStack(spacing: 8) {
                ForEach(HeartRateZone.allCases) { zone in
                    let isTarget = zone == .zone2
                    let bpmLabel = ZoneCalculator.bpmRangeLabel(for: zone, ceilingBPM: ceilingBPM, restingHR: restingHR)
                    HStack {
                        HStack(spacing: DS.Space.sm) {
                            Capsule().fill(DS.Color.forZone(zone)).frame(width: 6, height: 18)
                            Text(zone.displayName).font(.system(size: 15, weight: isTarget ? .bold : .medium))
                            Text("\(bpmLabel) BPM")
                                .font(.system(size: 13.5, weight: isTarget ? .bold : .medium).monospacedDigit())
                                .foregroundStyle(isTarget ? DS.Color.zone2iOS : DS.Color.ink3)
                        }
                        Spacer()
                        Text(NSLocalizedString("guide.zone\(zone.rawValue)", comment: ""))
                            .font(.system(size: 13.5, weight: isTarget ? .bold : .regular))
                            .foregroundStyle(isTarget ? DS.Color.ink1 : DS.Color.ink2)
                    }
                    .padding(.horizontal, DS.Space.md).padding(.vertical, 12)
                    .background(isTarget ? DS.Color.zone2iOS.opacity(0.11) : DS.Color.canvas)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            Spacer()
        }
        .padding(DS.Space.xl)
    }
}

struct WeeklyGoalSheet: View {
    @Binding var goalMinutes: Int
    @Environment(\.dismiss) private var dismiss
    private let presets = [90, 120, 150, 180]

    var body: some View {
        VStack(spacing: DS.Space.lg) {
            SheetHeader(titleKey: "goal.title", muted: true) { dismiss() }

            HeroStepperControl(
                valueText: "\(goalMinutes)",
                unitKey: "unit.min",
                onDecrement: { goalMinutes = Z2Settings.clampWeeklyGoal(goalMinutes - 10) },
                onIncrement: { goalMinutes = Z2Settings.clampWeeklyGoal(goalMinutes + 10) }
            )

            HStack(spacing: DS.Space.xs) {
                ForEach(presets, id: \.self) { preset in
                    let active = goalMinutes == preset
                    Button { goalMinutes = preset } label: {
                        Text(String(format: NSLocalizedString("goal.preset_fmt", comment: ""), preset))
                            .font(.system(size: 14.5, weight: active ? .bold : .semibold).monospacedDigit())
                            .foregroundStyle(active ? DS.Color.ink1 : DS.Color.ink3)
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(active ? DS.Color.surface : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(DS.Space.xs).background(DS.Color.canvas)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous))

            Button { dismiss() } label: {
                Text("common.done").font(DS.Typography.body).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).frame(height: 50)
                    .background(DS.Color.ink1)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(DS.Space.xl)
    }
}

struct RunDetailSheet: View {
    let summary: WorkoutZoneSummary
    let ceilingBPM: Int
    let restingHR: Double
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            HStack {
                Text(formattedTitle).font(DS.Typography.sheetTitle)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 26)).foregroundStyle(Color(.systemGray3))
                }
                .buttonStyle(.plain)
            }

            Text(formattedSubtitle)
                .font(DS.Typography.caption).foregroundStyle(DS.Color.ink3)

            ZoneStackedBar(summary: summary, height: 14)

            VStack(spacing: 0) {
                ForEach(HeartRateZone.allCases) { zone in
                    let isTarget = zone == .zone2
                    let bpmLabel = ZoneCalculator.bpmRangeLabel(for: zone, ceilingBPM: ceilingBPM, restingHR: restingHR)
                    HStack {
                        HStack(spacing: DS.Space.sm) {
                            Circle().fill(DS.Color.forZone(zone)).frame(width: 8, height: 8)
                            Text(zone.displayName).font(.system(size: 15, weight: isTarget ? .bold : .medium)).foregroundStyle(isTarget ? DS.Color.ink1 : DS.Color.ink2)
                            Text(bpmLabel).font(.system(size: 13).monospacedDigit()).foregroundStyle(isTarget ? DS.Color.zone2iOS : DS.Color.ink3)
                        }
                        Spacer()
                        Text("\(formatMMSS(summary.seconds(for: zone))) · \(summary.percentage(for: zone))%")
                            .font(.system(size: 14.5, weight: isTarget ? .heavy : .semibold).monospacedDigit())
                            .foregroundStyle(isTarget ? DS.Color.zone2iOS : DS.Color.ink2)
                    }
                    .padding(.vertical, 12)
                    if zone != .zone5 { Divider().overlay(DS.Color.hairline) }
                }
            }
            .padding(.horizontal, DS.Space.md).background(DS.Color.canvas)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack {
                Text(String(format: NSLocalizedString("run.outside_fmt", comment: ""), summary.outsideZone2Percent))
                    .font(.system(size: 14)).foregroundStyle(DS.Color.ink2)
                Spacer()
                Text(String(format: NSLocalizedString("run.max_fmt", comment: ""), Int(summary.maxBPM.rounded())))
                    .font(.system(size: 14, weight: .bold).monospacedDigit()).foregroundStyle(DS.Color.ink1)
            }
            .padding(.horizontal, DS.Space.md).padding(.vertical, 13)
            .background(DS.Color.canvas).clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))

            Spacer()
        }
        .padding(DS.Space.xl)
    }

    private var formattedTitle: String {
        let day = Calendar.current.isDateInToday(summary.startDate)
            ? NSLocalizedString("date.today", comment: "")
            : DateFormatter.localizedString(from: summary.startDate, dateStyle: .short, timeStyle: .none)
        if summary.workoutKind.usesDistance && summary.distanceMeters >= 100 {
            let usesMetric = Locale.current.measurementSystem == .metric
            let distValue = Measurement(value: summary.distanceMeters, unit: UnitLength.meters).converted(to: usesMetric ? .kilometers : .miles).value
            let dist = String(format: usesMetric ? "%.1f km" : "%.1f mi", distValue)
            return "\(day) · \(dist)"
        }
        let kindName = NSLocalizedString("workout.\(summary.workoutKind.rawValue)", comment: "")
        return "\(day) · \(kindName)"
    }

    private var formattedSubtitle: String {
        let mins = max(1, Int((summary.durationSeconds / 60.0).rounded()))
        let avg = Int(summary.averageBPM.rounded())
        let kcal = Int(summary.activeCalories.rounded())
        if kcal > 0 {
            return String(format: NSLocalizedString("run.sub_kcal_fmt", comment: ""), mins, kcal, avg)
        }
        return String(format: NSLocalizedString("run.sub_fmt", comment: ""), mins, avg)
    }

    private func formatMMSS(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
