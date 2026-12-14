import Foundation
import Combine

// MARK: - Lab results (every result is kept, so trends can be shown)

enum LabSource: String, Codable {
    case manual = "Entered by hand"
    case healthRecords = "Apple Health Records"
}

struct LabResult: Codable, Identifiable, Equatable {
    var id = UUID()
    /// Groups results of the same test: a catalog key, or the lab's own name in lower case.
    var key: String
    var name: String
    var value: Double
    var unit: String
    var date: Date
    var source: LabSource
    /// The reporting lab's own reference range, when it gave one.
    var referenceLow: Double?
    var referenceHigh: Double?
    /// Record id from Health Records, used to avoid importing the same result twice.
    var externalId: String?
}

enum LabFlag {
    case inRange, low, high, unknown
}

// MARK: - Catalog of common tests

struct LabTest: Identifiable, Hashable {
    let key: String
    let name: String
    let unit: String
    /// Typical adult male range. A reporting lab's own range takes priority.
    let low: Double?
    let high: Double?
    /// LOINC codes that identify this test in a health record.
    let loinc: [String]
    /// Words that identify it by name when no code matches. All words in one entry must appear.
    let keywords: [[String]]
    /// Raw value of the matching `BloodMarker`, for the tests the training guidance understands.
    let markerName: String?

    var id: String { key }

    var rangeText: String? {
        switch (low, high) {
        case let (low?, high?): return "\(LabFormat.number(low))–\(LabFormat.number(high)) \(unit)"
        case let (nil, high?): return "under \(LabFormat.number(high)) \(unit)"
        case let (low?, nil): return "over \(LabFormat.number(low)) \(unit)"
        default: return nil
        }
    }
}

enum LabFormat {
    static func number(_ value: Double) -> String {
        if value == value.rounded() && abs(value) < 100_000 { return String(Int(value)) }
        return String(format: abs(value) < 10 ? "%.2f" : "%.1f", value)
            .replacingOccurrences(of: #"0+$"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\.$"#, with: "", options: .regularExpression)
    }
}

enum LabCatalog {
    static let all: [LabTest] = [
        LabTest(key: "total_cholesterol", name: "Total cholesterol", unit: "mg/dL", low: nil, high: 200,
                loinc: ["2093-3"], keywords: [["cholesterol", "total"]], markerName: nil),
        LabTest(key: "ldl", name: "LDL cholesterol", unit: "mg/dL", low: nil, high: 100,
                loinc: ["13457-7", "18262-6", "2089-1"], keywords: [["ldl"]], markerName: nil),
        LabTest(key: "hdl", name: "HDL cholesterol", unit: "mg/dL", low: 40, high: nil,
                loinc: ["2085-9"], keywords: [["hdl"]], markerName: nil),
        LabTest(key: "triglycerides", name: "Triglycerides", unit: "mg/dL", low: nil, high: 150,
                loinc: ["2571-8"], keywords: [["triglyceride"]], markerName: nil),
        LabTest(key: "apob", name: "ApoB", unit: "mg/dL", low: nil, high: 90,
                loinc: ["1884-6"], keywords: [["apolipoprotein", "b"], ["apob"]], markerName: nil),
        LabTest(key: "lpa", name: "Lp(a)", unit: "mg/dL", low: nil, high: 30,
                loinc: ["10835-7"], keywords: [["lipoprotein", "(a)"], ["lp(a)"]], markerName: nil),
        LabTest(key: "glucose", name: "Fasting glucose", unit: "mg/dL", low: 70, high: 99,
                loinc: ["1558-6", "2345-7"], keywords: [["glucose"]], markerName: nil),
        LabTest(key: "hba1c", name: "HbA1c", unit: "%", low: nil, high: 5.7,
                loinc: ["4548-4", "17856-6"], keywords: [["a1c"], ["hemoglobin", "glycated"]], markerName: "HbA1c"),
        LabTest(key: "insulin", name: "Fasting insulin", unit: "uIU/mL", low: 2, high: 25,
                loinc: ["20448-7"], keywords: [["insulin"]], markerName: nil),
        LabTest(key: "crp", name: "hs-CRP", unit: "mg/L", low: nil, high: 3,
                loinc: ["30522-7", "1988-5"], keywords: [["c-reactive"], ["reactive", "protein"], ["crp"]], markerName: "CRP (Inflammation)"),
        LabTest(key: "free_testosterone", name: "Testosterone, free", unit: "pg/mL", low: nil, high: nil,
                loinc: ["2991-8"], keywords: [["testosterone", "free"]], markerName: nil),
        LabTest(key: "testosterone", name: "Testosterone, total", unit: "ng/dL", low: 300, high: 1000,
                loinc: ["2986-8"], keywords: [["testosterone", "total"], ["testosterone"]], markerName: "Testosterone"),
        LabTest(key: "psa", name: "PSA", unit: "ng/mL", low: nil, high: 4,
                loinc: ["2857-1"], keywords: [["psa"], ["prostate", "antigen"]], markerName: nil),
        LabTest(key: "vitamin_d", name: "Vitamin D (25-OH)", unit: "ng/mL", low: 30, high: 100,
                loinc: ["1989-3", "62292-8"], keywords: [["vitamin", "d"]], markerName: "Vitamin D"),
        LabTest(key: "b12", name: "Vitamin B12", unit: "pg/mL", low: 200, high: 900,
                loinc: ["2132-9"], keywords: [["b12"], ["cobalamin"]], markerName: nil),
        LabTest(key: "ferritin", name: "Ferritin", unit: "ng/mL", low: 30, high: 300,
                loinc: ["2276-4"], keywords: [["ferritin"]], markerName: "Ferritin"),
        LabTest(key: "hemoglobin", name: "Hemoglobin", unit: "g/dL", low: 13.5, high: 17.5,
                loinc: ["718-7"], keywords: [["hemoglobin"]], markerName: nil),
        LabTest(key: "hematocrit", name: "Hematocrit", unit: "%", low: 41, high: 50,
                loinc: ["4544-3"], keywords: [["hematocrit"]], markerName: nil),
        LabTest(key: "tsh", name: "TSH", unit: "mIU/L", low: 0.5, high: 4,
                loinc: ["3016-3"], keywords: [["tsh"], ["thyroid", "stimulating"]], markerName: "TSH (Thyroid)"),
        LabTest(key: "cortisol", name: "Cortisol", unit: "mcg/dL", low: 5, high: 25,
                loinc: ["2143-6"], keywords: [["cortisol"]], markerName: "Cortisol"),
        LabTest(key: "alt", name: "ALT", unit: "U/L", low: 7, high: 55,
                loinc: ["1742-6"], keywords: [["alt"], ["alanine"]], markerName: nil),
        LabTest(key: "ast", name: "AST", unit: "U/L", low: 8, high: 48,
                loinc: ["1920-8"], keywords: [["ast"], ["aspartate"]], markerName: nil),
        LabTest(key: "creatinine", name: "Creatinine", unit: "mg/dL", low: 0.7, high: 1.3,
                loinc: ["2160-0"], keywords: [["creatinine"]], markerName: nil),
        LabTest(key: "egfr", name: "eGFR", unit: "mL/min/1.73m2", low: 60, high: nil,
                loinc: ["33914-3", "62238-1", "98979-8"], keywords: [["egfr"], ["glomerular"]], markerName: nil),
        LabTest(key: "uric_acid", name: "Uric acid", unit: "mg/dL", low: 3.5, high: 7.2,
                loinc: ["3084-1"], keywords: [["uric"], ["urate"]], markerName: nil),
    ]

