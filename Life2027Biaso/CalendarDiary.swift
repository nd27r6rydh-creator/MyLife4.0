import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: PlannerStore
    let navigate: (Screen) -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Oggi").font(.largeTitle.bold())
                Text(Days.label(Date(), "EEEE d MMMM").capitalized).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    shortcut(.fitness, title: "Allenati", icon: "dumbbell")
                    shortcut(.vinted, title: "Vinted", icon: "shippingbox")
                }
                AgendaDay(date: Days.key(), navigate: navigate)
            }.padding(16)
        }
    }
    func shortcut(_ screen: Screen, title: String, icon: String) -> some View {
        Button { navigate(screen) } label: {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: icon).foregroundStyle(Theme.red).font(.title2)
                Text(title).font(.headline).foregroundStyle(.white)
            }.panel()
        }.buttonStyle(.plain)
    }
}
struct CalendarView: View {
    @EnvironmentObject var store: PlannerStore
    @State private var date = Date()
    let navigate: (Screen) -> Void
    let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 7)
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Calendario").font(.largeTitle.bold()); Spacer()
                    Button("Oggi") { date = Date() }.font(.subheadline)
                }
                VStack(spacing: 12) {
                    HStack {
                        Button { date = Days.monthMove(date, -1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 38) }
                        Spacer()
                        Text(Days.label(date, "MMMM yyyy").capitalized).font(.headline)
                        Spacer()
                        Button { date = Days.monthMove(date, 1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 38) }
                    }
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(["L","M","M ","G","V","S","D"], id: \.self) { s in Text(s).font(.caption.bold()).foregroundStyle(.secondary) }
                        ForEach(Days.monthGrid(date), id: \.self) { day in
                            let key = Days.key(day)
                            let isSelected = Days.key(date) == key
                            let inMonth = Days.calendar.isDate(day, equalTo: date, toGranularity: .month)
                            Button { date = day } label: {
                                VStack(spacing: 5) {
                                    Text(Days.label(day, "d")).font(.system(size: 16, weight: isSelected ? .bold : .medium))
                                    Circle().fill(hasItems(key) ? (isSelected ? Color.white : Theme.red) : Color.clear).frame(width: 5,height: 5)
                                }.foregroundStyle(isSelected ? Color.white : inMonth ? Color.white : Color.secondary)
                                    .frame(maxWidth: .infinity).frame(height: 44)
                                    .background(isSelected ? Theme.red : key == Days.key() ? Theme.raised : Color.clear, in: RoundedRectangle(cornerRadius: 10))
                            }.buttonStyle(.plain)
                        }
                    }
                }.panel()
                AgendaDay(date: Days.key(date), navigate: navigate)
                    .id(Days.key(date))
            }.padding(16)
        }
    }
    func hasItems(_ key: String) -> Bool {
        let a = store.archive
        return a.events.contains { $0.date == key } || a.tasks.contains { $0.date == key } ||
        a.gymSessions.contains { $0.date == key } || a.workouts.contains { $0.date == key } ||
        a.vintedProducts.contains { $0.publishDate == key && !$0.isSold && $0.publishedAt.isEmpty }
    }
}
struct AgendaDay: View {
    @EnvironmentObject var store: PlannerStore
    let date: String
    let navigate: (Screen) -> Void
    @State private var eventEdit: LifeEvent?
    @State private var taskEdit: LifeTask?
    @State private var productEdit: VintedProduct?
    var events: [LifeEvent] { store.archive.events.filter { $0.date == date }.sorted { ($0.time.isEmpty ? "99" : $0.time) < ($1.time.isEmpty ? "99" : $1.time) } }
    var tasks: [LifeTask] { store.archive.tasks.filter { $0.date == date } }
    var publications: [VintedProduct] { store.archive.vintedProducts.filter { $0.publishDate == date && !$0.isSold && $0.publishedAt.isEmpty }.sorted { $0.publishTime < $1.publishTime } }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(Days.label(date, "EEEE d MMMM").capitalized).font(.headline)
                Spacer()
                Menu {
                    Button("Impegno") { eventEdit = LifeEvent(date: date) }
                    Button("Attività") { taskEdit = LifeTask(date: date) }
                    Button("Prodotto Vinted") { productEdit = VintedProduct(publishDate: date) }
                } label: { Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(Theme.red) }
            }
            Text("Impegni").font(.subheadline.bold()).foregroundStyle(.secondary)
            if events.isEmpty { EmptyState(message: "Nessun impegno") }
            ForEach(events) { e in
                Button { eventEdit = e } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(e.title).font(.headline)
                            Text(e.time.isEmpty ? "Senza orario" : e.time + (e.end.isEmpty ? "" : " – " + e.end)).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }.foregroundStyle(.white).panel()
                }.buttonStyle(.plain)
            }
            HStack { Text("Da fare").font(.subheadline.bold()).foregroundStyle(.secondary); Spacer(); Text("\(tasks.filter(\.done).count)/\(tasks.count)").font(.caption).foregroundStyle(.secondary) }
            if tasks.isEmpty { EmptyState(message: "Nessuna attività") }
            ForEach(tasks) { task in
                HStack(spacing: 4) {
                    Button {
                        var edited = task; edited.done.toggle(); store.updateTask(edited)
                    } label: { CheckIcon(checked: task.done) }.buttonStyle(.plain)
                    Button { taskEdit = task } label: {
                        HStack {
                            Text(task.title).strikethrough(task.done).foregroundStyle(task.done ? Color.secondary : Color.white)
                            Spacer()
                            if task.priority { Image(systemName: "flag.fill").foregroundStyle(Theme.red) }
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }.padding(.trailing, 13).background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            }
            if !publications.isEmpty {
                Text("Pubblicazioni Vinted").font(.subheadline.bold()).foregroundStyle(.secondary)
                ForEach(publications) { p in
                    Button { productEdit = p } label: { HStack { Image(systemName: "shippingbox").foregroundStyle(Theme.red); Text(p.title); Spacer(); Text(p.publishTime.isEmpty ? "—" : p.publishTime).font(.caption) }.foregroundStyle(.white).panel() }.buttonStyle(.plain)
                }
            }
            let logs = store.archive.gymSessions.filter { $0.date == date }
            let free = store.archive.workouts.filter { $0.date == date }
            if !logs.isEmpty || !free.isEmpty {
                Text("Fitness").font(.subheadline.bold()).foregroundStyle(.secondary)
                ForEach(logs) { s in Button { navigate(.fitness) } label: { HStack { Text("Allenamento \(s.templateId)"); Spacer(); Text(s.completed ? "Concluso" : "In corso").font(.caption) }.foregroundStyle(.white).panel() }.buttonStyle(.plain) }
                ForEach(free) { s in Button { navigate(.fitness) } label: { Text(s.title + " · \(s.minutes) min").foregroundStyle(.white).panel() }.buttonStyle(.plain) }
            }
        }
        .sheet(item: $eventEdit) { EventEditor(item: $0) }
        .sheet(item: $taskEdit) { TaskEditor(item: $0) }
        .sheet(item: $productEdit) { ProductEditor(item: $0) }
    }
}
struct TaskEditor: View {
    @EnvironmentObject var store: PlannerStore
    @Environment(\.dismiss) var dismiss
    @State var item: LifeTask
    @State private var confirm = false
    var body: some View {
        EditNavigation(title: "Attività", save: {
            if store.update({ a in
                if let i = a.tasks.firstIndex(where: { $0.id == item.id }) { a.tasks[i] = item } else { a.tasks.append(item) }
            }) { dismiss() }
        }, canSave: isNonempty(item.title)) {
            Form {
                TextField("Titolo", text: $item.title)
                DatePicker("Data", selection: dateBinding($item.date), displayedComponents: .date)
                TextField("Categoria", text: $item.category)
                Toggle("Priorità", isOn: $item.priority)
                Toggle("Completata", isOn: $item.done)
                if store.archive.tasks.contains(where: { $0.id == item.id }) { Button("Elimina", role: .destructive) { confirm = true } }
            }
        }.confirmationDialog("Eliminare l'attività?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) { if store.update({ $0.tasks.removeAll { $0.id == item.id } }) { dismiss() } }
        }
    }
}
struct EventEditor: View {
    @EnvironmentObject var store: PlannerStore
    @Environment(\.dismiss) var dismiss
    @State var item: LifeEvent
    @State private var confirm = false
    var hasTime: Binding<Bool> { Binding(get: { !item.time.isEmpty }, set: { v in item.time = v ? "09:00" : ""; if !v { item.end = "" } }) }
    var hasEnd: Binding<Bool> { Binding(get: { !item.end.isEmpty }, set: { item.end = $0 ? "10:00" : "" }) }
    var body: some View {
        EditNavigation(title: "Impegno", save: {
            if store.update({ a in
                if let i = a.events.firstIndex(where: { $0.id == item.id }) { a.events[i] = item } else { a.events.append(item) }
            }) { dismiss() }
        }, canSave: isNonempty(item.title) && (item.end.isEmpty || item.end >= item.time)) {
            Form {
                TextField("Titolo", text: $item.title)
                DatePicker("Data", selection: dateBinding($item.date), displayedComponents: .date)
                Toggle("Con orario", isOn: hasTime)
                if !item.time.isEmpty {
                    DatePicker("Inizio", selection: timeBinding($item.time), displayedComponents: .hourAndMinute)
                    Toggle("Imposta fine", isOn: hasEnd)
                    if !item.end.isEmpty { DatePicker("Fine", selection: timeBinding($item.end), displayedComponents: .hourAndMinute) }
                }
                TextField("Categoria", text: $item.category)
                TextField("Note", text: $item.notes, axis: .vertical)
                if store.archive.events.contains(where: { $0.id == item.id }) { Button("Elimina", role: .destructive) { confirm = true } }
            }
        }.confirmationDialog("Eliminare l'impegno?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) { if store.update({ $0.events.removeAll { $0.id == item.id } }) { dismiss() } }
        }
    }
}
struct DiaryView: View {
    @EnvironmentObject var store: PlannerStore
    @State private var date = Date()
    @State private var draft = ""
    @State private var note: LifeNote?
    var key: String { Days.key(date) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Diario").font(.largeTitle.bold())
                DatePicker("Giorno", selection: $date, displayedComponents: .date).panel()
                TextEditor(text: $draft).frame(minHeight: 180).scrollContentBackground(.hidden).panel()
                PrimaryButton(title: "Salva diario") { store.setJournal(draft, date: key) }
                HStack { Text("Note").font(.title2.bold()); Spacer(); Button("+ Nuova") { note = LifeNote() } }
                if store.archive.notes.isEmpty { EmptyState(message: "Nessuna nota.") }
                ForEach(store.archive.notes) { n in
                    Button { note = n } label: { VStack(alignment: .leading, spacing: 5) { Text(n.title).font(.headline); Text(n.desc).font(.caption).lineLimit(2).foregroundStyle(.secondary) }.foregroundStyle(.white).panel() }.buttonStyle(.plain)
                }
            }.padding(16)
        }.onAppear { draft = store.archive.daily[key]?.journal ?? "" }
        .onChange(of: key) { newKey in draft = store.archive.daily[newKey]?.journal ?? "" }
        .sheet(item: $note) { NoteEditor(item: $0) }
    }
}
struct NoteEditor: View {
    @EnvironmentObject var store: PlannerStore
    @Environment(\.dismiss) var dismiss
    @State var item: LifeNote
    @State var confirm = false
    var body: some View {
        EditNavigation(title: "Nota", save: {
            if store.update({ a in
                if let i = a.notes.firstIndex(where: { $0.id == item.id }) { a.notes[i] = item } else { a.notes.append(item) }
            }) { dismiss() }
        }, canSave: isNonempty(item.title) && isNonempty(item.desc)) {
            Form {
                TextField("Titolo", text: $item.title)
                TextField("Testo", text: $item.desc, axis: .vertical).lineLimit(5...15)
                if store.archive.notes.contains(where: { $0.id == item.id }) { Button("Elimina", role: .destructive) { confirm = true } }
            }
        }.confirmationDialog("Eliminare la nota?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) { if store.update({ $0.notes.removeAll { $0.id == item.id } }) { dismiss() } }
        }
    }
}
