import Foundation

/// A set of content for the in-memory store.
nonisolated public struct SampleData: Sendable {
    public var animals: [Animal] = []
    public var documents: [Document] = []
    public var pages: [DocumentPage] = []
    public var records: [HealthRecord] = []
    public var reminders: [Reminder] = []
    public var events: [ReminderEvent] = []

    public static let empty = SampleData()

    /// The day on which the sample is viewed. The arthritis shot is due five days later.
    public static let today = day("2026-12-30")

    /// A fictional dog with 30 records from 2021 to 2026, and a cat with eight. Every name, clinic and value is invented.
    ///
    /// It covers each record type, a lab value over four tests, documents with two records, an invoice for both animals, a French document,
    /// an unreviewed record, a failed scan, entries added by hand, and each state a reminder can have.
    public static let sample: SampleData = {
        var data = SampleData()
        data.animals = [dog, cat]
        for (index, item) in history.enumerated() { data.add(item, number: index + 1, of: dog.id) }
        for (index, item) in catHistory.enumerated() { data.add(item, number: index + 101, of: cat.id) }
        data.addFailedScan()
        data.addReminders()
        data.addCatReminder()
        return data
    }()

    public static let dog = Animal(
        id: Animal.ID(id(1, 1)), name: "Biscuit", species: .dog, breed: "Labrador Retriever", sex: .female, isNeutered: true,
        birthDate: day("2017-05-14"), weightKilograms: 28.4, microchip: "000000000000000",
        conditions: ["Arthritis, both hips"], allergies: ["Chicken"]
    )

    /// The second animal, so that a screen that forgets to filter shows it.
    public static let cat = Animal(
        id: Animal.ID(id(1, 2)), name: "Miso", species: .cat, sex: .male, birthDate: day("2023-08-02"),
        sortOrder: 1
    )
}

// MARK: - Records

