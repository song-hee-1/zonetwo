import SwiftUI
import Z2Core

struct ZoneStackedBar: View {
    let summary: WorkoutZoneSummary
    let height: CGFloat

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: height > 6 ? 2 : 1.5) {
                ForEach(HeartRateZone.allCases) { zone in
                    let pct = summary.percentage(for: zone)
                    if pct > 0 {
                        RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                            .fill(DS.Color.forZone(zone))
                            .frame(width: max(3, geo.size.width * CGFloat(pct) / 100.0))
                    }
                }
            }
        }
        .frame(height: height)
    }
}

struct HeroStepperControl: View {
    let valueText: String
    let unitKey: LocalizedStringKey
    let onDecrement: () -> Void
    let onIncrement: () -> Void

    var body: some View {
        HStack {
            circleButton("minus", action: onDecrement)
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(valueText).font(DS.Typography.stepperHero).foregroundStyle(DS.Color.ink1)
                Text(unitKey).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(DS.Color.ink3)
            }
            Spacer()
            circleButton("plus", action: onIncrement)
        }
        .padding(.vertical, 6)
    }

    private func circleButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DS.Color.ink1)
                .frame(width: 34, height: 34)
                .background(DS.Color.canvas)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

struct SheetHeader: View {
    let titleKey: LocalizedStringKey
    var muted: Bool = false
    let onClose: () -> Void

    var body: some View {
        HStack {
            Text(titleKey)
                .font(muted ? .system(size: 15, weight: .bold) : DS.Typography.sheetTitle)
                .foregroundStyle(muted ? DS.Color.ink2 : DS.Color.ink1)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(Color(.systemGray3))
            }
            .buttonStyle(.plain)
        }
    }
}
