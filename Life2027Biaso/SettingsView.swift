import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: PlannerStore
    @State private var name = ""
    @State private var showingImport = false
    @State private var showingExport = false
    @State private var export = BackupDocument()
    @State private var pending: PlannerArchive?
    @State private var confirmImport = false
    @State private var message: String?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Impostazioni").font(.largeTitle.bold())
                VStack(alignment: .leading, spacing: 10) {
                    Text("Profilo").font(.headline)
                    TextField("Nome", text: $name).textFieldStyle(.roundedBorder)
                    PrimaryButton(title: "Salva nome") {
                        if store.update({ $0.name = name }) { message = "Nome salvato." }
                    }
                }.panel()
                VStack(alignment: .leading, spacing: 12) {
                    Text("Archivio e backup").font(.headline)
                    Text("I dati sono salvati su questo iPhone. Esporta un backup prima di reinstallare l’app o sostituire i dati.").font(.subheadline).foregroundStyle(.secondary)
                    PrimaryButton(title: "Esporta backup JSON") {
                        do { export = BackupDocument(data: try store.exportData()); showingExport = true }
                        catch { store.storageError = error.localizedDescription }
                    }
                    Button { showingImport = true } label: { Label("Importa backup JSON", systemImage: "square.and.arrow.down").frame(maxWidth: .infinity).padding(12) }
                        .background(Theme.raised, in: RoundedRectangle(cornerRadius: 12))
                }.panel()
                VStack(alignment: .leading, spacing: 12) {
                    Text("Planner online").font(.headline)
                    Text("La sincronizzazione con il sito non è automatica. Puoi trasferire i dati tramite i backup JSON.").font(.subheadline).foregroundStyle(.secondary)
                    if let url = URL(string: "https://life-2027-control-y3xk9.biaso20003.chatgpt.site") {
                        Link(destination: url) { Label("Apri Life 2027 · Biaso", systemImage: "arrow.up.right.square").font(.headline) }
                    }
                }.panel()
                Text("Life 2027 · Biaso • Versione 1.0").font(.caption).foregroundStyle(.secondary)
            }.padding(16)
        }
        .onAppear { name = store.archive.name }
        .fileExporter(isPresented: $showingExport, document: export, contentType: .json, defaultFilename: "Life2027-Biaso-" + Days.key()) { result in
            switch result { case .success: message = "Backup esportato."; case .failure(let e): store.storageError = e.localizedDescription }
        }
        .fileImporter(isPresented: $showingImport, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let accessible = url.startAccessingSecurityScopedResource()
                defer { if accessible { url.stopAccessingSecurityScopedResource() } }
                pending = try store.previewImport(Data(contentsOf: url)); confirmImport = true
            } catch { store.storageError = "Importazione non riuscita: " + error.localizedDescription }
        }
        .alert("Sostituire l'archivio locale?", isPresented: $confirmImport) {
            Button("Annulla", role: .cancel) { pending = nil }
            Button("Importa", role: .destructive) { if let value = pending { store.importArchive(value); name = store.archive.name }; pending = nil }
        } message: { Text("Il backup contiene \(pending?.gymSessions.count ?? 0) sessioni, \(pending?.vintedProducts.count ?? 0) prodotti e \(pending?.events.count ?? 0) impegni. L'app conserva una copia di recupero locale.") }
        .alert("Backup", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: { Text(message ?? "") }
    }
}