nonisolated extension SampleData {
    /// One line of the history. Items with the same `document` share a scan.
    private struct Item {
        var date: String
        var type: RecordType.ID
        var title: String
        var summary: String
        var details: RecordDetails = .facts([])
        var note: String?
        var labs: [LabResult] = []
        var medications: [Medication] = []
        /// Nil for an entry added by hand.
        var document: Int?
        var clinic = "Riverside Vets"
        var language = "en"
        var page = 1
        var isReviewed = true
    }

    private static let history: [Item] = [
        Item(date: "2021-02-08", type: .checkup, title: "First visit at Riverside",
             summary: "General check of a healthy adult animal. Heart, lungs and joints were normal.",
             details: .checkup(.init(weightKilograms: 26.1, findings: "No abnormality found.", plan: "Yearly check.")),
             document: 1),
        Item(date: "2021-02-08", type: .vaccination, title: "Core vaccine booster",
             summary: "Booster against distemper, hepatitis and parvovirus.",
             details: .vaccination(.init(vaccine: "DHP", batch: "A-1021", validUntil: day("2024-02-08"))),
             document: 1, page: 2),
        Item(date: "2021-06-21", type: .parasitePrevention, title: "Tick and flea tablet",
             summary: "First tablet of the season, given at home.",
             details: .treatment(.init(product: "NexGard", reason: "Ticks and fleas"))),
        Item(date: "2021-09-13", type: .dental, title: "Dental cleaning",
             summary: "Scaling and polishing under anaesthesia. No teeth were removed.",
             details: .facts([.init(label: "Teeth removed", value: "None"), .init(label: "Tartar", value: "Grade 2")]),
             document: 2),
        Item(date: "2022-02-14", type: .vaccination, title: "Leptospirosis vaccine",
             summary: "Yearly vaccine against leptospirosis.",
             details: .vaccination(.init(vaccine: "Lepto 4", batch: "L-3307", validUntil: day("2023-02-14"))),
             document: 3),
        Item(date: "2022-05-30", type: .surgery, title: "Skin lump removed",
             summary: "A small lump on the left flank was removed. The laboratory found a harmless fatty growth.",
             details: .facts([.init(label: "Site", value: "Left flank"), .init(label: "Finding", value: "Lipoma")]),
             document: 4),
        Item(date: "2022-05-30", type: .medication, title: "Painkiller after surgery",
             summary: "A five-day course of pain relief after the operation.",
             medications: [Medication(id: .init(id(6, 1)), name: "Meloxicam", dose: "2.7 mg", route: "By mouth",
                                      frequency: "Once a day with food", start: day("2022-05-31"),
                                      end: day("2022-06-04"), page: 2)],
             document: 4, page: 2),
        Item(date: "2022-06-10", type: .invoice, title: "Surgery invoice",
             summary: "Invoice for the lump removal and the laboratory test.",
             details: .invoice(.init(lines: [.init(label: "Surgery", cents: 32_000),
                                             .init(label: "Laboratory", cents: 8_550)],
                                     totalCents: 40_550, currency: "EUR")),
             document: 5),
        Item(date: "2023-01-16", type: .weight, title: "Weight at home", summary: "Weighed on the bathroom scale.",
             details: .weight(kilograms: 27.9)),
        Item(date: "2023-02-20", type: .vaccination, title: "Leptospirosis vaccine",
             summary: "Yearly vaccine against leptospirosis.",
             details: .vaccination(.init(vaccine: "Lepto 4", batch: "L-4120", validUntil: day("2024-02-20"))),
             document: 6),
        Item(date: "2023-07-03", type: .urineOrStoolTest, title: "Stool test clear",
             summary: "No worm eggs or giardia were found.",
             labs: [LabResult(id: .init(id(5, 90)), analyte: "giardia_antigen", label: "Giardia antigen",
                              text: "Negative", flag: .normal, page: 1)],
             document: 7),
        Item(date: "2023-10-09", type: .bloodTest, title: "Yearly blood panel",
             summary: "Kidney and liver values were within range.",
             details: .labPanel(.init(name: "Senior panel", laboratory: "Example Lab")),
             labs: panel(1, creatinine: 92, urea: 5.8, alt: 48), document: 8),
        Item(date: "2024-02-12", type: .vaccination, title: "Core vaccine booster",
             summary: "Booster against distemper, hepatitis and parvovirus.",
             details: .vaccination(.init(vaccine: "DHP", batch: "A-5518", validUntil: day("2027-02-12"))),
             document: 9),
        Item(date: "2024-02-12", type: .vaccination, title: "Rabies vaccine",
             summary: "Rabies vaccine recorded in the passport.",
             details: .vaccination(.init(vaccine: "Rabies", batch: "R-0771", validUntil: day("2027-02-12"))),
             document: 9, page: 2),
        Item(date: "2024-06-17", type: .other, title: "Stung by a bee",
             summary: "Swollen paw after a sting. The swelling went down after two hours."),
        Item(date: "2024-10-07", type: .bloodTest, title: "Yearly blood panel",
             summary: "All values were within range. Creatinine was slightly higher than the year before.",
             details: .labPanel(.init(name: "Senior panel", laboratory: "Example Lab")),
             labs: panel(2, creatinine: 104, urea: 6.4, alt: 51), document: 10),
        Item(date: "2025-01-20", type: .weight, title: "Weight at home", summary: "Weighed on the bathroom scale.",
             details: .weight(kilograms: 29.6)),
        Item(date: "2025-04-14", type: .checkup, title: "Stiff after long walks",
             summary: "Stiffness in both hips after exercise. The vet advised X-rays.",
             details: .checkup(.init(weightKilograms: 29.8, findings: "Pain when the hips are extended.",
                                     diagnosis: "Suspected hip arthritis", plan: "X-ray of the hips.")),
             document: 11),
        Item(date: "2025-04-28", type: .imaging, title: "Hip X-ray",
             summary: "X-rays show moderate arthritis in both hips.",
             details: .facts([.init(label: "Region", value: "Hips"),
                              .init(label: "Finding", value: "Moderate arthritis, both sides")]),
             document: 12),
        Item(date: "2025-05-05", type: .treatment, title: "First arthritis course injection",
             summary: "First of four injections, one week apart.",
             details: .treatment(.init(product: "Cartrophen", reason: "Hip arthritis", dose: "0.9 ml")),
             document: 13),
        Item(date: "2025-09-22", type: .checkup, title: "Contrôle de l’arthrose",
             summary: "La chienne marche mieux. Une perte de poids de 1,5 kg est conseillée.",
             details: .checkup(.init(weightKilograms: 30.0, findings: "Boiterie légère à froid.",
                                     diagnosis: "Arthrose des hanches", plan: "Perte de poids, contrôle dans 6 mois.")),
             document: 14, clinic: "Clinique du Parc", language: "fr"),
        Item(date: "2025-10-13", type: .bloodTest, title: "Blood test before pain relief",
             summary: "Creatinine was just above the range. The laboratory advised a repeat in six months.",
             details: .labPanel(.init(name: "Senior panel", laboratory: "Example Lab")),
             note: "One value slightly above the range is worth following, not alarming on its own.",
             labs: panel(3, creatinine: 128, urea: 7.9, alt: 55), document: 15),
        Item(date: "2026-02-16", type: .vaccination, title: "Leptospirosis vaccine",
             summary: "Yearly vaccine against leptospirosis.",
             details: .vaccination(.init(vaccine: "Lepto 4", batch: "L-6204", validUntil: day("2027-02-16"))),
             document: 16),
        Item(date: "2026-04-20", type: .bloodTest, title: "Kidney follow-up",
             summary: "Creatinine was back within range.",
             details: .labPanel(.init(name: "Kidney panel", laboratory: "Example Lab")),
             labs: panel(4, creatinine: 117, urea: 7.1, alt: 49), document: 17),
        Item(date: "2026-10-05", type: .treatment, title: "Arthritis shot",
             summary: "First monthly injection against arthritis pain.",
             details: .treatment(.init(product: "Librela", reason: "Hip arthritis", dose: "15 mg", batch: "B-2201")),
             document: 18),
        Item(date: "2026-11-04", type: .treatment, title: "Arthritis shot",
             summary: "Second monthly injection. The owner reports easier mornings.",
             details: .treatment(.init(product: "Librela", reason: "Hip arthritis", dose: "15 mg", batch: "B-2201")),
             document: 19),
        Item(date: "2026-11-23", type: .parasitePrevention, title: "Tick and flea tablet",
             summary: "Monthly tablet, given at home.",
             details: .treatment(.init(product: "NexGard", reason: "Ticks and fleas"))),
        Item(date: "2026-12-04", type: .treatment, title: "Arthritis shot",
             summary: "Third monthly injection. Next one in a month.",
             details: .treatment(.init(product: "Librela", reason: "Hip arthritis", dose: "15 mg", batch: "B-2388")),
             document: 20),
        Item(date: "2026-12-04", type: .medication, title: "Joint supplement",
             summary: "A daily supplement to support the joints.",
             medications: [Medication(id: .init(id(6, 2)), name: "Omega-3 oil", dose: "5 ml", route: "By mouth",
                                      frequency: "Morning and evening", start: day("2026-12-05"), page: 2)],
             document: 20, page: 2),
        Item(date: "2026-12-28", type: .invoice, title: "December invoice",
             summary: "Invoice for the injection and the supplement.",
             details: .invoice(.init(lines: [.init(label: "Injection", cents: 6_800),
                                             .init(label: "Omega-3 oil", cents: 2_490)],
                                     totalCents: 9_290, currency: "EUR")),
             document: 21, isReviewed: false)
    ]

    private static func panel(_ test: Int, creatinine: Double, urea: Double, alt: Double) -> [LabResult] {
        func result(_ number: Int, _ analyte: String, _ label: String, _ value: Double, _ unit: String,
                    _ range: ClosedRange<Double>) -> LabResult {
            let flag: LabResult.Flag = value < range.lowerBound ? .low : value > range.upperBound ? .high : .normal
            let text = value == value.rounded() ? String(Int(value)) : String(value)
            return LabResult(id: .init(id(5, test * 10 + number)), analyte: analyte, label: label, text: text,
                             value: value, unit: unit, referenceLow: range.lowerBound,
                             referenceHigh: range.upperBound, flag: flag, page: 1)
        }
        return [result(1, "creatinine", "Creatinine", creatinine, "µmol/l", 44...125),
                result(2, "urea", "Urea", urea, "mmol/l", 2.5...9.6),
                result(3, "alt", "ALT", alt, "U/l", 10...125)]
    }

    private mutating func add(_ item: Item, number: Int, of animalID: Animal.ID) {
        let date = day(item.date)
        let documentID = item.document.map { Document.ID(id(2, $0)) }
        records.append(HealthRecord(
            id: .init(id(4, number)), animalID: animalID, typeID: item.type, date: date,
            title: item.title, summary: item.summary, note: item.note, details: item.details, labResults: item.labs,
            medications: item.medications, documentID: documentID, pages: documentID == nil ? [] : [item.page],
            confidence: documentID == nil ? nil : 0.95, isReviewed: item.isReviewed
        ))
        guard let documentID else { return }
        if let index = documents.firstIndex(where: { $0.id == documentID }) {
            documents[index].pageCount = max(documents[index].pageCount, item.page)
        } else {
            addDocument(documentID, date: date, clinic: item.clinic, language: item.language,
                        status: item.isReviewed ? .reviewed : .read)
        }
        var lines = [item.clinic, item.date, item.title, item.summary]
        lines += item.labs.map { [$0.label, $0.text, $0.unit ?? ""].joined(separator: " ") }
        lines += item.medications.map { [$0.name, $0.dose ?? "", $0.frequency ?? ""].joined(separator: " ") }
        pages.append(DocumentPage(id: .init(documentID: documentID, number: item.page),
                                  text: lines.joined(separator: "\n"),
                                  contextLine: "\(item.title), \(item.clinic), \(item.date)"))
    }

    private mutating func addDocument(_ documentID: Document.ID, date: CalendarDay?, clinic: String?,
                                      language: String?, status: Document.Status) {
        let digits = documentID.description.replacingOccurrences(of: "-", with: "")
        let imported = (date ?? Self.today).date(in: utc).addingTimeInterval(18 * 3600)
        documents.append(Document(
            id: documentID, source: .camera, filePath: "\(documentID)/original.pdf",
            mediaType: "application/pdf", pageCount: 1, sha256: digits + digits, date: date, clinic: clinic,
            language: language, status: status, importedAt: imported
        ))
    }

    private mutating func addFailedScan() {
        let documentID = Document.ID(id(2, 22))
        addDocument(documentID, date: nil, clinic: nil, language: nil, status: .failed)
        pages.append(DocumentPage(id: .init(documentID: documentID, number: 1), text: "R verside V ts ... 2 26"))
    }
}

