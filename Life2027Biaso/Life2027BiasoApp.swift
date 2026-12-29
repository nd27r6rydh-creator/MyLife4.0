import SwiftUI

enum Theme {
    static let bg = Color(red: 0.045, green: 0.048, blue: 0.058)
    static let card = Color(red: 0.095, green: 0.10, blue: 0.117)
    static let raised = Color(red: 0.15, green: 0.155, blue: 0.17)
    static let red = Color(red: 0.94, green: 0.20, blue: 0.26)
}
extension View {
    func panel() -> some View {
        self.padding(15).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }
}
struct PrimaryButton: View {
    let title: String
    var disabled = false
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                .foregroundStyle(.white).background(Theme.red.opacity(disabled ? 0.4 : 1), in: RoundedRectangle(cornerRadius: 13))
        }.buttonStyle(.plain).disabled(disabled)
    }
}
struct EmptyState: View {
    let message: String
    var body: some View { Text(message).font(.subheadline).foregroundStyle(.secondary).panel() }
}
struct CheckIcon: View {
    let checked: Bool
    var body: some View {
        Image(systemName: checked ? "checkmark.square.fill" : "square")
            .font(.system(size: 27, weight: .medium)).foregroundStyle(checked ? Theme.red : Color.secondary)
            .frame(width: 42, height: 44)
    }
}
enum Screen: String, CaseIterable {
    case today = "Oggi", calendar = "Calendario", fitness = "Fitness", vinted = "Vinted", diary = "Diario", settings = "Impostazioni"
    var icon: String {
        switch self {
        case .today: return "house"
        case .calendar: return "calendar"
        case .fitness: return "dumbbell"
        case .vinted: return "shippingbox"
        case .diary: return "book"
        case .settings: return "gearshape"
        }
    }
}
@main struct Life2027BiasoApp: App {
    @StateObject private var store = PlannerStore()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store).preferredColorScheme(.dark).tint(Theme.red)
        }
    }
}
struct RootView: View {
    @EnvironmentObject var store: PlannerStore
    @State private var screen: Screen = .today
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Menu {
                    ForEach(Screen.allCases, id: \.self) { item in
                        Button { screen = item } label: { Label(item.rawValue, systemImage: item.icon) }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal").font(.title2.weight(.semibold))
                        .frame(width: 44, height: 44)
                }.accessibilityLabel("Menu")
                Text("LIFE").font(.system(size: 18, weight: .black))
                Text("2027").font(.system(size: 18, weight: .black)).foregroundStyle(Theme.red)
                Spacer()
                Text(store.archive.name.isEmpty ? "Biaso" : store.archive.name).font(.subheadline).foregroundStyle(.secondary)
                Image(systemName: "person.crop.circle").foregroundStyle(Theme.red).font(.title2)
            }.padding(.horizontal, 12).padding(.vertical, 5)
            Divider()
            Group {
                switch screen {
                case .today: HomeView(navigate: { screen = $0 })
                case .calendar: CalendarView(navigate: { screen = $0 })
                case .fitness: FitnessView()
                case .vinted: VintedView()
                case .diary: DiaryView()
                case .settings: SettingsView()
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }.background(Theme.bg.ignoresSafeArea())
        .alert("Life 2027", isPresented: Binding(get: { store.storageError != nil }, set: { if !$0 { store.storageError = nil } })) {
            Button("OK", role: .cancel) { store.storageError = nil }
        } message: { Text(store.storageError ?? "") }
    }
}
struct EditNavigation<Content: View>: View {
    let title: String
    let save: () -> Void
    var canSave = true
    @ViewBuilder var content: () -> Content
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            content().navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Salva", action: save).disabled(!canSave).fontWeight(.semibold) }
                }
        }
    }
}
func dateBinding(_ value: Binding<String>) -> Binding<Date> {
    Binding(get: { Days.date(value.wrappedValue) ?? Date() }, set: { value.wrappedValue = Days.key($0) })
}
func timeBinding(_ value: Binding<String>) -> Binding<Date> {
    Binding(get: { Days.timeDate(value.wrappedValue) }, set: { value.wrappedValue = Days.time($0) })
}
func isNonempty(_ s: String) -> Bool { !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
