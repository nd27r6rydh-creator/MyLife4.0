import SwiftUI

struct ExerciseEdit: Identifiable {
    let id = newID()
    let sessionID: String?
    let templateID: Int
    let index: Int
    let exercise: GymExercise
    let previous: [GymSet]
}
struct FitnessView: View {
    @EnvironmentObject var store: PlannerStore
    @State private var active = 1
    @State private var selectedID: String?
    @State private var history = false
    @State private var editor: ExerciseEdit?
    @State private var meta: GymSession?
    @State private var finishing = false
    @State private var deleting: GymSession?
    @State private var freeEditor: FreeWorkout?
    @State private var templateEditor: WorkoutTemplate?
    var template: WorkoutTemplate { store.archive.template(for: active) }
    var session: GymSession? {
        if let id = selectedID, let s = store.archive.gymSessions.first(where: { $0.id == id }) { return s }
        return store.archive.currentDraft(template)
    }
    var exercises: [GymExercise] { session?.exercises ?? template.exercises.map { $0.exercise() } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    Text(history ? "Storico fitness" : "Fitness").font(.largeTitle.bold())
                    Spacer()
                    Button(history ? "Scheda" : "Storico") { history.toggle() }
                        .font(.subheadline.weight(.semibold)).padding(10).background(Theme.card, in: Capsule())
                }
                if history { historyContent } else { workoutContent }
            }.padding(16)
        }.scrollDismissesKeyboard(.interactively)
        .sheet(item: $editor) { payload in
            ExerciseEditor(payload: payload) { edited in
                var value: GymSession
                if let sid = payload.sessionID {
                    guard let saved = store.archive.gymSessions.first(where: { $0.id == sid }) else {
                        store.storageError = "Sessione non trovata."; return false
                    }
                    value = saved
                } else {
                    let plan = store.archive.template(for: payload.templateID)
                    value = store.archive.currentDraft(plan) ?? plan.session()
                }
                guard value.exercises.indices.contains(payload.index), value.exercises[payload.index].name == edited.name else { return false }
                var e = edited; e.id = value.exercises[payload.index].id
                value.exercises[payload.index] = e
                return store.updateSession(value)
            }.presentationDetents([.large])
        }
        .sheet(item: $templateEditor) { plan in
            WorkoutTemplateEditor(template: plan, hasDraft: store.archive.currentDraft(plan) != nil) { edited in
                let saved = store.update { $0.setTemplate(edited) }
                if saved { active = edited.id; selectedID = nil }
                return saved
            }
        }
        .sheet(item: $meta) { s in SessionEditor(session: s) }
        .sheet(item: $freeEditor) { s in FreeWorkoutEditor(item: s) }
        .alert("Concludere l'allenamento?", isPresented: $finishing) {
            Button("Annulla", role: .cancel) {}
            Button("Concludi") {
                if var s = session { s.status = "completed"; if store.updateSession(s) { selectedID = s.id } }
            }
        } message: { Text("La sessione sarà aggiunta allo storico, anche se non tutti gli esercizi sono completati.") }
        .alert("Eliminare la sessione?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
            Button("Annulla", role: .cancel) { deleting = nil }
            Button("Elimina", role: .destructive) {
                if let id = deleting?.id { store.update { $0.gymSessions.removeAll { $0.id == id } }; if selectedID == id { selectedID = nil } }
                deleting = nil
            }
        }
    }
    var workoutContent: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 8) {
                ForEach(1...4, id: \.self) { n in
                    Button { active = n; selectedID = nil } label: {
                        Text("\(n)").font(.title2.bold()).frame(maxWidth: .infinity).padding(.vertical, 13)
                            .foregroundStyle(.white).background(active == n ? Theme.red : Theme.card, in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain)
                }
            }
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Allenamento \(active)").font(.title2.bold())
                    Text(template.group).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(exercises.filter(\.done).count)/\(exercises.count)").font(.headline).padding(.horizontal, 11).padding(.vertical, 7)
                    .background(Theme.red, in: RoundedRectangle(cornerRadius: 9))
            }
            if let s = session, selectedID != nil {
                HStack {
                    Text((s.completed ? "Concluso · " : "Sessione salvata · ") + Days.label(s.date))
                    Spacer()
                    Button("Scheda attuale") { selectedID = nil }
                }.font(.caption).panel()
            } else {
                Button { templateEditor = template } label: {
                    HStack {
                        Image(systemName: "square.and.pencil")
                        Text("Modifica scheda").fontWeight(.semibold)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    }.font(.subheadline).foregroundStyle(Theme.red).panel()
                }.buttonStyle(.plain)
            }
            if exercises.isEmpty {
                EmptyState(message: "Nessun esercizio. Tocca Modifica scheda per aggiungerne uno.")
            }
            VStack(spacing: 7) {
                ForEach(exercises.indices, id: \.self) { index in
                    let exercise = exercises[index]
                    HStack(spacing: 5) {
                        Button {
                            var s = session ?? template.session()
                            guard s.exercises.indices.contains(index) else { return }
                            s.exercises[index].done.toggle(); store.updateSession(s)
                        } label: { CheckIcon(checked: exercise.done) }
                        .buttonStyle(.plain).accessibilityLabel(exercise.done ? "Segna da fare" : "Completa")
                        Button {
                            editor = ExerciseEdit(sessionID: session?.id, templateID: active, index: index, exercise: exercise,
                                                  previous: store.archive.previousSets(for: exercise.name, excluding: session?.id))
                        } label: {
                            HStack(spacing: 7) {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(exercise.name).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                                    Text(exercise.targetText).font(.caption).foregroundStyle(.secondary)
                                }.frame(maxWidth: .infinity, alignment: .leading)
                                Rectangle().fill(Theme.raised).frame(width: 1, height: 33)
                                Text(exercise.actualSets > 0 ? "\(exercise.actualSets) serie" : exercise.done ? "Fatto" : "Da fare")
                                    .font(.caption.weight(.medium)).foregroundStyle(.secondary).frame(width: 55)
                            }.contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }.padding(.vertical, 6).padding(.trailing, 7)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            if let s = session { Button { meta = s } label: { Label("Data, durata e note", systemImage: "square.and.pencil") }.padding(.vertical, 4) }
            PrimaryButton(title: session?.completed == true ? "Torna alla scheda" : "Concludi",
                          disabled: session == nil || (session?.completed == false && session?.doneCount == 0 && session?.totalSets == 0)) {
                if session?.completed == true { selectedID = nil } else { finishing = true }
            }
        }
    }
    var historyContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            let finished = store.archive.gymSessions.filter(\.completed)
            HStack {
                VStack(alignment: .leading) { Text("\(finished.count)").font(.title.bold()); Text("Conclusi").font(.caption).foregroundStyle(.secondary) }.panel()
                VStack(alignment: .leading) { Text("\(finished.reduce(0) { $0 + $1.totalSets })").font(.title.bold()); Text("Serie registrate").font(.caption).foregroundStyle(.secondary) }.panel()
            }
            if store.archive.gymSessions.isEmpty { EmptyState(message: "Nessuna sessione registrata.") }
            ForEach(store.archive.gymSessions.sorted { $0.date > $1.date }) { s in
                HStack {
                    Button { active = s.templateId; selectedID = s.id; history = false } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Allenamento \(s.templateId)").font(.headline)
                            Text(Days.label(s.date) + " · " + (s.completed ? "Concluso" : "In corso")).font(.caption)
                            Text("\(s.doneCount)/\(s.exercises.count) esercizi · \(s.totalSets) serie").font(.caption)
                        }.foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(.plain)
                    Button(role: .destructive) { deleting = s } label: { Image(systemName: "trash") }
                }.panel()
            }
            HStack { Text("Allenamenti liberi").font(.headline); Spacer(); Button("+ Registra") { freeEditor = FreeWorkout() } }
            ForEach(store.archive.workouts.sorted { $0.date > $1.date }) { w in
                Button { freeEditor = w } label: {
                    VStack(alignment: .leading) {
                        Text(w.title).font(.headline); Text(Days.label(w.date) + " · \(w.minutes) min").font(.caption).foregroundStyle(.secondary)
                    }.foregroundStyle(.white).panel()
                }.buttonStyle(.plain)
            }
        }
    }
}
// Edit a plan separately from the logged sets of any session.
struct WorkoutTemplateEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: WorkoutTemplate
    @State private var saveError = false
    @State private var confirmation = false
    @State private var scrollToID: String?
    let original: WorkoutTemplate
    let hasDraft: Bool
    let onSave: (WorkoutTemplate) -> Bool

    init(template: WorkoutTemplate, hasDraft: Bool, onSave: @escaping (WorkoutTemplate) -> Bool) {
        original = template
        self.hasDraft = hasDraft
        self.onSave = onSave
        _draft = State(initialValue: template)
    }

    private func save() {
        if onSave(draft.normalized) { dismiss() } else { saveError = true }
    }
    private func add() {
        guard draft.exercises.count < 32 else { return }
        let item = ExercisePrescription(name: "", target: "8–12", rest: 2)
        draft.exercises.append(item)
        scrollToID = item.id
    }
    private func move(_ id: String, by offset: Int) {
        guard let i = draft.exercises.firstIndex(where: { $0.id == id }),
              draft.exercises.indices.contains(i + offset) else { return }
        draft.exercises.swapAt(i, i + offset)
    }
    private func requestSave() {
        if hasDraft && draft.normalized != original { confirmation = true }
        else { save() }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(original.group).font(.subheadline).foregroundStyle(.secondary)
                        HStack {
                            Text("\(draft.exercises.count) esercizi").font(.headline)
                            Spacer()
                            Text("\(draft.exercises.reduce(0) { $0 + $1.series }) serie previste")
                                .font(.subheadline).foregroundStyle(.secondary)
                            Button(action: add) { Image(systemName: "plus.circle.fill").font(.title2) }
                                .disabled(draft.exercises.count >= 32).accessibilityLabel("Aggiungi esercizio")
                        }
                        if hasDraft {
                            Text("La sessione già iniziata conserva tutti i dati nello storico. Le modifiche si applicano alla scheda attuale e ai prossimi allenamenti.")
                                .font(.caption).foregroundStyle(.secondary).panel()
                        }
                        if draft.exercises.isEmpty {
                            EmptyState(message: "La scheda è vuota: aggiungi il primo esercizio.")
                        }
                        ForEach($draft.exercises) { $item in
                            let itemID = item.id
                            let index = draft.exercises.firstIndex(where: { $0.id == itemID }) ?? 0
                            PrescriptionRow(item: $item, index: index, count: draft.exercises.count,
                                            moveUp: { move(itemID, by: -1) },
                                            moveDown: { move(itemID, by: 1) },
                                            remove: { draft.exercises.removeAll { $0.id == itemID } })
                                .id(itemID)
                        }
                        Button(action: add) {
                            Label("Aggiungi esercizio", systemImage: "plus.circle.fill")
                                .font(.headline).foregroundStyle(Theme.red)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                        }.buttonStyle(.plain).disabled(draft.exercises.count >= 32)
                        PrimaryButton(title: "Salva scheda", disabled: !draft.valid) { requestSave() }
                    }.padding(16)
                }.scrollDismissesKeyboard(.interactively)
                    .onChange(of: scrollToID) { id in
                        if let id = id { withAnimation { proxy.scrollTo(id, anchor: .center) } }
                    }
                    .background(Theme.bg)
            }
            .navigationTitle("Modifica allenamento \(original.id)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salva") { requestSave() }.disabled(!draft.valid)
                }
            }
        }
        .confirmationDialog("Aggiornare la scheda?", isPresented: $confirmation, titleVisibility: .visible) {
            Button("Salva nuova scheda") { save() }
            Button("Annulla", role: .cancel) {}
        } message: { Text("La sessione in corso rimarrà nello storico, con tutte le serie già inserite.") }
        .alert("Salvataggio non riuscito", isPresented: $saveError) { Button("OK", role: .cancel) {} }
    }
}

