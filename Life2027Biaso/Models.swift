import Foundation

func newID() -> String { UUID().uuidString.lowercased() }

// The native app uses the same date and record formats as the Biaso web backup.
enum Days {
    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        c.locale = Locale(identifier: "it_IT")
        c.timeZone = .current
        return c
    }
    static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.calendar = calendar
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = format
        f.isLenient = false
        return f
    }
    static func key(_ d: Date = Date()) -> String { formatter("yyyy-MM-dd").string(from: d) }
    static func date(_ key: String) -> Date? {
        guard key.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil,
              let d = formatter("yyyy-MM-dd").date(from: key), self.key(d) == key else { return nil }
        return d
    }
    static func time(_ d: Date) -> String { formatter("HH:mm").string(from: d) }
    static func timeDate(_ clock: String) -> Date { formatter("HH:mm").date(from: clock) ?? Date() }
    static func validTime(_ s: String) -> Bool {
        s.isEmpty || s.range(of: #"^([01]\d|2[0-3]):[0-5]\d$"#, options: .regularExpression) != nil
    }
    static func label(_ d: Date, _ format: String) -> String {
        let f = DateFormatter()
        f.calendar = calendar
        f.locale = Locale(identifier: "it_IT")
        f.dateFormat = format
        return f.string(from: d)
    }
    static func label(_ key: String, _ format: String = "d MMM yyyy") -> String {
        date(key).map { label($0, format) } ?? key
    }
    static func move(_ d: Date, days: Int) -> Date { calendar.date(byAdding: .day, value: days, to: d) ?? d }
    static func monthMove(_ d: Date, _ delta: Int) -> Date {
        let c = calendar
        let first = c.dateInterval(of: .month, for: d)?.start ?? d
        guard let next = c.date(byAdding: .month, value: delta, to: first),
              let range = c.range(of: .day, in: .month, for: next) else { return d }
        return move(next, days: min(c.component(.day, from: d), range.count) - 1)
    }
    static func monthGrid(_ selected: Date) -> [Date] {
        let c = calendar
        guard let first = c.dateInterval(of: .month, for: selected)?.start,
              let count = c.range(of: .day, in: .month, for: first)?.count else { return [] }
        let offset = (c.component(.weekday, from: first) + 5) % 7
        let n = ((offset + count + 6) / 7) * 7
        return (0..<n).map { move(first, days: $0 - offset) }
    }
}

struct LifeTask: Codable, Identifiable, Equatable {
    var id = newID()
    var title = ""
    var date = Days.key()
    var category = "Progetti"
    var priority = false
    var done = false
}
struct LifeEvent: Codable, Identifiable, Equatable {
    var id = newID()
    var title = ""
    var date = Days.key()
    var time = ""
    var end = ""
    var category = "Progetti"
    var notes = ""
}
struct LifeNote: Codable, Identifiable, Equatable {
    var id = newID()
    var title = ""
    var desc = ""
}
struct FreeWorkout: Codable, Identifiable, Equatable {
    var id = newID()
    var title = ""
    var date = Days.key()
    var minutes = 30
    var notes = ""
}
struct DailyEntry: Codable, Equatable {
    var water: Double = 0
    var sleep: Double = 0
    var reading: Double = 0
    var mood: Double = 0
    var energy: Double = 0
    var habits: [String: Bool] = [:]
    var journal = ""
}
struct VintedProduct: Codable, Identifiable, Equatable {
    var id = newID()
    var title = ""
    var brand = ""
    var category = ""
    var size = ""
    var condition = ""
    var sku = ""
    var supplier = ""
    var purchaseDate = ""
    var cost: Double = 0
    var extraCost: Double = 0
    var askPrice: Double = 0
    var publishDate = ""
    var publishTime = ""
    var publishedAt = ""
    var notes = ""
    var soldAt = ""
    var salePrice: Double = 0
    var saleCost: Double = 0
    var shipped = false
    var delivered = false
    var isSold: Bool { !soldAt.isEmpty }
    var profit: Double { isSold ? salePrice - cost - extraCost - saleCost : 0 }
    var status: String {
        if isSold { return delivered ? "Consegnato" : shipped ? "Spedito" : "Venduto" }
        if !publishedAt.isEmpty { return "Pubblicato" }
        return publishDate.isEmpty ? "Da pubblicare" : "Programmato"
    }
}

