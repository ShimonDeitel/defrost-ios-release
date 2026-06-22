import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss

    @AppStorage("quickmath.theme") private var themeRaw = AppTheme.system.rawValue
    @State private var showDeleteConfirm = false
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            Form {
                // Pro status
                Section("Subscription") {
                    if store.isPro {
                        HStack {
                            Label("Defrost Pro", systemImage: "checkmark.seal.fill")
                                .foregroundStyle(Color.qmAccent)
                            Spacer()
                            Text("Active").foregroundStyle(.secondary)
                        }
                        Link(destination: URL(string: "https://apps.apple.com/account/subscriptions")!) {
                            Label("Manage Subscription", systemImage: "arrow.up.right")
                        }
                    } else {
                        Button {
                            Haptics.tap()
                            showPaywall = true
                        } label: {
                            Label("Unlock Defrost Pro", systemImage: "snowflake")
                                .foregroundStyle(Color.qmAccent)
                        }
                        Button {
                            Task { await store.restore() }
                        } label: {
                            Label("Restore Purchase", systemImage: "arrow.clockwise")
                        }
                    }
                }

                // Appearance
                Section("Appearance") {
                    Picker("Theme", selection: $themeRaw) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(theme.label).tag(theme.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                // Legal
                Section("Legal") {
                    Link(destination: URL(string: "https://shimondeitel.github.io/defrost-site/privacy.html")!) {
                        Label("Privacy Policy", systemImage: "hand.raised")
                    }
                    Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
                        Label("Terms of Use", systemImage: "doc.text")
                    }
                }

                // Data
                Section("Data") {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete All Data", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .confirmationDialog("Delete all freezer data?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Delete Everything", role: .destructive) {
                    appModel.deleteAllData()
                    Haptics.warning()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes all frozen items and thaw history. This cannot be undone.")
            }
        }
    }
}
