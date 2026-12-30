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
    @Published private(set) var isLoading = false

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task.detached(priority: .background) { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    let pid = transaction.productID
                    await MainActor.run { [weak self] in
                        if let name = self?.products.first(where: { $0.id == pid })?.displayName {
                            self?.lastPurchasedName = name
                        }
                    }
                }
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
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
