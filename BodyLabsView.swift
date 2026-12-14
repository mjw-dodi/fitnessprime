import SwiftUI
import Charts
import HealthKit

// MARK: - Body composition (from Apple Health, e.g. InBody readings)

@MainActor
final class BodyCompositionModel: ObservableObject {
    @Published private(set) var history: [BodyMetric: [BodyPoint]] = [:]
    @Published private(set) var loaded = false

    /// `requestAccess` shows the Apple Health permission sheet for any measure
    /// not asked about before; without it only already-allowed measures load.
    func load(requestAccess: Bool) async {
        let healthKit = HealthKitManager.shared
        if requestAccess { await healthKit.requestBodyCompositionAccess() }
        let start = Calendar.current.date(byAdding: .year, value: -5, to: Date()) ?? .distantPast
        var result: [BodyMetric: [BodyPoint]] = [:]
        for metric in BodyMetric.allCases {
            result[metric] = await healthKit.fetchBodyHistory(metric, since: start)
        }
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "fpSampleBody") { result = Self.sampleHistory() }
        #endif
        history = result
        loaded = true
    }

    func points(_ metric: BodyMetric, since start: Date? = nil) -> [BodyPoint] {
        let all = history[metric] ?? []
        guard let start else { return all }
        return all.filter { $0.date >= start }
    }

    func latest(_ metric: BodyMetric) -> BodyPoint? { history[metric]?.last }

    /// Change from the reading nearest to `days` ago (and at least a week old) to the latest.
    func change(_ metric: BodyMetric, days: Int) -> Double? {
        guard let points = history[metric], let latest = points.last,
              let target = Calendar.current.date(byAdding: .day, value: -days, to: latest.date) else { return nil }
        let weekBefore = latest.date.addingTimeInterval(-7 * 86_400)
        let earlier = points.filter { $0.date <= weekBefore }
        guard let reference = earlier.min(by: {
            abs($0.date.timeIntervalSince(target)) < abs($1.date.timeIntervalSince(target))
        }) else { return nil }
        return latest.value - reference.value
    }

    /// Pounds of fat, from the latest weight and body-fat readings.
    var fatMass: Double? {
        guard let weight = latest(.weight), let fat = latest(.bodyFat) else { return nil }
        return weight.value * fat.value / 100
    }

    #if DEBUG
    /// Made-up readings for checking the screens in the simulator.
    private static func sampleHistory() -> [BodyMetric: [BodyPoint]] {
        var result: [BodyMetric: [BodyPoint]] = [.weight: [], .bodyFat: [], .leanMass: []]
        for week in (0..<26).reversed() {
            let date = Date().addingTimeInterval(Double(-week) * 7 * 86_400)
            let progress = Double(25 - week) / 25
            let weight = 188 - 6 * progress + (week % 3 == 0 ? 0.6 : -0.3)
            let fat = 24 - 3.5 * progress + (week % 4 == 0 ? 0.3 : 0)
            result[.weight]?.append(BodyPoint(date: date, value: weight))
            result[.bodyFat]?.append(BodyPoint(date: date, value: fat))
            result[.leanMass]?.append(BodyPoint(date: date, value: weight * (1 - fat / 100)))
        }
        return result
    }
    #endif
}

enum BodyFormat {
    static func value(_ value: Double, _ metric: BodyMetric) -> String {
        String(format: "%.1f", value) + (metric == .bodyFat ? "%" : " lb")
    }

    static func change(_ value: Double, _ metric: BodyMetric) -> String {
        let sign = value > 0.05 ? "+" : (value < -0.05 ? "−" : "")
        return sign + String(format: "%.1f", abs(value)) + (metric == .bodyFat ? " pts" : " lb")
    }

    static func changeColor(_ value: Double, _ metric: BodyMetric) -> Color {
        guard let lowerIsBetter = metric.lowerIsBetter, abs(value) > 0.05 else { return AppTheme.textSecondary }
        return (value < 0) == lowerIsBetter ? AppTheme.success : AppTheme.warning
    }
}