    static func test(key: String) -> LabTest? {
        all.first { $0.key == key }
    }

    /// The catalog test a health-record entry refers to, by LOINC code first and then by name.
    static func match(loincCodes: [String], name: String) -> LabTest? {
        if let byCode = all.first(where: { test in loincCodes.contains { test.loinc.contains($0) } }) {
            return byCode
        }
        // Urine tests and ratios share words with blood tests; leave those under their own name.
        let lowered = name.lowercased()
        guard !lowered.contains("urine"), !lowered.contains("ratio") else { return nil }
        let words = Set(lowered
            .split(whereSeparator: { !($0.isLetter || $0.isNumber || $0 == "(" || $0 == ")" || $0 == "-") })
            .map(String.init))
        return all.first { test in
            test.keywords.contains { needed in needed.allSatisfy { words.contains($0) } }
        }
    }

    /// Units written differently by different labs compare equal here.
    static func sameUnit(_ a: String, _ b: String) -> Bool {
        func normalised(_ unit: String) -> String {
            unit.lowercased()
                .replacingOccurrences(of: "µ", with: "u")
                .replacingOccurrences(of: "μ", with: "u")
                .replacingOccurrences(of: "mcg", with: "ug")
                .replacingOccurrences(of: " ", with: "")
                .replacingOccurrences(of: "^", with: "")
                .replacingOccurrences(of: "{", with: "")
                .replacingOccurrences(of: "}", with: "")
                .replacingOccurrences(of: "uiu/ml", with: "miu/l")   // same quantity, two spellings
        }
        return normalised(a) == normalised(b)
    }
}

extension LabResult {
    /// The range this result is judged against: the lab's own, else the typical
    /// range when the units match.
    var range: (low: Double?, high: Double?)? {
        // A lower bound of zero just means "no lower limit".
        let labLow = referenceLow.flatMap { $0 > 0 ? $0 : nil }
        if labLow != nil || referenceHigh != nil { return (labLow, referenceHigh) }
        guard let test = LabCatalog.test(key: key), LabCatalog.sameUnit(test.unit, unit),
              test.low != nil || test.high != nil else { return nil }
        return (test.low, test.high)
    }

    var flag: LabFlag {
        guard let range else { return .unknown }
        if let low = range.low, value < low { return .low }
        if let high = range.high, value > high { return .high }
        return .inRange
    }

