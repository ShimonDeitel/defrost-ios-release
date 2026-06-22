import SwiftUI

/// Quick Thaw Calculator — the primary free feature.
/// Pick a protein type, weight and desired dinner time → get exact pull-out time.
struct GridView: View {
    @EnvironmentObject var appModel: AppModel

    @State private var selectedType = "Chicken"
    @State private var weightText = "500"
    @State private var selectedMethod = ThawMethod.fridge
    @State private var cookAt = defaultCookTime()
    @State private var resultVisible = false

    let types = ["Chicken", "Beef", "Pork", "Fish", "Seafood", "Turkey", "Other"]

    var weightGrams: Int { max(1, Int(weightText) ?? 500) }

    var pullTime: Date {
        appModel.calculatePullTime(type: selectedType, weightGrams: weightGrams,
                                   method: selectedMethod, cookAt: cookAt)
    }

    var safeHours: Double {
        appModel.safeThawDuration(type: selectedType, weightGrams: weightGrams, method: selectedMethod)
    }

    var isPullInPast: Bool { pullTime < Date() }

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("Quick Calculator")
                    .font(.headline)
                Spacer()
            }

            // Type picker
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(types, id: \.self) { t in
                        Button {
                            Haptics.tap()
                            selectedType = t
                            resultVisible = false
                        } label: {
                            Text(t)
                                .font(.subheadline.weight(selectedType == t ? .semibold : .regular))
                                .foregroundStyle(selectedType == t ? .white : .primary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(selectedType == t ? Color.qmAccent : Color.qmCard2,
                                            in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 1)
            }

            // Weight + method row
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Weight")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack {
                        TextField("g", text: $weightText)
                            .keyboardType(.numberPad)
                            .font(.body.weight(.medium))
                            .frame(width: 70)
                            .onChange(of: weightText) { _, _ in resultVisible = false }
                        Text("g")
                            .foregroundStyle(.secondary)
                    }
                    .padding(10)
                    .background(Color.qmField, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Method")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Picker("", selection: $selectedMethod) {
                        ForEach(ThawMethod.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedMethod) { _, _ in resultVisible = false }
                }
                .frame(maxWidth: .infinity)
            }

            // Cook time picker
            VStack(alignment: .leading, spacing: 4) {
                Text("Dinner Time")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                DatePicker("", selection: $cookAt, displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden()
                    .onChange(of: cookAt) { _, _ in resultVisible = false }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Calculate button
            Button {
                Haptics.success()
                resultVisible = true
            } label: {
                Text("Calculate Pull Time")
                    .frame(maxWidth: .infinity)
            }
            .prominentButton()

            // Result card
            if resultVisible {
                ResultCard(
                    pullTime: pullTime,
                    safeHours: safeHours,
                    method: selectedMethod,
                    isPullInPast: isPullInPast
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35), value: resultVisible)
        .qmCard()
    }

    private static func defaultCookTime() -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = 19
        comps.minute = 0
        return Calendar.current.date(from: comps) ?? Date()
    }
}

// MARK: - Result Card

private struct ResultCard: View {
    let pullTime: Date
    let safeHours: Double
    let method: ThawMethod
    let isPullInPast: Bool

    private var formattedPull: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: pullTime)
    }

    private var safeLabel: String {
        if safeHours < 1 { return "~\(Int(safeHours * 60)) min" }
        if safeHours == safeHours.rounded() { return "\(Int(safeHours)) hrs" }
        return String(format: "%.1f hrs", safeHours)
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Image(systemName: isPullInPast ? "exclamationmark.triangle" : "checkmark.circle")
                    .foregroundStyle(isPullInPast ? Color.qmWrong : Color.qmCorrect)
                Text(isPullInPast ? "Should have pulled earlier" : "Safe thaw plan ready")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(isPullInPast ? Color.qmWrong : Color.qmCorrect)
                Spacer()
            }

            Divider()

            HStack {
                MetricTile(value: isPullInPast ? "Now" : pullHourLabel, label: "Pull from freezer")
                MetricTile(value: safeLabel, label: "Thaw window")
                MetricTile(value: method.rawValue, label: "Method")
            }

            if !isPullInPast {
                Text("Set a reminder to pull at \(formattedPull).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Text("Use cold water or microwave thawing for faster results.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(14)
        .background(Color.qmCard2, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var pullHourLabel: String {
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .none
        let today = Calendar.current.isDateInToday(pullTime)
        let tomorrow = Calendar.current.isDateInTomorrow(pullTime)
        if today { return f.string(from: pullTime) }
        if tomorrow { return "Tomorrow \(f.string(from: pullTime))" }
        let df = DateFormatter()
        df.dateFormat = "EEE h:mm a"
        return df.string(from: pullTime)
    }
}
