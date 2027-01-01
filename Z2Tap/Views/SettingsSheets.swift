import SwiftUI
import StoreKit
import WorkoutKit
import Z2Core

struct AgeCeilingSheet: View {
    let onSelect: (ZoneCalculator.AgePreset) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            SheetHeader(titleKey: "age.sheet.title") { dismiss() }
            Text("age.sheet.desc").font(.system(size: 15)).foregroundStyle(DS.Color.ink2)

            VStack(spacing: 0) {
                ForEach(ZoneCalculator.agePresets) { preset in
                    Button {
                        onSelect(preset)
                        dismiss()
                    } label: {
                        HStack {
                            Text(NSLocalizedString("age.group.\(preset.id)", comment: "")).font(.system(size: 15.5, weight: .bold)).foregroundStyle(DS.Color.ink1)
                            Spacer()
                            Text(String(format: NSLocalizedString("age.bpm_fmt", comment: ""), preset.ceilingBPM))
                                .font(.system(size: 15, weight: .bold).monospacedDigit()).foregroundStyle(DS.Color.zone2iOS)
                            Text("common.apply").font(.system(size: 13.5, weight: .semibold)).foregroundStyle(DS.Color.ink3).padding(.leading, 8)
                        }
                        .padding(.vertical, 14).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if preset.id != ZoneCalculator.agePresets.last?.id { Divider().overlay(DS.Color.hairline) }
                }
            }
            .padding(.horizontal, DS.Space.md).background(DS.Color.canvas)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            Text("age.sheet.note").font(.system(size: 13)).foregroundStyle(DS.Color.ink3)
            Spacer()
        }
        .padding(DS.Space.xl)
    }
}

struct TipJarSheet: View {
    @ObservedObject var tipJar: TipJarService
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            SheetHeader(titleKey: "tip.title") { dismiss() }
            Text("tip.desc").font(.system(size: 15)).foregroundStyle(DS.Color.ink2)

            VStack(spacing: 10) {
                if tipJar.products.isEmpty {
                    if tipJar.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 36)
                    } else {
                        Button { Task { await tipJar.loadProducts() } } label: {
                            VStack(spacing: 10) {
                                placeholderRow("tip.item.espresso", price: "tip.price.espresso")
                                placeholderRow("tip.item.latte", price: "tip.price.latte")
                                placeholderRow("tip.item.treat", price: "tip.price.treat")
                            }
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    ForEach(tipJar.products, id: \.id) { product in
                        Button { Task { await tipJar.purchase(product) } } label: {
                            HStack {
                                Text(product.displayName).font(.system(size: 16, weight: .bold)).foregroundStyle(DS.Color.ink1)
                                Spacer()
                                Text(product.displayPrice).font(.system(size: 16, weight: .heavy).monospacedDigit()).foregroundStyle(DS.Color.zone2iOS)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 16)
                            .background(DS.Color.canvas).clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(tipJar.isPurchasing)
                    }
                }
            }

            if let name = tipJar.lastPurchasedName {
                Text(String(format: NSLocalizedString("tip.thanks_fmt", comment: ""), name))
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(DS.Color.zone2iOS)
                    .frame(maxWidth: .infinity)
            }
            Spacer()
        }
        .padding(DS.Space.xl)
        .onAppear { tipJar.clearThankYou() }
        .task {
            if tipJar.products.isEmpty {
                await tipJar.loadProducts()
            }
        }
    }

    private func placeholderRow(_ title: LocalizedStringKey, price: LocalizedStringKey) -> some View {
        HStack {
            Text(title).font(.system(size: 16, weight: .bold)).foregroundStyle(DS.Color.ink1)
            Spacer()
            Text(price).font(.system(size: 16, weight: .heavy).monospacedDigit()).foregroundStyle(DS.Color.zone2iOS)
        }
        .padding(.horizontal, 16).padding(.vertical, 16)
        .background(DS.Color.canvas).clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
    }
}

struct AppleWorkoutExportSheet: View {
    let range: ClosedRange<Int>
    let rangeLabel: String
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPlan: WorkoutPlan?
    @State private var showPreview = false

    private var supportedKinds: [WorkoutKind] {
        let list = AppleWorkoutBridge.supportedKindsWithHRAlert(range: range)
        return list.isEmpty ? [.running, .walking, .cycling] : list
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            SheetHeader(titleKey: "workoutkit.title") { dismiss() }
            Text(String(format: NSLocalizedString("workoutkit.desc_fmt", comment: ""), rangeLabel))
                .font(.system(size: 15))
                .foregroundStyle(DS.Color.ink2)

            VStack(spacing: 0) {
                ForEach(supportedKinds) { kind in
                    Button {
                        if let plan = AppleWorkoutBridge.makePlan(kind: kind, range: range) {
                            selectedPlan = plan
                            showPreview = true
                        }
                    } label: {
                        HStack(spacing: DS.Space.sm) {
                            Image(systemName: kind.sfSymbol)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(DS.Color.zone2iOS)
                                .frame(width: 24)
                            Text(NSLocalizedString("workout.\(kind.rawValue)", comment: ""))
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(DS.Color.ink1)
                            Spacer()
                            Text("\(rangeLabel) BPM")
                                .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(DS.Color.ink3)
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(DS.Color.zone2iOS)
                                .padding(.leading, 4)
                        }
                        .padding(.vertical, 14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if kind != supportedKinds.last { Divider().overlay(DS.Color.hairline) }
                }
            }
            .padding(.horizontal, DS.Space.md)
            .background(DS.Color.canvas)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            Text("workoutkit.strength_note")
                .font(.system(size: 13))
                .foregroundStyle(DS.Color.ink3)
            Spacer()
        }
        .padding(DS.Space.xl)
        .workoutPreview(
            selectedPlan ?? AppleWorkoutBridge.fallbackPlan(range: range),
            isPresented: $showPreview
        )
    }
}