// MARK: - The second animal

nonisolated extension SampleData {
    private static let catHistory: [Item] = [
        Item(date: "2023-10-16", type: .checkup, title: "First kitten check",
             summary: "Healthy kitten. Heart and lungs were normal.",
             details: .checkup(.init(weightKilograms: 1.2, findings: "No abnormality found.")), document: 30),
        Item(date: "2023-10-16", type: .vaccination, title: "Cat core vaccine, first dose",
             summary: "First dose against cat flu and panleukopenia.",
             details: .vaccination(.init(vaccine: "RCP", batch: "C-0145")), document: 30, page: 2),
        Item(date: "2024-02-19", type: .surgery, title: "Neutering", summary: "Routine operation without complications.",
             details: .facts([.init(label: "Procedure", value: "Neutering")]), document: 31),
        Item(date: "2024-11-11", type: .dental, title: "Dental check",
             summary: "Slight redness of the gums. No treatment was needed.", document: 32),
        Item(date: "2025-03-10", type: .vaccination, title: "Cat core vaccine", summary: "Yearly booster.",
             details: .vaccination(.init(vaccine: "RCP", batch: "C-0982", validUntil: day("2026-03-10"))),
             document: 33),
        Item(date: "2026-03-10", type: .vaccination, title: "Cat core vaccine", summary: "Yearly booster.",
             details: .vaccination(.init(vaccine: "RCP", batch: "C-1377", validUntil: day("2027-03-10"))),
             document: 34),
        Item(date: "2026-12-04", type: .weight, title: "Weight at home", summary: "Weighed in the carrier.",
             details: .weight(kilograms: 4.6)),
        // The same scan as the dog's December invoice.
        Item(date: "2026-12-28", type: .invoice, title: "December invoice, worming tablet",
             summary: "The cat's line on the shared invoice.",
             details: .invoice(.init(lines: [.init(label: "Worming tablet", cents: 1_150)], totalCents: 1_150,
                                     currency: "EUR")),
             document: 21, page: 2, isReviewed: false)
    ]

    private mutating func addCatReminder() {
        reminders.append(Reminder(
            id: .init(id(7, 101)), animalID: Self.cat.id, title: "Cat core vaccine", typeID: .vaccination,
            product: "RCP", pattern: .repeating(.init(every: 1, .year)), startsOn: day("2025-03-10"),
            lastDone: day("2026-03-10"), nextDue: day("2027-03-10"), dateSource: .vet,
            dateSourceDay: day("2026-03-10"), isConfirmed: true, alerts: .appointment, givenBy: .vet,
            sourceRecordID: .init(id(4, 106)), documentID: .init(id(2, 34))
        ))
    }
}

