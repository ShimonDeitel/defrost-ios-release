import SwiftUI

/// Pro-only screen: freezer history, streaks, insights, weekly plan.
struct InsightsView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                ScrollView {
                    VStack(spacing: 20) {
                        // Stats row
                        HStack(spacing: 12) {
                            MetricTile(value: "\(appModel.thawLogs.count)", label: "Total Thawed")
                            MetricTile(value: "\(appModel.itemsThawedThisMonth)", label: "This Month")
                            MetricTile(value: "\(appModel.frozenItems.count)", label: "In Freezer")
                        }

                        // Most thawed
                        if let top = appModel.mostThawedType {
                            VStack(alignment: .leading, spacing: 6) {
                                Label("Most Thawed", systemImage: "star.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.qmAccent)
                                Text(top)
                                    .font(.title3.weight(.bold))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .qmCard()
                        }

                        // Weekly plan
                        WeeklyThawPlanView()

                        // Thaw history
                        ThawHistoryView()

                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                }
            }
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Weekly Thaw Plan

private struct WeeklyThawPlanView: View {
    @EnvironmentObject var appModel: AppModel

    var upcomingItems: [FrozenItem] {
        let now = Date()
        let week = now.addingTimeInterval(7 * 86400)
        return appModel.frozenItems.filter {
            guard let d = $0.plannedCookDate else { return false }
            return d >= now && d <= week
        }.sorted { ($0.plannedCookDate ?? .distantFuture) < ($1.plannedCookDate ?? .distantFuture) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("This Week's Thaw Plan", systemImage: "calendar")
                .font(.headline)

            if upcomingItems.isEmpty {
                Text("No items scheduled this week. Add planned cook dates to your freezer items.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(upcomingItems) { item in
                    WeeklyItemRow(item: item)
                }
            }
        }
        .qmCard()
    }
}

private struct WeeklyItemRow: View {
    let item: FrozenItem

    var pullString: String {
        guard let cook = item.plannedCookDate else { return "—" }
        let pull = ThawMethod.fridge.pullTime(cookAt: cook, for: item.type, weightGrams: item.weightGrams)
        let f = DateFormatter()
        f.dateFormat = "EEE h:mm a"
        return f.string(from: pull)
    }

    var cookString: String {
        guard let cook = item.plannedCookDate else { return "—" }
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d"
        return f.string(from: cook)
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "snowflake")
                .foregroundStyle(Color.qmAccent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.subheadline.weight(.medium))
                Text("Pull: \(pullString) · Cook: \(cookString)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Thaw History

private struct ThawHistoryView: View {
    @EnvironmentObject var appModel: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Thaw History", systemImage: "clock.arrow.circlepath")
                .font(.headline)

            if appModel.thawLogs.isEmpty {
                Text("No thaw history yet. Mark items as thawed from the inventory.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(appModel.thawLogs.prefix(20)) { log in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(log.itemName)
                                .font(.subheadline.weight(.medium))
                            Text(log.thawedDate, style: .date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color.qmCorrect)
                    }
                    .padding(.vertical, 3)
                    if log.id != appModel.thawLogs.prefix(20).last?.id {
                        Divider()
                    }
                }
            }
        }
        .qmCard()
    }
}
