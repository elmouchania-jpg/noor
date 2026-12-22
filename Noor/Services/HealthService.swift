import Foundation
import Combine
import HealthKit

@MainActor
final class HealthService: ObservableObject {
    @Published var steps: Int = 0
    @Published var isAuthorized = false
    @Published var isAvailable = HKHealthStore.isHealthDataAvailable()
    @Published var errorMessage: String?

    private let store = HKHealthStore()
    private let authorizedKey = "noor.health.authorized"

    init() {
        isAuthorized = UserDefaults.standard.bool(forKey: authorizedKey)
    }

    func requestAccessAndRefresh() async {
        guard HKHealthStore.isHealthDataAvailable() else {
            isAvailable = false
            return
        }
        guard let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else { return }

        do {
            try await store.requestAuthorization(toShare: [], read: [stepType])
            isAuthorized = true
            UserDefaults.standard.set(true, forKey: authorizedKey)
            errorMessage = nil
            await refreshSteps()
        } catch {
            errorMessage = "Geen toegang tot Apple Health."
        }
    }

    func refreshSteps() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        guard let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else { return }

        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)

        let value: Int = await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, statistics, _ in
                let sum = statistics?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
                continuation.resume(returning: Int(sum))
            }
            store.execute(query)
        }
        steps = value
    }
}
