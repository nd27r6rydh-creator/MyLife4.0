import SwiftUI
import UniformTypeIdentifiers

@MainActor final class PlannerStore: ObservableObject {
    @Published private(set) var archive = PlannerArchive()
    @Published var storageError: String?
    private let file: URL
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()
    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = support.appendingPathComponent("Life2027Biaso", isDirectory: true)
        file = folder.appendingPathComponent("planner.json")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: file.path) {
                let bytes = try Data(contentsOf: file)
                do { archive = try JSONDecoder().decode(PlannerArchive.self, from: bytes) }
                catch {
                    try bytes.write(to: folder.appendingPathComponent("recovery-"+newID()+".json"), options: [.atomic,.completeFileProtectionUntilFirstUserAuthentication])
                    storageError = "Archivio non leggibile. Una copia di recupero è stata conservata nell'app."
                }
            }
        } catch { storageError = error.localizedDescription }
    }
    @discardableResult func update(_ change: (inout PlannerArchive) -> Void) -> Bool {
        var candidate = archive
        change(&candidate)
        do {
            try candidate.validate()
            let data = try encoder.encode(candidate)
            try data.write(to: file, options: [.atomic,.completeFileProtectionUntilFirstUserAuthentication])
            archive = candidate
            return true
        } catch { storageError = "Salvataggio non riuscito: "+error.localizedDescription; return false }
    }
    func exportData() throws -> Data { try encoder.encode(archive) }
    func previewImport(_ bytes: Data) throws -> PlannerArchive {
        guard bytes.count <= 10_000_000 else { throw PlannerError.invalid("Il file supera 10 MB.") }
        return try JSONDecoder().decode(PlannerArchive.self, from: bytes)
    }
    func importArchive(_ incoming: PlannerArchive) {
        do {
            try incoming.validate()
            let old = try exportData()
            let recovery = file.deletingLastPathComponent().appendingPathComponent("prima-import-"+newID()+".json")
            try old.write(to: recovery, options: [.atomic,.completeFileProtectionUntilFirstUserAuthentication])
            update { $0 = incoming }
        } catch { storageError = "Importazione non riuscita: "+error.localizedDescription }
    }
    func updateTask(_ task: LifeTask) { update { a in
        if let i = a.tasks.firstIndex(where: { $0.id == task.id }) { a.tasks[i] = task } else { a.tasks.append(task) }
    }}
    func updateEvent(_ event: LifeEvent) { update { a in
        if let i = a.events.firstIndex(where: { $0.id == event.id }) { a.events[i] = event } else { a.events.append(event) }
    }}
    func updateProduct(_ product: VintedProduct) { update { a in
        if let i = a.vintedProducts.firstIndex(where: { $0.id == product.id }) { a.vintedProducts[i] = product } else { a.vintedProducts.append(product) }
    }}
    func updateNote(_ note: LifeNote) { update { a in
        if let i = a.notes.firstIndex(where: { $0.id == note.id }) { a.notes[i] = note } else { a.notes.append(note) }
    }}
    @discardableResult func updateSession(_ session: GymSession) -> Bool { update { a in
        if let i = a.gymSessions.firstIndex(where: { $0.id == session.id }) { a.gymSessions[i] = session } else { a.gymSessions.append(session) }
    }}
    func setJournal(_ text: String, date: String) { update { a in
        var entry = a.daily[date] ?? DailyEntry(); entry.journal = text; a.daily[date] = entry
    }}
    func setDaily(date: String, change: (inout DailyEntry) -> Void) { update { a in
        var entry = a.daily[date] ?? DailyEntry(); change(&entry); a.daily[date] = entry
    }}
}
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw PlannerError.invalid("File non leggibile.") }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