private struct PrescriptionRow: View {
    @Binding var item: ExercisePrescription
    let index: Int
    let count: Int
    let moveUp: () -> Void
    let moveDown: () -> Void
    let remove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("Esercizio \(index + 1)").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Button(action: moveUp) { Image(systemName: "chevron.up").frame(width: 30, height: 32) }
                    .buttonStyle(.plain).disabled(index == 0).accessibilityLabel("Sposta in alto")
                Button(action: moveDown) { Image(systemName: "chevron.down").frame(width: 30, height: 32) }
                    .buttonStyle(.plain).disabled(index >= count - 1).accessibilityLabel("Sposta in basso")
                Button(role: .destructive, action: remove) {
                    Image(systemName: "trash").foregroundStyle(Theme.red).frame(width: 34, height: 32)
                }.buttonStyle(.plain).accessibilityLabel("Elimina esercizio")
            }
            TextField("Nome esercizio", text: $item.name)
                .font(.headline).textFieldStyle(.roundedBorder)
                .accessibilityLabel("Nome esercizio")
            Stepper("Serie previste: \(item.series)", value: $item.series, in: 1...30)
                .font(.subheadline)
            HStack {
                Text("Ripetizioni").font(.subheadline)
                Spacer()
                TextField("8–12", text: $item.target)
                    .multilineTextAlignment(.center).textFieldStyle(.roundedBorder)
                    .frame(width: 100).autocorrectionDisabled()
            }
            HStack {
                Text("Recupero").font(.subheadline)
                Spacer()
                Picker("Recupero", selection: $item.rest) {
                    Text("2 min").tag(2)
                    Text("3 min").tag(3)
                }.pickerStyle(.segmented).frame(width: 150)
            }
            if !item.valid {
                Text("Inserisci un nome e ripetizioni valide (es. 8-12 o 10).")
                    .font(.caption).foregroundStyle(Theme.red)
            }
        }.panel()
    }
}

