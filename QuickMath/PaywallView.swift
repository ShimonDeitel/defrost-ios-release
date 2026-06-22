import SwiftUI

struct PaywallView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    private let benefits: [(icon: String, text: String)] = [
        ("archivebox.fill", "Freezer inventory with frozen-on dates and use-first alerts"),
        ("bell.badge", "Evening reminders to pull items out at the right time"),
        ("calendar.badge.clock", "Week planner that schedules thaws across the whole week")
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                QMBackground()
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 28) {
                            // Icon + title
                            VStack(spacing: 12) {
                                Image(systemName: "snowflake")
                                    .font(.system(size: 52))
                                    .foregroundStyle(Color.qmAccent)
                                    .padding(.top, 20)
                                Text("Defrost Pro")
                                    .font(.largeTitle.weight(.bold))
                                Text("$0.99 / month. Auto-renews until you cancel.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }

                            // Benefits
                            VStack(spacing: 0) {
                                ForEach(benefits.indices, id: \.self) { i in
                                    HStack(alignment: .top, spacing: 14) {
                                        Image(systemName: benefits[i].icon)
                                            .font(.title3)
                                            .foregroundStyle(Color.qmAccent)
                                            .frame(width: 28)
                                        Text(benefits[i].text)
                                            .font(.subheadline)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer()
                                    }
                                    .padding(.vertical, 14)
                                    if i < benefits.count - 1 {
                                        Divider().padding(.leading, 42)
                                    }
                                }
                            }
                            .qmCard()

                            Spacer(minLength: 20)
                        }
                        .padding(.horizontal, 20)
                    }

                    // Bottom actions
                    VStack(spacing: 12) {
                        Button {
                            Haptics.tap()
                            Task { await store.purchase() }
                        } label: {
                            if store.purchaseInFlight {
                                ProgressView().tint(.white)
                                    .frame(maxWidth: .infinity)
                            } else {
                                Text("Unlock Pro — \(store.displayPrice)/mo")
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .prominentButton()
                        .disabled(store.purchaseInFlight)

                        Button {
                            Task { await store.restore() }
                        } label: {
                            Text("Restore Purchase")
                        }
                        .softButton()

                        // Auto-renew disclosure
                        Text("Defrost Pro is \(store.displayPrice)/month. Subscription automatically renews each month unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in your Apple Account settings.")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)

                        HStack(spacing: 16) {
                            Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                                .font(.caption2)
                            Link("Privacy Policy", destination: URL(string: "https://shimondeitel.github.io/defrost-site/privacy.html")!)
                                .font(.caption2)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
            .onChange(of: store.isPro) { _, newVal in
                if newVal { dismiss() }
            }
        }
    }
}