// MARK: - Reminders

nonisolated extension SampleData {
    private mutating func addReminders() {
        let animalID = Self.dog.id
        func reminderID(_ number: Int) -> Reminder.ID { .init(id(7, number)) }
        func recordID(_ number: Int) -> HealthRecord.ID { .init(id(4, number)) }

        reminders = [
            // Due in five days, with the vet's date.
            Reminder(id: reminderID(1), animalID: animalID, title: "Arthritis shot", typeID: .treatment, product: "Librela",
                     reason: "Hip arthritis", pattern: .repeating(.init(every: 1, .month)),
                     startsOn: day("2026-10-05"), lastDone: day("2026-12-04"), nextDue: day("2027-01-04"),
                     dateSource: .vet, dateSourceDay: day("2026-12-04"), isConfirmed: true, alerts: .appointment,
                     givenBy: .vet, sourceRecordID: recordID(28), documentID: .init(id(2, 20))),
            // Overdue since a week.
            Reminder(id: reminderID(2), animalID: animalID, title: "Tick and flea tablet", typeID: .parasitePrevention,
                     product: "NexGard", reason: "Ticks and fleas", pattern: .repeating(.init(every: 1, .month)),
                     startsOn: day("2026-11-23"), lastDone: day("2026-11-23"), nextDue: day("2026-12-23"),
                     dateSource: .leaflet, isConfirmed: true, alerts: .atHome, givenBy: .home,
                     sourceRecordID: recordID(27)),
            // A one-off expiry from the passport.
            Reminder(id: reminderID(3), animalID: animalID, title: "Rabies vaccine expires", typeID: .vaccination,
                     product: "Rabies", pattern: .expiry, startsOn: day("2027-02-12"), nextDue: day("2027-02-12"),
                     dateSource: .passport, dateSourceDay: day("2024-02-12"), isConfirmed: true, alerts: .rabiesExpiry,
                     givenBy: .vet, sourceRecordID: recordID(14), documentID: .init(id(2, 9))),
            // A proposal from a typical interval, waiting for a tap.
            Reminder(id: reminderID(4), animalID: animalID, title: "Senior blood test", typeID: .bloodTest,
                     reason: "Follow the kidney values", pattern: .repeating(.init(every: 12, .month)),
                     startsOn: day("2027-04-20"), nextDue: day("2027-04-20"), dateSource: .typicalInterval,
                     isConfirmed: false, alerts: .appointment, givenBy: .vet, sourceRecordID: recordID(24)),
            // Only in the mosquito season.
            Reminder(id: reminderID(5), animalID: animalID, title: "Heartworm tablet", typeID: .parasitePrevention,
                     pattern: .seasonal(.init(every: 1, .month), Season(firstMonth: 4, lastMonth: 11)),
                     startsOn: day("2026-04-01"), lastDone: day("2026-11-02"), nextDue: day("2027-04-01"),
                     dateSource: .owner, isConfirmed: true, alerts: .atHome, givenBy: .home),
            // Twice a day, open-ended.
            Reminder(id: reminderID(6), animalID: animalID, title: "Omega-3 oil", typeID: .medication,
                     product: "Omega-3 oil", reason: "Joints",
                     pattern: .repeating(.init(every: 1, .day, anchor: .fixedSchedule)),
                     startsOn: day("2026-12-05"), lastDone: day("2026-12-29"), nextDue: day("2026-12-30"),
                     times: [TimeOfDay(hour: 8, minute: 0)!, TimeOfDay(hour: 19, minute: 0)!], dateSource: .vet,
                     dateSourceDay: day("2026-12-04"), isConfirmed: true, alerts: .dailyMedicine, givenBy: .home,
                     sourceRecordID: recordID(29), documentID: .init(id(2, 20))),
            // A finished course of four.
            Reminder(id: reminderID(7), animalID: animalID, title: "Arthritis course", typeID: .treatment,
                     product: "Cartrophen", reason: "Hip arthritis",
                     pattern: .course(.init(every: 1, .week, end: .after(count: 4))), startsOn: day("2025-05-05"),
                     lastDone: day("2025-05-27"), nextDue: nil, dateSource: .vet,
                     dateSourceDay: day("2025-05-05"), isConfirmed: true, alerts: .appointment, givenBy: .vet,
                     sourceRecordID: recordID(20), documentID: .init(id(2, 13)), isActive: false)
        ]

        func log(_ number: Int, _ reminder: Int, due: String, _ answer: ReminderEvent.Answer, on logged: String,
                 record: Int? = nil) {
            events.append(ReminderEvent(
                id: .init(id(8, number)), reminderID: reminderID(reminder), dueOn: day(due), answer: answer,
                loggedAt: day(logged).date(in: utc).addingTimeInterval(17 * 3600), recordID: record.map(recordID)
            ))
        }
        log(1, 1, due: "2026-10-05", .done(on: day("2026-10-05")), on: "2026-10-05", record: 25)
        log(2, 1, due: "2026-11-05", .done(on: day("2026-11-04")), on: "2026-11-04", record: 26)
        log(3, 1, due: "2026-12-04", .done(on: day("2026-12-04")), on: "2026-12-04", record: 28)
        log(4, 2, due: "2026-12-23", .couldNotGive, on: "2026-12-23")
        log(5, 7, due: "2025-05-05", .done(on: day("2025-05-05")), on: "2025-05-05", record: 20)
        log(6, 7, due: "2025-05-12", .done(on: day("2025-05-12")), on: "2025-05-12")
        log(7, 7, due: "2025-05-19", .done(on: day("2025-05-20")), on: "2025-05-20")
        log(8, 7, due: "2025-05-27", .done(on: day("2025-05-27")), on: "2025-05-27")
    }
}

// MARK: - Helpers

nonisolated private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
}()

nonisolated private func day(_ iso: String) -> CalendarDay { CalendarDay(iso)! }

/// The same id on every launch: the entity in the first group, the number in the last.
nonisolated private func id(_ entity: Int, _ number: Int) -> UUID {
    let digits = String(number)
    return UUID(uuidString: "0000000\(entity)-0000-4000-8000-" + String(repeating: "0", count: 12 - digits.count) + digits)!
}