    var rangeText: String? {
        guard let range else { return nil }
        switch (range.low, range.high) {
        case let (low?, high?): return "\(LabFormat.number(low))–\(LabFormat.number(high))"
        case let (nil, high?): return "under \(LabFormat.number(high))"
        case let (low?, nil): return "over \(LabFormat.number(low))"
        default: return nil
        }
    }

    var valueText: String { "\(LabFormat.number(value)) \(unit)" }
}

// MARK: - Reading lab results out of health records (FHIR)

enum FHIRLabParser {
    /// Lab results in one FHIR Observation. Panels come back as one result per component.
    static func results(fromObservation data: Data, fallbackDate: Date) -> [LabResult] {
        guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              (json["resourceType"] as? String) == "Observation" else { return [] }

        let recordId = json["id"] as? String
        let date = date(in: json) ?? fallbackDate
        var found: [LabResult] = []

        if let result = result(from: json, date: date, externalId: recordId) {
            found.append(result)
        }
        for (index, component) in ((json["component"] as? [[String: Any]]) ?? []).enumerated() {
            if let result = result(from: component, date: date, externalId: recordId.map { "\($0)#\(index)" }) {
                found.append(result)
            }
        }
        return found
    }

    private static func result(from node: [String: Any], date: Date, externalId: String?) -> LabResult? {
        guard let quantity = node["valueQuantity"] as? [String: Any],
              let value = (quantity["value"] as? NSNumber)?.doubleValue else { return nil }

        let code = node["code"] as? [String: Any]
        let codings = (code?["coding"] as? [[String: Any]]) ?? []
        let loincCodes = codings
            .filter { (($0["system"] as? String) ?? "").contains("loinc") }
            .compactMap { $0["code"] as? String }
        let recordName = (code?["text"] as? String)
            ?? codings.compactMap { $0["display"] as? String }.first
            ?? "Lab result"
        let unit = (quantity["unit"] as? String) ?? (quantity["code"] as? String) ?? ""

        let reference = (node["referenceRange"] as? [[String: Any]])?.first
        let low = ((reference?["low"] as? [String: Any])?["value"] as? NSNumber)?.doubleValue
        let high = ((reference?["high"] as? [String: Any])?["value"] as? NSNumber)?.doubleValue

        let test = LabCatalog.match(loincCodes: loincCodes, name: recordName)
        return LabResult(
            key: test?.key ?? recordName.lowercased().trimmingCharacters(in: .whitespaces),
            name: test?.name ?? recordName,
            value: value,
            unit: unit,
            date: date,
            source: .healthRecords,
            referenceLow: low,
            referenceHigh: high,
            externalId: externalId
        )
    }

    private static func date(in json: [String: Any]) -> Date? {
        let period = json["effectivePeriod"] as? [String: Any]
        let candidates = [json["effectiveDateTime"], period?["start"], json["issued"]].compactMap { $0 as? String }
        return candidates.lazy.compactMap(parseDate).first
    }

    static func parseDate(_ text: String) -> Date? {
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = withFraction.date(from: text) { return date }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        if let date = plain.date(from: text) { return date }
        let dayOnly = DateFormatter()
        dayOnly.locale = Locale(identifier: "en_US_POSIX")
        dayOnly.dateFormat = "yyyy-MM-dd"
        return dayOnly.date(from: String(text.prefix(10)))
    }
}

// MARK: - Store

final class LabStore: ObservableObject {
    static let shared = LabStore()

    @Published private(set) var results: [LabResult] = []
    private let fileURL: URL

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = support.appendingPathComponent("Labs", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("results.json")
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([LabResult].self, from: data) {
            results = saved
        }
    }

    /// One group per test, most recently tested first; each group's results are oldest first.
    var groups: [(key: String, name: String, results: [LabResult])] {
        Dictionary(grouping: results, by: \.key)
            .map { key, items in
                let sorted = items.sorted { $0.date < $1.date }
                return (key: key, name: sorted.last?.name ?? key, results: sorted)
            }
            .sorted { ($0.results.last?.date ?? .distantPast) > ($1.results.last?.date ?? .distantPast) }
    }

    func results(forKey key: String) -> [LabResult] {
        results.filter { $0.key == key }.sorted { $0.date < $1.date }
    }

    /// Adds results that aren't already stored. Returns the ones that were new.
    @discardableResult
    func add(_ incoming: [LabResult]) -> [LabResult] {
        var added: [LabResult] = []
        for result in incoming where !isDuplicate(result, in: results + added) {
            added.append(result)
        }
        guard !added.isEmpty else { return [] }
        results.append(contentsOf: added)
        save()
        return added
    }

    func delete(_ result: LabResult) {
        results.removeAll { $0.id == result.id }
        save()
    }

    func resetAll() {
        results = []
        save()
    }

    private func isDuplicate(_ result: LabResult, in existing: [LabResult]) -> Bool {
        existing.contains { other in
            if let id = result.externalId, id == other.externalId { return true }
            return other.key == result.key && other.value == result.value
                && Calendar.current.isDate(other.date, inSameDayAs: result.date)
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(results) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