struct BodyCompositionCard: View {
    @StateObject private var model = BodyCompositionModel()
    @State private var showDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Body Composition")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Button("Trends") { showDetail = true }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.accentAmber)
            }

            HStack(alignment: .top, spacing: 10) {
                ForEach(BodyMetric.allCases) { metric in
                    tile(metric)
                }
            }

            Text(model.latest(.bodyFat) == nil
                 ? "Body fat and lean mass come from Apple Health. Tap Trends to allow access, and make sure your InBody app shares to Apple Health."
                 : "From Apple Health. Change is over about 90 days.")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
        .cardStyle()
        .padding(.horizontal)
        .task { await model.load(requestAccess: false) }
        .sheet(isPresented: $showDetail, onDismiss: { Task { await model.load(requestAccess: false) } }) {
            BodyCompositionView()
        }
    }

    private func tile(_ metric: BodyMetric) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(metric.rawValue)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
            Text(model.latest(metric).map { BodyFormat.value($0.value, metric) } ?? "—")
                .font(.headline)
                .foregroundColor(AppTheme.textPrimary)
            if let change = model.change(metric, days: 90) {
                Text(BodyFormat.change(change, metric))
                    .font(.caption.weight(.medium))
                    .foregroundColor(BodyFormat.changeColor(change, metric))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppTheme.surfaceLight)
        .cornerRadius(AppTheme.cornerRadiusMedium)
    }
}

struct BodyCompositionView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = BodyCompositionModel()
    @State private var metric: BodyMetric = .bodyFat
    @State private var range: BodyRange = .sixMonths

    enum BodyRange: String, CaseIterable, Identifiable {
        case threeMonths = "3M", sixMonths = "6M", year = "1Y", all = "All"
        var id: String { rawValue }
        var start: Date? {
            let calendar = Calendar.current
            switch self {
            case .threeMonths: return calendar.date(byAdding: .month, value: -3, to: Date())
            case .sixMonths: return calendar.date(byAdding: .month, value: -6, to: Date())
            case .year: return calendar.date(byAdding: .year, value: -1, to: Date())
            case .all: return nil
            }
        }
    }

    private var points: [BodyPoint] { model.points(metric, since: range.start) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Measure", selection: $metric) {
                        ForEach(BodyMetric.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Period", selection: $range) {
                        ForEach(BodyRange.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    if !model.loaded {
                        HStack {
                            Spacer()
                            SwiftUI.ProgressView()
                            Spacer()
                        }
                    } else if points.count > 1 {
                        Chart(points) { point in
                            LineMark(x: .value("Date", point.date), y: .value(metric.rawValue, point.value))
                                .foregroundStyle(AppTheme.primaryNavy)
                            PointMark(x: .value("Date", point.date), y: .value(metric.rawValue, point.value))
                                .foregroundStyle(AppTheme.accentAmber)
                                .symbolSize(24)
                        }
                        .chartYScale(domain: .automatic(includesZero: false))
                        .frame(height: 200)
                        .padding(.vertical, 8)
                    } else if points.count == 1 {
                        Text("One reading in this period. The trend appears after the next one.")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    } else {
                        Text("No \(metric.rawValue.lowercased()) readings in Apple Health for this period. Check that your InBody app shares to Apple Health, and that FITNESS PRIME is allowed to read it (Health app → your picture → Apps → FITNESS PRIME).")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                } header: {
                    Text("\(metric.rawValue) (\(metric.unitLabel))")
                }

                if let first = points.first, let last = points.last {
                    Section("In this period") {
                        row("Latest", BodyFormat.value(last.value, metric),
                            detail: last.date.formatted(.dateTime.month().day().year()))
                        if points.count > 1 {
                            let change = last.value - first.value
                            HStack {
                                Text("Change")
                                Spacer()
                                Text(BodyFormat.change(change, metric))
                                    .fontWeight(.semibold)
                                    .foregroundColor(BodyFormat.changeColor(change, metric))
                            }
                            row("Lowest", BodyFormat.value(points.map(\.value).min() ?? last.value, metric), detail: nil)
                            row("Highest", BodyFormat.value(points.map(\.value).max() ?? last.value, metric), detail: nil)
                        }
                        row("Readings", "\(points.count)", detail: nil)
                    }
                }

                if let fatMass = model.fatMass {
                    Section {
                        row("Fat mass now", String(format: "%.1f lb", fatMass), detail: "weight × body fat")
                    } footer: {
                        Text("Home and gym body-composition scales are consistent with themselves but can differ from each other by a few points. Compare readings from the same machine, taken at the same time of day.")
                    }
                }
            }
            .navigationTitle("Body composition")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await model.load(requestAccess: true) }
        }
    }

    private func row(_ title: String, _ value: String, detail: String?) -> some View {
        HStack {
            Text(title)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(value).fontWeight(.semibold)
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
    }
}

