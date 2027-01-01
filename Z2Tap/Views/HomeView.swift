import SwiftUI
import Z2Core

struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var period: AggregationPeriod = .week
    @State private var showZoneGuide = false
    @State private var showGoalSheet = false
    @State private var selectedRun: WorkoutZoneSummary?

    var body: some View {
        let stats = store.periodStats(for: period)
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.md) {
                Text(periodTitle)
                    .font(DS.Typography.pageTitle)
                    .tracking(-0.8)
                    .foregroundStyle(DS.Color.ink1)
                    .padding(.top, DS.Space.sm)

                Picker("", selection: $period) {
                    Text("period.week").tag(AggregationPeriod.week)
                    Text("period.month").tag(AggregationPeriod.month)
                    Text("period.all").tag(AggregationPeriod.all)
                }
                .pickerStyle(.segmented)

                summaryCard(stats)
                recentWorkoutsCard
            }
            .padding(.horizontal, DS.Space.lg)
            .padding(.bottom, DS.Space.xxl)
        }
        .background(DS.Color.canvas.ignoresSafeArea())
        .refreshable { await store.refreshWorkouts() }
        .sheet(isPresented: $showZoneGuide) {
            ZoneGuideSheet(ceilingBPM: store.settings.ceilingBPM, restingHR: store.settings.restingHR)
                .presentationDetents([.medium])
                .presentationCornerRadius(DS.Radius.sheet)
        }
        .sheet(isPresented: $showGoalSheet) {
            WeeklyGoalSheet(goalMinutes: Binding(
                get: { store.settings.weeklyGoalMinutes },
                set: { mins in store.updateSettings { $0.weeklyGoalMinutes = mins } }
            ))
            .presentationDetents([.height(340)])
            .presentationCornerRadius(DS.Radius.sheet)
        }
        .sheet(item: $selectedRun) { run in
            RunDetailSheet(
                summary: run,
                ceilingBPM: store.settings.ceilingBPM,
                restingHR: store.settings.restingHR
            )
            .presentationDetents([.medium])
            .presentationCornerRadius(DS.Radius.sheet)
        }
    }

    private func summaryCard(_ stats: PeriodStats) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            HStack {
                Text("home.zone2_total").font(DS.Typography.caption).foregroundStyle(DS.Color.ink3)
                Spacer()
                Button { showZoneGuide = true } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(DS.Color.heartLight)
                        Text("\(store.settings.zone2RangeLabel) BPM")
                            .font(.system(size: 13, weight: .bold).monospacedDigit())
                            .foregroundStyle(DS.Color.zone2iOS)
                        Image(systemName: "info.circle")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(DS.Color.ink3)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(DS.Color.zone2iOS.opacity(0.10))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            heroMetric(minutes: stats.totalZone2Minutes)
            periodChart(stats.buckets)
            Divider().overlay(DS.Color.hairline)
            summaryFooter(stats)
        }
        .padding(DS.Space.lg)
        .background(DS.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
    }

    @ViewBuilder
    private func heroMetric(minutes: Int) -> some View {
        if period == .all && minutes >= 60 {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(minutes / 60)").font(DS.Typography.iosHero).foregroundStyle(DS.Color.ink1)
                Text("unit.hour").font(.system(size: 18, weight: .semibold)).foregroundStyle(DS.Color.ink2)
                Text("\(minutes % 60)").font(DS.Typography.iosHero).foregroundStyle(DS.Color.ink1).padding(.leading, 4)
                Text("unit.min").font(.system(size: 18, weight: .semibold)).foregroundStyle(DS.Color.ink2)
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(minutes)").font(DS.Typography.iosHero).foregroundStyle(DS.Color.ink1)
                Text("unit.min").font(.system(size: 18, weight: .semibold)).foregroundStyle(DS.Color.ink2)
            }
        }
    }

    private func periodChart(_ buckets: [PeriodStats.Bucket]) -> some View {
        let peak = max(1, buckets.map(\.zone2Minutes).max() ?? 1)
        return HStack(alignment: .bottom, spacing: DS.Space.sm) {
            ForEach(buckets) { b in
                VStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(b.zone2Minutes > 0 ? DS.Color.zone2iOS : Color(.systemGray5))
                        .frame(maxWidth: 28)
                        .frame(height: b.zone2Minutes > 0 ? max(16, CGFloat(b.zone2Minutes) / CGFloat(peak) * 80) : 10)
                    Text(b.label)
                        .font(.system(size: 13, weight: b.isCurrent ? .heavy : .semibold))
                        .foregroundStyle(b.isCurrent ? DS.Color.ink1 : DS.Color.ink3)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 108, alignment: .bottom)
    }

    @ViewBuilder
    private func summaryFooter(_ stats: PeriodStats) -> some View {
        if period == .week {
            HStack {
                Button { showGoalSheet = true } label: {
                    HStack(spacing: 4) {
                        Text(String(format: NSLocalizedString("home.weekly_goal_fmt", comment: ""), store.settings.weeklyGoalMinutes))
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DS.Color.ink3)
                }
                .buttonStyle(.plain)

                Spacer()

                let rem = store.settings.weeklyGoalMinutes - stats.totalZone2Minutes
                Text(rem > 0
                     ? String(format: NSLocalizedString("home.goal_remaining_fmt", comment: ""), rem)
                     : NSLocalizedString("home.goal_reached", comment: ""))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(DS.Color.ink1)
            }
        } else {
            HStack {
                Text(String(format: NSLocalizedString("home.runs_count_fmt", comment: ""), stats.runCount))
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(DS.Color.ink3)
                Spacer()
                Text(String(format: NSLocalizedString("home.avg_ratio_fmt", comment: ""), stats.averageZone2Percent))
                    .font(.system(size: 14, weight: .bold)).foregroundStyle(DS.Color.ink1)
            }
        }
    }

    private var recentWorkoutsCard: some View {
        let runs = Array(store.summaries.prefix(12))
        return VStack(alignment: .leading, spacing: DS.Space.sm) {
            HStack {
                Text("home.recent_runs").font(DS.Typography.caption).foregroundStyle(DS.Color.ink3)
                Spacer()
                Text("home.zone2_ratio").font(DS.Typography.caption).foregroundStyle(DS.Color.ink3)
            }
            .padding(.bottom, 4)

            if runs.isEmpty {
                Text("home.empty_runs")
                    .font(.system(size: 15)).foregroundStyle(DS.Color.ink3)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding(.vertical, 28)
            } else {
                ForEach(Array(runs.enumerated()), id: \.element.id) { idx, run in
                    Button { selectedRun = run } label: {
                        VStack(spacing: 9) {
                            HStack(alignment: .center) {
                                HStack(alignment: .center, spacing: 8) {
                                    Image(systemName: run.workoutKind.sfSymbol)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(DS.Color.ink3)
                                        .frame(width: 20)
                                    Text(formatWorkoutPrimary(run))
                                        .font(.system(size: 16.5, weight: .bold).monospacedDigit()).foregroundStyle(DS.Color.ink1)
                                    Text(formatShortDay(run.startDate))
                                        .font(.system(size: 13.5, weight: .medium)).foregroundStyle(DS.Color.ink3)
                                }
                                Spacer()
                                HStack(spacing: 5) {
                                    Text("\(run.zone2RatioPercent)%")
                                        .font(.system(size: 17, weight: .bold).monospacedDigit())
                                        .foregroundStyle(run.zone2RatioPercent >= 80 ? DS.Color.zone2iOS : DS.Color.ink2)
                                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(.systemGray3))
                                }
                            }
                            ZoneStackedBar(summary: run, height: 6)
                        }
                        .padding(.vertical, 10).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if idx < runs.count - 1 { Divider().overlay(DS.Color.hairline) }
                }
            }
        }
        .padding(DS.Space.lg)
        .background(DS.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
    }

    private var periodTitle: String {
        switch period {
        case .week: return NSLocalizedString("home.title.week", comment: "")
        case .month:
            let fmt = DateFormatter()
            fmt.dateFormat = Locale.current.language.languageCode?.identifier == "ko" ? "M월" : "MMMM"
            return fmt.string(from: Date())
        case .all: return NSLocalizedString("home.title.all", comment: "")
        }
    }

    private func formatWorkoutPrimary(_ summary: WorkoutZoneSummary) -> String {
        if summary.workoutKind.usesDistance && summary.distanceMeters >= 100 {
            let usesMetric = Locale.current.measurementSystem == .metric
            let value = Measurement(value: summary.distanceMeters, unit: UnitLength.meters).converted(to: usesMetric ? .kilometers : .miles).value
            return String(format: usesMetric ? "%.1f km" : "%.1f mi", value)
        }
        let kindName = NSLocalizedString("workout.\(summary.workoutKind.rawValue)", comment: "")
        let mins = max(1, Int((summary.durationSeconds / 60.0).rounded()))
        let unit = NSLocalizedString("unit.min", comment: "")
        return "\(kindName) · \(mins)\(unit)"
    }

    private func formatShortDay(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return NSLocalizedString("date.today", comment: "") }
        let fmt = DateFormatter()
        fmt.dateFormat = Locale.current.language.languageCode?.identifier == "ko" ? "EEEE" : "EEE"
        return fmt.string(from: date)
    }
}
