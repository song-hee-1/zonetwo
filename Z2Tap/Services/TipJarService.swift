import Foundation
import StoreKit

/// StoreKit 2 Consumable Tip Jar (100% App Store Guideline 3.1.1 compliant).
@MainActor
final class TipJarService: ObservableObject {
    enum ProductID: String, CaseIterable {
        case espresso = "com.z2tap.tip.small"
        case latte    = "com.z2tap.tip.medium"
        case treat    = "com.z2tap.tip.large"
    }

    @Published private(set) var products: [Product] = []
    @Published private(set) var lastPurchasedName: String?
    @Published private(set) var isPurchasing = false

    func loadProducts() async {
        do {
            products = try await Product.products(for: ProductID.allCases.map(\.rawValue)).sorted { $0.price < $1.price }
        } catch {}
    }

    func clearThankYou() { lastPurchasedName = nil }

    func purchase(_ product: Product) async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            if case .success(let verification) = result,
               case .verified(let transaction) = verification {
                await transaction.finish()
                lastPurchasedName = product.displayName
            }
        } catch {}
    }
}