struct ExerciseEditor: View {
    let payload: ExerciseEdit
    let onSave: (GymExercise) -> Bool
    @State private var draft: GymExercise
    @Environment(\.dismiss) private var dismiss
    @State private var error = false
    init(payload: ExerciseEdit, onSave: @escaping (GymExercise) -> Bool) {
        self.payload = payload; self.onSave = onSave; _draft = State(initialValue: payload.exercise)
    }
    var valid: Bool {
        draft.sets.allSatisfy { validWeight(normalizedNumber($0.weight)) && ($0.reps.isEmpty || validWhole(normalizedNumber($0.reps), max: 999)) }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(draft.name).font(.title.bold())
                    Text(draft.targetText).foregroundStyle(.secondary)
                    if !payload.previous.isEmpty {
                        Text("Ultima volta: " + payload.previous.map { ($0.weight.isEmpty ? "" : $0.weight + " kg × ") + $0.reps }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    HStack { Text("Serie").font(.caption).frame(width: 35); Text("Peso (kg)").frame(maxWidth: .infinity); Text("Rep").frame(maxWidth: .infinity); Color.clear.frame(width: 24,height: 1) }.font(.subheadline.bold())
                    ForEach($draft.sets) { $s in
                        let setID = s.id
                        let i = draft.sets.firstIndex { $0.id == setID } ?? 0
                        HStack(spacing: 5) {
                            Text("\(i+1)").font(.caption).foregroundStyle(.secondary).frame(width: 31)
                            NumberStepper(value: $s.weight, weight: true)
                            NumberStepper(value: $s.reps, weight: false)
                            Button { draft.sets.removeAll { $0.id == setID } } label: { Image(systemName: "xmark.circle").font(.title3) }.frame(width: 24)
                        }
                    }
                    Button { draft.sets.append(GymSet()) } label: {
                        Label("Serie", systemImage: "plus").frame(maxWidth: .infinity).padding(10)
                            .overlay(RoundedRectangle(cornerRadius: 11).stroke(Theme.raised, lineWidth: 1))
                    }.disabled(draft.sets.count >= 30)
                    Toggle("Completato", isOn: $draft.done).tint(Theme.red).font(.headline)
                    if !valid { Text("Controlla peso e ripetizioni.").foregroundStyle(Theme.red).font(.caption) }
                    PrimaryButton(title: "Salva esercizio", disabled: !valid) {
                        var saved = draft
                        for i in saved.sets.indices {
                            saved.sets[i].weight = normalizedNumber(saved.sets[i].weight)
                            saved.sets[i].reps = normalizedNumber(saved.sets[i].reps)
                        }
                        if onSave(saved) { dismiss() } else { error = true }
                    }
                }.padding(16)
            }.background(Theme.bg).scrollDismissesKeyboard(.interactively)
            .navigationTitle("Esercizio").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annulla") { dismiss() } } }
        }.alert("Salvataggio non riuscito", isPresented: $error) { Button("OK", role: .cancel) {} }
    }
}
struct NumberStepper: View {
    @Binding var value: String
    let weight: Bool
    func adjust(_ direction: Double) {
        let n = Double(normalizedNumber(value)) ?? 0
        let result = min(weight ? 2000 : 999, max(weight ? 0 : 1, n + direction * (weight ? 0.5 : 1)))
        value = result.rounded() == result ? String(Int(result)) : String(result)
    }
    var body: some View {
        HStack(spacing: 0) {
            Button { adjust(-1) } label: { Image(systemName: "minus").frame(width: 26, height: 45) }.buttonStyle(.plain)
            TextField("—", text: $value).keyboardType(weight ? .decimalPad : .numberPad)
                .font(.system(size: 18, weight: .bold, design: .rounded)).multilineTextAlignment(.center).minimumScaleFactor(0.65)
            Button { adjust(1) } label: { Image(systemName: "plus").frame(width: 26, height: 45) }.buttonStyle(.plain)
        }.background(Theme.raised, in: RoundedRectangle(cornerRadius: 10))
    }
}
struct SessionEditor: View {
    @EnvironmentObject var store: PlannerStore
    @Environment(\.dismiss) var dismiss
    @State var session: GymSession
    var body: some View {
        EditNavigation(title: "Sessione", save: { if store.updateSession(session) { dismiss() } }, canSave: session.minutes.isEmpty || validWhole(session.minutes, max: 600)) {
            Form {
                DatePicker("Data", selection: dateBinding($session.date), displayedComponents: .date)
                TextField("Durata (minuti)", text: $session.minutes).keyboardType(.numberPad)
                TextField("Note", text: $session.notes, axis: .vertical)
            }
        }
    }
}
struct FreeWorkoutEditor: View {
    @EnvironmentObject var store: PlannerStore
    @Environment(\.dismiss) var dismiss
    @State var item: FreeWorkout
    @State var confirm = false
    var body: some View {
        EditNavigation(title: "Allenamento libero", save: {
            if store.update({ a in
                if let i = a.workouts.firstIndex(where: { $0.id == item.id }) { a.workouts[i] = item } else { a.workouts.append(item) }
            }) { dismiss() }
        }, canSave: isNonempty(item.title) && item.minutes > 0 && item.minutes <= 600) {
            Form {
                TextField("Allenamento", text: $item.title)
                DatePicker("Data", selection: dateBinding($item.date), displayedComponents: .date)
                TextField("Minuti", value: $item.minutes, format: .number).keyboardType(.numberPad)
                TextField("Note", text: $item.notes, axis: .vertical)
                if store.archive.workouts.contains(where: { $0.id == item.id }) { Button("Elimina", role: .destructive) { confirm = true } }
            }
        }.confirmationDialog("Eliminare?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) { if store.update({ $0.workouts.removeAll { $0.id == item.id } }) { dismiss() } }
        }
    }
}