// MARK: - Lab results

struct LabFlagChip: View {
    let flag: LabFlag

    var body: some View {
        if let label {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(flag == .inRange ? AppTheme.success : AppTheme.warning)
                .clipShape(Capsule())
        }
    }

    private var label: String? {
        switch flag {
        case .inRange: return "In range"
        case .low: return "Low"
        case .high: return "High"
        case .unknown: return nil
        }
    }
}

struct LabGroupRow: View {
    let name: String
    let results: [LabResult]

    var body: some View {
        if let latest = results.last {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(name)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(AppTheme.textPrimary)
                        LabFlagChip(flag: latest.flag)
                    }
                    Text("\(latest.date.formatted(.dateTime.month().day().year())) · \(results.count) result\(results.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(latest.valueText)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.textPrimary)
                    if results.count > 1 {
                        let previous = results[results.count - 2]
                        let change = latest.value - previous.value
                        Text(change == 0 ? "no change" : "\(change > 0 ? "▲" : "▼") \(LabFormat.number(abs(change))) since last")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            .contentShape(Rectangle())
        }
    }
}

struct LabsCard: View {
    @ObservedObject private var store = LabStore.shared
    @State private var showAll = false

    var body: some View {
        let groups = store.groups
        let outside = groups.filter { group in
            guard let flag = group.results.last?.flag else { return false }
            return flag == .low || flag == .high
        }

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Lab Results")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                Spacer()
                Button(groups.isEmpty ? "Add or import" : "All results") { showAll = true }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.accentAmber)
            }

            if groups.isEmpty {
                Text("Import your lab results from Apple Health Records, or type them in. Every result is kept, so you can see each marker move over time.")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            } else {
                Text("\(groups.count) test\(groups.count == 1 ? "" : "s") tracked · \(outside.count) outside range")
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                ForEach((outside.isEmpty ? groups : outside).prefix(4), id: \.key) { group in
                    LabGroupRow(name: group.name, results: group.results)
                }
            }
        }
        .cardStyle()
        .padding(.horizontal)
        .sheet(isPresented: $showAll) {
            LabsView()
        }
    }
}

struct LabsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var store = LabStore.shared
    @State private var showAdd = false
    @State private var importing = false
    @State private var importMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        Task { await importFromHealth() }
                    } label: {
                        HStack {
                            Label("Import from Apple Health Records", systemImage: "square.and.arrow.down")
                            Spacer()
                            if importing { SwiftUI.ProgressView() }
                        }
                    }
                    .disabled(importing)
                    Button {
                        showAdd = true
                    } label: {
                        Label("Add a result by hand", systemImage: "plus")
                    }
                } footer: {
                    Text(importMessage ?? "Import reads the lab results your providers have shared to the Health app (Health → Browse → Health Records). It only reads; nothing is sent anywhere.")
                }

                Section {
                    if store.groups.isEmpty {
                        Text("No results yet.")
                            .foregroundColor(AppTheme.textSecondary)
                    } else {
                        ForEach(store.groups, id: \.key) { group in
                            NavigationLink {
                                LabDetailView(key: group.key, name: group.name)
                            } label: {
                                LabGroupRow(name: group.name, results: group.results)
                            }
                        }
                    }
                } header: {
                    Text("Results")
                } footer: {
                    Text("“In range” uses the range your lab reported with the result, or a typical adult male range when it gave none. Ranges differ between labs, and what is right for you is a question for your doctor.")
                }
            }
            .navigationTitle("Lab results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showAdd) {
                AddLabResultSheet()
            }
        }
    }

    private func importFromHealth() async {
        importing = true
        defer { importing = false }
        do {
            let found = try await HealthKitManager.shared.fetchLabRecords()
            let added = store.add(found)
            viewModel.syncGuidanceMarkers()
            if !added.isEmpty {
                importMessage = "Imported \(added.count) new result\(added.count == 1 ? "" : "s")."
            } else if !found.isEmpty {
                importMessage = "Already up to date: all \(found.count) results in Health Records are here."
            } else {
                importMessage = "No lab results came back. Either none are in Health Records yet (Health → Browse → Health Records → add your provider), or access is off (Health → your picture → Apps → FITNESS PRIME)."
            }
        } catch let error as HKError where error.code == .errorUserCanceled {
            importMessage = "Import cancelled. Tap Import again when you're ready."
        } catch {
            importMessage = "Import didn't work: \(error.localizedDescription)"
        }
    }
}

