import Foundation
import HealthKit

// MARK: - Body composition history and lab records from Apple Health

struct BodyPoint: Identifiable, Equatable {
    let date: Date
    let value: Double
    var id: Date { date }
}

enum BodyMetric: String, CaseIterable, Identifiable {
    case weight = "Weight"
    case bodyFat = "Body fat"
    case leanMass = "Lean mass"

    var id: String { rawValue }
    var unitLabel: String { self == .bodyFat ? "%" : "lb" }

    /// A drop in body fat is the improvement; for lean mass it is a rise.
    var lowerIsBetter: Bool? {
        switch self {
        case .bodyFat: return true
        case .leanMass: return false
        case .weight: return nil
        }
    }

    fileprivate var identifier: HKQuantityTypeIdentifier {
        switch self {
        case .weight: return .bodyMass
        case .bodyFat: return .bodyFatPercentage
        case .leanMass: return .leanBodyMass
        }
    }

    fileprivate var unit: HKUnit { self == .bodyFat ? .percent() : .pound() }
    /// Body fat is stored as a fraction (0.18) and shown as a percentage (18).
    fileprivate var scale: Double { self == .bodyFat ? 100 : 1 }
}

enum LabImportError: LocalizedError {
    case notSupported

    var errorDescription: String? {
        "Health Records aren't available on this device or in this region."
    }
}

extension HealthKitManager {
    /// Asks to read weight, body fat and lean mass. iOS only shows its sheet for
    /// types it hasn't asked about before.
    func requestBodyCompositionAccess() async {
        guard isHealthKitAvailable else { return }
        let types = Set(BodyMetric.allCases.compactMap { HKObjectType.quantityType(forIdentifier: $0.identifier) })
        try? await healthStore.requestAuthorization(toShare: [], read: types)
    }

    /// Every reading of one measure since `start`, oldest first, one per day
    /// (the day's last reading).
    func fetchBodyHistory(_ metric: BodyMetric, since start: Date) async -> [BodyPoint] {
        guard isHealthKitAvailable,
              let type = HKQuantityType.quantityType(forIdentifier: metric.identifier) else { return [] }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: nil)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        let samples: [HKQuantitySample] = await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate,
                                      limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKQuantitySample]) ?? [])
            }
            healthStore.execute(query)
        }

        var byDay: [Date: BodyPoint] = [:]
        for sample in samples {
            let day = Calendar.current.startOfDay(for: sample.startDate)
            byDay[day] = BodyPoint(date: sample.startDate,
                                   value: sample.quantity.doubleValue(for: metric.unit) * metric.scale)
        }
        return byDay.values.sorted { $0.date < $1.date }
    }

    var supportsHealthRecords: Bool {
        isHealthKitAvailable && healthStore.supportsHealthRecords()
    }

    /// Asks for access to lab results in Health Records and returns every one
    /// that carries a number.
    func fetchLabRecords() async throws -> [LabResult] {
        guard supportsHealthRecords,
              let type = HKObjectType.clinicalType(forIdentifier: .labResultRecord) else {
            throw LabImportError.notSupported
        }
        try await healthStore.requestAuthorization(toShare: [], read: [type])

        let records: [HKClinicalRecord] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: nil,
                                      limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: (samples as? [HKClinicalRecord]) ?? [])
                }
            }
            healthStore.execute(query)
        }

        return records.flatMap { record -> [LabResult] in
            guard let data = record.fhirResource?.data else { return [] }
            return FHIRLabParser.results(fromObservation: data, fallbackDate: record.startDate)
        }
    }
}
