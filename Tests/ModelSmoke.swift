import Foundation

@main struct ModelSmoke {
    static func main() throws {
        assert(WorkoutTemplate.all.count == 4)
        assert(WorkoutTemplate.all.allSatisfy { $0.exercises.count == 7 })
        assert(WorkoutTemplate.get(1).exercises.allSatisfy { $0.exercise().sets.count == 2 })
        assert(Days.date("2027-02-29") == nil)
        assert(Days.date("2028-02-29") != nil)
        assert(Days.monthGrid(Days.date("2027-02-01")!).count == 28)
        assert(validWeight("12.5") && !validWeight("-1"))
        assert(validWhole("12", max:999) && !validWhole("0", max:999))
        var archive = PlannerArchive()
        archive.tasks.append(LifeTask(title:"Test",date:"2027-01-03"))
        var log = WorkoutTemplate.get(1).session()
        log.exercises[0].done = true
        log.exercises[0].sets[0].weight = "40"
        log.exercises[0].sets[0].reps = "10"
        log.status = "completed"
        archive.gymSessions.append(log)
        archive.vintedProducts.append(VintedProduct(title:"Test",cost:10,extraCost:2,soldAt:"2027-01-04",salePrice:30,saleCost:3))
        archive.retained["legacyTest"] = .object(["kept":.boolean(true)])
        try archive.validate()
        let bytes = try JSONEncoder().encode(archive)
        let copy = try JSONDecoder().decode(PlannerArchive.self, from:bytes)
        assert(copy.tasks == archive.tasks)
        assert(copy.gymSessions == archive.gymSessions)
        assert(copy.vintedProducts[0].profit == 15)
        assert(copy.retained["legacyTest"] == archive.retained["legacyTest"])
        assert(copy.previousSets(for:"Chest press inclinata",excluding:nil).first?.weight == "40")
        // Old backups omit customTemplates and plannedSets.
        var legacy = try JSONSerialization.jsonObject(with: bytes) as! [String: Any]
        legacy.removeValue(forKey: "customTemplates")
        var logs = legacy["gymSessions"] as! [[String: Any]]
        var exercises = logs[0]["exercises"] as! [[String: Any]]
        for i in exercises.indices { exercises[i].removeValue(forKey: "plannedSets") }
        logs[0]["exercises"] = exercises
        legacy["gymSessions"] = logs
        let legacyBytes = try JSONSerialization.data(withJSONObject: legacy)
        let restored = try JSONDecoder().decode(PlannerArchive.self, from: legacyBytes)
        assert(restored.customTemplates.isEmpty)
        assert(restored.template(for: 1).exercises.count == 7)
        assert(restored.gymSessions[0].exercises[0].plannedSetCount == 2)

        // Add, delete, rename, reorder and set a new prescribed number of series.
        var customized = restored
        let originalPlan = customized.template(for: 1)
        var oldDraft = originalPlan.session()
        oldDraft.exercises[0].sets[0].weight = "42.5"
        oldDraft.exercises[0].sets[0].reps = "10"
        customized.gymSessions.append(oldDraft)
        var plan = originalPlan
        plan.exercises.remove(at: 1)
        plan.exercises[0].name = "Chest press inclinata modificata"
        plan.exercises.append(ExercisePrescription(name: "  Curl cavo  ", target: "10-15", rest: 2, series: 3))
        plan.exercises.swapAt(0, plan.exercises.count - 1)
        customized.setTemplate(plan)
        try customized.validate()
        assert(customized.template(for: 1).exercises.first?.name == "Curl cavo")
        assert(customized.template(for: 1).exercises.first?.target == "10–15")
        assert(customized.template(for: 1).exercises.first?.series == 3)
        assert(customized.template(for: 2).exercises.count == 7)
        assert(customized.gymSessions == restored.gymSessions + [oldDraft])
        assert(customized.currentDraft(customized.template(for: 1)) == nil)
        let newSession = customized.template(for: 1).session()
        assert(newSession.exercises.first?.sets.count == 3)
        assert(newSession.exercises.first?.plannedSetCount == 3)
        assert(newSession.exercises.first?.targetText == "3×10–15 · Recupero 2 min")
        customized.gymSessions.append(newSession)
        let updatedBytes = try JSONEncoder().encode(customized)
        let updated = try JSONDecoder().decode(PlannerArchive.self, from: updatedBytes)
        assert(updated.customTemplates == customized.customTemplates)
        assert(updated.gymSessions == customized.gymSessions)
        assert(updated.currentDraft(updated.template(for: 1))?.id == newSession.id)

        var emptyPlan = updated.template(for: 2)
        emptyPlan.exercises.removeAll()
        customized.setTemplate(emptyPlan)
        try customized.validate()
        assert(customized.template(for: 2).exercises.isEmpty)
        var invalid = customized.template(for: 1)
        invalid.exercises[0].target = "15-8"
        assert(!invalid.valid)
        assert(normalizedRepTarget("10") == "10–10")
        print("Modelli, schede personalizzate, storico e backup: test superati")
    }
}