struct LabDetailView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @ObservedObject private var store = LabStore.shared
    let key: String
    let name: String

    private var results: [LabResult] { store.results(forKey: key) }

    var body: some View {
        let results = results

        List {
            if let latest = results.last {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(latest.valueText)
                                .font(.title2.weight(.bold))
                            Text(latest.date.formatted(.dateTime.month().day().year()))
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        Spacer()
                        LabFlagChip(flag: latest.flag)
                    }
                    if let rangeText = latest.rangeText {
                        HStack {
                            Text(latest.referenceLow != nil || latest.referenceHigh != nil ? "Your lab's range" : "Typical range")
                            Spacer()
                            Text("\(rangeText) \(latest.unit)")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                } header: {
                    Text("Latest")
                }
            }

            if results.count > 1 {
                Section("Trend") {
                    Chart {
                        ForEach(results) { result in
                            LineMark(x: .value("Date", result.date), y: .value(name, result.value))
                                .foregroundStyle(AppTheme.primaryNavy)
                            PointMark(x: .value("Date", result.date), y: .value(name, result.value))
                                .foregroundStyle(result.flag == .inRange || result.flag == .unknown
                                                 ? AppTheme.primaryNavy : AppTheme.warning)
                        }
                        if let range = results.last?.range {
                            if let low = range.low {
                                RuleMark(y: .value("Low", low))
                                    .foregroundStyle(AppTheme.success.opacity(0.7))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            }
                            if let high = range.high {
                                RuleMark(y: .value("High", high))
                                    .foregroundStyle(AppTheme.success.opacity(0.7))
                                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            }
                        }
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 200)
                    .padding(.vertical, 8)
                }
            }

            Section {
                ForEach(results.reversed()) { result in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(result.date.formatted(.dateTime.month().day().year()))
                            Text(result.source.rawValue)
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        Spacer()
                        Text(result.valueText)
                            .fontWeight(.medium)
                        LabFlagChip(flag: result.flag)
                    }
                }
                .onDelete { offsets in
                    let shown = Array(results.reversed())
                    offsets.map { shown[$0] }.forEach(store.delete)
                    viewModel.syncGuidanceMarkers()
                }
            } header: {
                Text("All results")
            } footer: {
                Text("Swipe a row to delete it. Dashed lines on the chart mark the range.")
            }
        }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AddLabResultSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var viewModel: AppViewModel

    @State private var testKey = LabCatalog.all[0].key
    @State private var customName = ""
    @State private var valueText = ""
    @State private var unit = LabCatalog.all[0].unit
    @State private var date = Date()

    private static let otherKey = "__other__"
    private var test: LabTest? { LabCatalog.test(key: testKey) }

    private var value: Double? {
        Double(valueText.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }

    private var canSave: Bool {
        value != nil && (test != nil || !customName.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Test", selection: $testKey) {
                        ForEach(LabCatalog.all) { Text($0.name).tag($0.key) }
                        Text("Other…").tag(Self.otherKey)
                    }
                    if test == nil {
                        TextField("Test name", text: $customName)
                    }
                } footer: {
                    if let rangeText = test?.rangeText {
                        Text("Typical range: \(rangeText)")
                    }
                }

                Section("Result") {
                    HStack {
                        Text("Value")
                        Spacer()
                        TextField("0", text: $valueText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 110)
                    }
                    HStack {
                        Text("Unit")
                        Spacer()
                        TextField("e.g. mg/dL", text: $unit)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .frame(width: 150)
                    }
                    DatePicker("Test date", selection: $date, in: ...Date(), displayedComponents: .date)
                }
            }
            .navigationTitle("Add result")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: testKey) {
                unit = test?.unit ?? ""
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
        }
    }

    private func save() {
        guard let value else { return }
        let name = test?.name ?? customName.trimmingCharacters(in: .whitespaces)
        LabStore.shared.add([LabResult(
            key: test?.key ?? name.lowercased(),
            name: name,
            value: value,
            unit: unit.trimmingCharacters(in: .whitespaces),
            date: date,
            source: .manual
        )])
        viewModel.syncGuidanceMarkers()
        dismiss()
    }
}