struct GymSet: Codable, Identifiable, Equatable {
    var id = newID()
    var weight = ""
    var reps = ""
}
struct GymExercise: Codable, Identifiable, Equatable {
    var id = newID()
    var name: String
    var target: String
    var rest: Int
    // Optional for compatibility with existing iPhone and web backups.
    var plannedSets: Int? = nil
    var done = false
    var sets: [GymSet] = [GymSet(), GymSet()]
    var actualSets: Int { sets.filter { !$0.reps.isEmpty }.count }
    var plannedSetCount: Int { plannedSets ?? 2 }
    var targetText: String { "\(plannedSetCount)×\(target) · Recupero \(rest) min" }
}
struct GymSession: Codable, Identifiable, Equatable {
    var id = newID()
    var templateId: Int
    var date = Days.key()
    var status = "draft"
    var minutes = ""
    var notes = ""
    var exercises: [GymExercise]
    var doneCount: Int { exercises.filter(\.done).count }
    var totalSets: Int { exercises.reduce(0) { $0 + $1.actualSets } }
    var completed: Bool { status == "completed" }
    func matches(_ t: WorkoutTemplate) -> Bool {
        templateId == t.id && exercises.count == t.exercises.count &&
        zip(exercises, t.exercises).allSatisfy { pair in pair.0.name == pair.1.name && pair.0.target == pair.1.target && pair.0.rest == pair.1.rest && pair.0.plannedSetCount == pair.1.series }
    }
}
struct ExercisePrescription: Codable, Identifiable, Equatable {
    var id = newID()
    var name: String
    var target: String
    var rest: Int
    var series: Int = 2
    func exercise() -> GymExercise {
        GymExercise(name: name, target: target, rest: rest, plannedSets: series,
                    sets: (0..<max(1, min(30, series))).map { _ in GymSet() })
    }
    var normalized: ExercisePrescription {
        var copy = self
        copy.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.target = normalizedRepTarget(target)
        return copy
    }
    var valid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        name.count <= 250 && validRepTarget(normalizedRepTarget(target)) &&
        (1...30).contains(series) && [2,3].contains(rest)
    }
}
struct WorkoutTemplate: Codable, Identifiable, Equatable {
    let id: Int
    let group: String
    var exercises: [ExercisePrescription]
    var normalized: WorkoutTemplate {
        var copy = self
        copy.exercises = exercises.map(\.normalized)
        return copy
    }
    var valid: Bool {
        (1...4).contains(id) && exercises.count <= 32 &&
        Set(exercises.map(\.id)).count == exercises.count &&
        exercises.allSatisfy(\.valid)
    }
    func session() -> GymSession { GymSession(templateId: id, exercises: exercises.map { $0.exercise() }) }
    static func p(_ n: String, _ t: String, _ r: Int) -> ExercisePrescription { .init(name: n, target: t, rest: r) }
    static let all: [WorkoutTemplate] = [
        .init(id: 1, group: "Petto · Bicipiti · Addome", exercises: [
            p("Chest press inclinata","8–12",3), p("Chest press piana","8–12",3), p("Pec fly","10–15",2),
            p("Curl manubri panca 45°","8–12",2), p("Panca Scott EZ","8–12",2), p("Crunch al cavo","12–15",2), p("Leg raise","10–15",2)
        ]),
        .init(id: 2, group: "Schiena · Spalle · Tricipiti", exercises: [
            p("Lat machine presa larga","8–12",3), p("Pulley","8–12",3), p("Lento multipower 80°","8–12",3),
            p("Alzate laterali al cavo","12–15",2), p("Reverse pec deck","12–15",2), p("Overhead al cavo","10–12",2), p("Pushdown triangolo","10–12",2)
        ]),
        .init(id: 3, group: "Petto · Bicipiti · Addome", exercises: [
            p("Chest press inclinata","8–12",3), p("Pec fly","10–15",2), p("Panca Scott EZ","8–12",2),
            p("Curl manubri panca 45°","8–12",2), p("Hammer curl panca 80°","10–12",2), p("Crunch al cavo","12–15",2), p("Leg raise","10–15",2)
        ]),
        .init(id: 4, group: "Schiena · Spalle · Tricipiti", exercises: [
            p("Lat machine presa triangolo","8–12",3), p("T-bar row con supporto","8–12",3), p("Pulley","8–12",3),
            p("Alzate laterali al cavo","12–15",2), p("Reverse pec deck","12–15",2), p("Overhead al cavo","10–12",2), p("Pushdown triangolo","10–12",2)
        ])
    ]
    static func get(_ id: Int) -> WorkoutTemplate { all.first { $0.id == id } ?? all[0] }
}

