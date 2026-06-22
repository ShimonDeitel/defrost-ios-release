import SwiftUI
import SwiftData

struct HomeView: View {
    var forceScreen: String? = nil

    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store

    @State private var showSettings = false
    @State private var showPaywall = false
    @State private var showInsights = false
    @State private var showAddItem = false

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                ScrollView {
                    VStack(spacing: 20) {
                        // Hero: Quick Thaw Calculator
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Thaw Tonight's Dinner")
                                .font(.title2.weight(.bold))
                            Text("Pick what's frozen and get the exact time to pull it out.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .qmCard()

                        // Quick calculator
                        GridView()

                        // Pro tile
                        Button {
                            Haptics.tap()
                            if store.isPro { showInsights = true } else { showPaywall = true }
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "snowflake")
                                    .font(.title2)
                                    .foregroundStyle(Color.qmAccent)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(store.isPro ? "Freezer Insights" : "Defrost Pro")
                                        .font(.headline)
                                    Text(store.isPro ? "History, streaks and planning" : "Inventory, reminders, week planner")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if !store.isPro {
                                    Text(store.displayPrice + "/mo")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Color.qmAccent)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .buttonStyle(.plain)
                        .qmCard()

                        // Freezer inventory (Pro)
                        if store.isPro {
                            InventorySectionView()
                        }

                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                }
            }
            .navigationTitle("Defrost")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.tap()
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showInsights) { InsightsView() }
        }
        .onAppear {
            if forceScreen == "paywall" { showPaywall = true }
            else if forceScreen == "insights" { showInsights = true }
        }
    }
}

// MARK: - Inventory Section

struct InventorySectionView: View {
    @EnvironmentObject var appModel: AppModel
    @State private var showAdd = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Freezer Inventory")
                    .font(.headline)
                Spacer()
                Button {
                    Haptics.tap()
                    showAdd = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(Color.qmAccent)
                }
            }

            if appModel.frozenItems.isEmpty {
                Text("Nothing in the freezer yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            } else {
                ForEach(appModel.frozenItems) { item in
                    FreezerItemRow(item: item)
                }
            }
        }
        .qmCard()
        .sheet(isPresented: $showAdd) { AddItemSheet() }
    }
}

// MARK: - Freezer Item Row

struct FreezerItemRow: View {
    @EnvironmentObject var appModel: AppModel
    let item: FrozenItem

    var daysInFreezer: Int {
        Calendar.current.dateComponents([.day], from: item.frozenDate, to: Date()).day ?? 0
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "snowflake")
                .foregroundStyle(Color.qmAccent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.subheadline.weight(.medium))
                Text("\(item.type) · \(item.weightGrams)g · \(daysInFreezer)d frozen")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                Haptics.success()
                appModel.logThaw(item: item)
            } label: {
                Text("Thawed")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.qmAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.qmAccent.opacity(0.12), in: Capsule())
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Add Item Sheet

struct AddItemSheet: View {
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var type = "Chicken"
    @State private var weightText = "500"
    @State private var frozenDate = Date()

    let types = ["Chicken", "Beef", "Pork", "Fish", "Seafood", "Turkey", "Other"]

    var weight: Int { Int(weightText) ?? 500 }

    var body: some View {
        NavigationStack {
            Form {
                Section("Item") {
                    TextField("Name (e.g. Chicken Breasts)", text: $name)
                    Picker("Type", selection: $type) {
                        ForEach(types, id: \.self) { Text($0) }
                    }
                }
                Section("Details") {
                    HStack {
                        Text("Weight (g)")
                        Spacer()
                        TextField("500", text: $weightText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    DatePicker("Frozen On", selection: $frozenDate, displayedComponents: .date)
                }
            }
            .navigationTitle("Add to Freezer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let n = name.trimmingCharacters(in: .whitespaces)
                        guard !n.isEmpty else { return }
                        appModel.addItem(name: n, type: type, weightGrams: weight, frozenDate: frozenDate)
                        Haptics.success()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
