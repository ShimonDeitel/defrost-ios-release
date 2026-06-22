import SwiftUI
import SwiftData

// MARK: - SwiftData Models

@Model
final class FrozenItem {
    var id: UUID
    var name: String
    var type: String       // e.g. "Chicken", "Beef", "Fish", "Pork", "Seafood", "Other"
    var weightGrams: Int
    var frozenDate: Date
    var plannedCookDate: Date?

    init(id: UUID = UUID(), name: String, type: String, weightGrams: Int,
         frozenDate: Date = Date(), plannedCookDate: Date? = nil) {
        self.id = id
        self.name = name
        self.type = type
        self.weightGrams = weightGrams
        self.frozenDate = frozenDate
        self.plannedCookDate = plannedCookDate
    }
}

@Model
final class ThawPlan {
    var id: UUID
    var frozenItemId: UUID
    var method: String     // "Fridge", "Cold Water", "Microwave"
    var pullTime: Date
    var safeThawHours: Double

    init(id: UUID = UUID(), frozenItemId: UUID, method: String, pullTime: Date, safeThawHours: Double) {
        self.id = id
        self.frozenItemId = frozenItemId
        self.method = method
        self.pullTime = pullTime
        self.safeThawHours = safeThawHours
    }
}

@Model
final class ThawLog {
    var id: UUID
    var frozenItemId: UUID
    var thawedDate: Date
    var itemName: String

    init(id: UUID = UUID(), frozenItemId: UUID, thawedDate: Date = Date(), itemName: String) {
        self.id = id
        self.frozenItemId = frozenItemId
        self.thawedDate = thawedDate
        self.itemName = itemName
    }
}

// MARK: - Thaw Logic

enum ThawMethod: String, CaseIterable, Identifiable {
    case fridge = "Fridge"
    case coldWater = "Cold Water"
    case microwave = "Microwave"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .fridge: return "refrigerator"
        case .coldWater: return "drop.fill"
        case .microwave: return "bolt.fill"
        }
    }

    /// Base hours to thaw 1 kg of most proteins
    func baseHoursPerKg(for type: String) -> Double {
        let isPoultry = type.lowercased().contains("chicken") || type.lowercased().contains("turkey") || type.lowercased().contains("duck")
        let isFish = type.lowercased().contains("fish") || type.lowercased().contains("seafood") || type.lowercased().contains("shrimp")
        switch self {
        case .fridge:
            if isPoultry { return 24.0 }
            if isFish { return 12.0 }
            return 18.0  // beef/pork/other per kg
        case .coldWater:
            if isPoultry { return 2.0 }
            if isFish { return 1.0 }
            return 1.5
        case .microwave:
            return 0.15  // ~9 min per kg (done just before cooking)
        }
    }

    func safeThawHours(for type: String, weightGrams: Int) -> Double {
        let kg = Double(weightGrams) / 1000.0
        let hours = baseHoursPerKg(for: type) * kg
        return max(hours, self == .fridge ? 8.0 : 0.5)
    }

    /// When to pull from the freezer given a desired cook time
    func pullTime(cookAt: Date, for type: String, weightGrams: Int) -> Date {
        let hours = safeThawHours(for: type, weightGrams: weightGrams)
        return cookAt.addingTimeInterval(-hours * 3600)
    }
}

// MARK: - AppModel

@MainActor
final class AppModel: ObservableObject {
    let container: ModelContainer
    weak var store: Store?

    @Published private(set) var frozenItems: [FrozenItem] = []
    @Published private(set) var thawLogs: [ThawLog] = []

    init(container: ModelContainer) {
        self.container = container
        reload()
    }

    static func makeContainer() -> ModelContainer {
        let schema = Schema([FrozenItem.self, ThawPlan.self, ThawLog.self])
        do {
            return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema)])
        } catch {
            let cfg = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            if let mc = try? ModelContainer(for: schema, configurations: [cfg]) {
                return mc
            }
            fatalError("Cannot create ModelContainer")
        }
    }

    func reload() {
        let ctx = container.mainContext
        frozenItems = (try? ctx.fetch(FetchDescriptor<FrozenItem>(
            sortBy: [SortDescriptor(\.frozenDate, order: .reverse)]))) ?? []
        thawLogs = (try? ctx.fetch(FetchDescriptor<ThawLog>(
            sortBy: [SortDescriptor(\.thawedDate, order: .reverse)]))) ?? []
    }

    func refresh() { reload() }

    // MARK: Freezer Inventory

    func addItem(name: String, type: String, weightGrams: Int, frozenDate: Date = Date(), plannedCookDate: Date? = nil) {
        let item = FrozenItem(name: name, type: type, weightGrams: weightGrams,
                              frozenDate: frozenDate, plannedCookDate: plannedCookDate)
        container.mainContext.insert(item)
        try? container.mainContext.save()
        reload()
    }

    func deleteItem(_ item: FrozenItem) {
        container.mainContext.delete(item)
        try? container.mainContext.save()
        reload()
    }

    func logThaw(item: FrozenItem) {
        let log = ThawLog(frozenItemId: item.id, itemName: item.name)
        container.mainContext.insert(log)
        deleteItem(item)
    }

    // MARK: Thaw Calculation (stateless, free feature)

    func calculatePullTime(type: String, weightGrams: Int, method: ThawMethod, cookAt: Date) -> Date {
        method.pullTime(cookAt: cookAt, for: type, weightGrams: weightGrams)
    }

    func safeThawDuration(type: String, weightGrams: Int, method: ThawMethod) -> Double {
        method.safeThawHours(for: type, weightGrams: weightGrams)
    }

    // MARK: Stats (Pro)

    var itemsThawedThisMonth: Int {
        let cal = Calendar.current
        let now = Date()
        return thawLogs.filter { cal.isDate($0.thawedDate, equalTo: now, toGranularity: .month) }.count
    }

    var mostThawedType: String? {
        let ctx = container.mainContext
        let all = (try? ctx.fetch(FetchDescriptor<ThawLog>())) ?? []
        let names = all.map { $0.itemName }
        let freq = names.reduce(into: [String: Int]()) { $0[$1, default: 0] += 1 }
        return freq.max(by: { $0.value < $1.value })?.key
    }

    // MARK: Nuke

    func deleteAllData() {
        let ctx = container.mainContext
        (try? ctx.fetch(FetchDescriptor<FrozenItem>()))?.forEach { ctx.delete($0) }
        (try? ctx.fetch(FetchDescriptor<ThawLog>()))?.forEach { ctx.delete($0) }
        (try? ctx.fetch(FetchDescriptor<ThawPlan>()))?.forEach { ctx.delete($0) }
        try? ctx.save()
        reload()
    }
}