// Unknown top-level sections from the existing site are retained when importing or exporting.
enum JSONValue: Codable, Equatable {
    case null, boolean(Bool), number(Double), string(String), array([JSONValue]), object([String:JSONValue])
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let x = try? c.decode(Bool.self) { self = .boolean(x) }
        else if let x = try? c.decode(Double.self) { self = .number(x) }
        else if let x = try? c.decode(String.self) { self = .string(x) }
        else if let x = try? c.decode([JSONValue].self) { self = .array(x) }
        else { self = .object(try c.decode([String:JSONValue].self)) }
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .boolean(let x): try c.encode(x)
        case .number(let x): try c.encode(x)
        case .string(let x): try c.encode(x)
        case .array(let x): try c.encode(x)
        case .object(let x): try c.encode(x)
        }
    }
    var objectValue: [String:JSONValue]? { if case .object(let x) = self { return x }; return nil }
    var arrayValue: [JSONValue]? { if case .array(let x) = self { return x }; return nil }
    var stringValue: String? { if case .string(let x) = self { return x }; return nil }
}
enum PlannerError: LocalizedError {
    case invalid(String)
    var errorDescription: String? { if case .invalid(let message) = self { return message }; return nil }
}

struct PlannerArchive: Codable {
    var version = 1
    var name = "Biaso"
    var tasks: [LifeTask] = []
    var events: [LifeEvent] = []
    var workouts: [FreeWorkout] = []
    var gymSessions: [GymSession] = []
    // Only user-edited plans are stored; untouched plans use the original defaults.
    var customTemplates: [WorkoutTemplate] = []
    var vintedProducts: [VintedProduct] = []
    var daily: [String:DailyEntry] = [:]
    var notes: [LifeNote] = []
    var retained: [String:JSONValue] = [
        "habits": .array([]), "goals": .array([]), "study": .array([]), "exams": .array([]), "transactions": .array([]),
        "wheel": .object(Dictionary(uniqueKeysWithValues: ["Salute","Studio","Lavoro","Finanze","Relazioni","Crescita","Tempo libero","Riposo"].map { ($0, JSONValue.number(5)) }))
    ]
    init() {}
    static let known = ["version","name","tasks","events","workouts","gymSessions","customTemplates","vintedProducts","daily","notes"]
    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode([String:JSONValue].self)
        func read<T: Decodable>(_ key: String, _ type: T.Type, default fallback: T? = nil) throws -> T {
            guard let item = raw[key] else {
                if let fallback = fallback { return fallback }
                throw PlannerError.invalid("Campo mancante: \(key)")
            }
            return try JSONDecoder().decode(type, from: JSONEncoder().encode(item))
        }
        version = try read("version", Int.self)
        guard version == 1 else { throw PlannerError.invalid("Versione di backup non supportata.") }
        name = try read("name", String.self)
        tasks = try read("tasks", [LifeTask].self)
        events = try read("events", [LifeEvent].self)
        workouts = try read("workouts", [FreeWorkout].self)
        gymSessions = try read("gymSessions", [GymSession].self, default: [])
        customTemplates = try read("customTemplates", [WorkoutTemplate].self, default: [])
        vintedProducts = try read("vintedProducts", [VintedProduct].self, default: [])
        daily = try read("daily", [String:DailyEntry].self)
        notes = try read("notes", [LifeNote].self)
        retained = raw.filter { !Self.known.contains($0.key) }
        let defaults = PlannerArchive().retained
        for (k,v) in defaults where retained[k] == nil { retained[k] = v }
        try validate()
    }
    func encode(to encoder: Encoder) throws {
        var raw = retained
        func put<T: Encodable>(_ key: String, _ item: T) throws {
            raw[key] = try JSONDecoder().decode(JSONValue.self, from: JSONEncoder().encode(item))
        }
        try put("version",version); try put("name",name); try put("tasks",tasks); try put("events",events)
        try put("workouts",workouts); try put("gymSessions",gymSessions); try put("customTemplates",customTemplates); try put("vintedProducts",vintedProducts)
        try put("daily",daily); try put("notes",notes)
        var c = encoder.singleValueContainer()
        try c.encode(raw)
    }
    func validate() throws {
        func unique(_ ids: [String]) -> Bool {
            Set(ids).count == ids.count && ids.allSatisfy { $0.range(of: #"^[a-zA-Z0-9_-]{1,100}$"#, options: .regularExpression) != nil }
        }
        func title(_ v: String) -> Bool { !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        func day(_ v: String) -> Bool { Days.date(v) != nil }
        func optionalDay(_ v: String) -> Bool { v.isEmpty || day(v) }
        func goodNumber(_ v: Double) -> Bool { v.isFinite && v >= 0 }
        let error = PlannerError.invalid("Il backup contiene campi, date o identificativi non validi.")
        guard name.count <= 250, unique(tasks.map(\.id)), tasks.allSatisfy({ title($0.title) && day($0.date) }) else { throw error }
        guard unique(events.map(\.id)), events.allSatisfy({ title($0.title) && day($0.date) && Days.validTime($0.time) && Days.validTime($0.end) }) else { throw error }
        guard unique(workouts.map(\.id)), workouts.allSatisfy({ title($0.title) && day($0.date) && $0.minutes > 0 }) else { throw error }
        guard unique(notes.map(\.id)), notes.allSatisfy({ title($0.title) }) else { throw error }
        guard unique(vintedProducts.map(\.id)) else { throw error }
        for p in vintedProducts {
            guard title(p.title), [p.purchaseDate,p.publishDate,p.publishedAt,p.soldAt].allSatisfy(optionalDay),
                  Days.validTime(p.publishTime), [p.cost,p.extraCost,p.askPrice,p.salePrice,p.saleCost].allSatisfy(goodNumber) else { throw error }
        }
        for (key, entry) in daily {
            guard day(key), [entry.water,entry.sleep,entry.reading,entry.mood,entry.energy].allSatisfy(goodNumber) else { throw error }
        }
        guard customTemplates.count <= 4, Set(customTemplates.map(\.id)).count == customTemplates.count,
              customTemplates.allSatisfy({ $0.valid && $0.group == WorkoutTemplate.get($0.id).group &&
                   $0.exercises.allSatisfy({ validRepTarget($0.target) }) && unique($0.exercises.map(\.id)) }) else { throw error }
        guard gymSessions.count <= 3000, unique(gymSessions.map(\.id)) else { throw error }
        for s in gymSessions {
            guard [1,2,3,4].contains(s.templateId), day(s.date), ["draft","completed"].contains(s.status),
                  s.minutes.isEmpty || validWhole(s.minutes, max:600), s.notes.count <= 10000,
                  !s.exercises.isEmpty, s.exercises.count <= 32, unique(s.exercises.map(\.id)) else { throw error }
            for x in s.exercises {
                guard title(x.name), x.name.count <= 250, x.target.range(of: #"^\d+–\d+$"#, options: .regularExpression) != nil,
                      [2,3].contains(x.rest), (1...30).contains(x.plannedSetCount), x.sets.count <= 30, unique(x.sets.map(\.id)) else { throw error }
                for set in x.sets {
                    guard validWeight(set.weight), set.reps.isEmpty || validWhole(set.reps,max:999) else { throw error }
                }
            }
        }
    }
    func template(for id: Int) -> WorkoutTemplate {
        customTemplates.first(where: { $0.id == id }) ?? WorkoutTemplate.get(id)
    }
    // Never rewrite completed sessions or drafts: they are historical snapshots.
    mutating func setTemplate(_ template: WorkoutTemplate) {
        let value = template.normalized
        if let i = customTemplates.firstIndex(where: { $0.id == value.id }) {
            customTemplates[i] = value
        } else {
            customTemplates.append(value)
        }
    }
    func currentDraft(_ template: WorkoutTemplate) -> GymSession? {
        gymSessions.last { !$0.completed && $0.matches(template) }
    }
    func previousSets(for exercise: String, excluding id: String?) -> [GymSet] {
        gymSessions.filter { $0.completed && $0.id != id }.sorted { ($0.date,$0.id) > ($1.date,$1.id) }
            .compactMap { $0.exercises.first { $0.name == exercise && $0.actualSets > 0 } }.first?
            .sets.filter { !$0.reps.isEmpty } ?? []
    }
}
func normalizedRepTarget(_ value: String) -> String {
    let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: " ", with: "")
        .replacingOccurrences(of: "-", with: "–")
        .replacingOccurrences(of: "—", with: "–")
    return validWhole(text, max:999) ? text + "–" + text : text
}
func validRepTarget(_ value: String) -> Bool {
    let values = value.split(separator: "–", omittingEmptySubsequences: false)
    guard values.count == 2, let low = Int(values[0]), let high = Int(values[1]),
          validWhole(String(values[0]), max:999), validWhole(String(values[1]), max:999) else { return false }
    return low <= high
}
func validWeight(_ value: String) -> Bool {
    value.isEmpty || (value.range(of: #"^\d+(?:\.\d+)?$"#, options: .regularExpression) != nil &&
                       value.count <= 20 && (Double(value).map { $0.isFinite && $0 >= 0 && $0 <= 2000 } ?? false))
}
func validWhole(_ value: String, max: Int) -> Bool {
    value.range(of: #"^\d+$"#, options: .regularExpression) != nil && (Int(value).map { $0 >= 1 && $0 <= max } ?? false)
}
func normalizedNumber(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".") }
func euro(_ value: Double) -> String {
    let f = NumberFormatter()
    f.numberStyle = .currency
    f.locale = Locale(identifier: "it_IT")
    f.currencyCode = "EUR"
    return f.string(from: NSNumber(value: value)) ?? String(format: "%.2f €",value)
}
