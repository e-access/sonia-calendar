import Foundation
import SoniaCore
import Testing

struct ModelTests {
    private func calendar(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    @Test func dayRejectsWhatIsNotADate() {
        #expect(CalendarDay("2027-02-28")?.iso == "2027-02-28")
        #expect(CalendarDay("2028-02-29") != nil)
        for text in ["2027-02-29", "2027-04-31", "2027-13-01", "2027-00-10", "2027-1-1", "12/03/2027", "", "2027-01-0x"] {
            #expect(CalendarDay(text) == nil, "\(text)")
        }
    }

    @Test func dayStaysTheSameInEveryTimeZone() throws {
        let day = try #require(CalendarDay("2027-03-28"))
        for zone in ["Pacific/Kiritimati", "Europe/Paris", "America/New_York", "Pacific/Pago_Pago"] {
            #expect(CalendarDay(day.date(in: calendar(zone)), in: calendar(zone)) == day)
        }
    }

    @Test func dayIgnoresTheDeviceCalendar() throws {
        // 2027 is 2570 in the Buddhist calendar.
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = TimeZone(identifier: "Asia/Bangkok")!
        let day = try #require(CalendarDay("2027-01-04"))
        #expect(CalendarDay(day.date(in: buddhist), in: buddhist) == day)
    }

    @Test func dayStartsWhereMidnightIsSkipped() throws {
        // Cairo moves its clocks forward at midnight, so this day starts at 01:00.
        let day = try #require(CalendarDay("2026-04-24"))
        #expect(CalendarDay(day.date(in: calendar("Africa/Cairo")), in: calendar("Africa/Cairo")) == day)
    }

    @Test func dayArithmetic() throws {
        let day = try #require(CalendarDay("2026-12-30"))
        #expect(day.adding(days: 5).iso == "2027-01-04")
        #expect(day.adding(days: -365).iso == "2025-12-30")
        #expect(day.days(until: day.adding(days: 400)) == 400)
        #expect(day.days(until: day.adding(days: -3)) == -3)
        #expect(day < day.adding(days: 1))
    }

    @Test func seasonCanWrapTheYear() {
        let summer = Season(firstMonth: 4, lastMonth: 10)
        #expect(summer.contains(month: 4) && summer.contains(month: 10) && !summer.contains(month: 11))
        let winter = Season(firstMonth: 11, lastMonth: 2)
        #expect(winter.contains(month: 12) && winter.contains(month: 1) && !winter.contains(month: 3))
    }

    @Test func detailsHaveAStableFormat() throws {
        let details = RecordDetails.vaccination(.init(vaccine: "Rabies", validUntil: CalendarDay("2027-02-12")))
        let json = String(decoding: try SoniaJSON.encode(details), as: UTF8.self)
        #expect(json == #"{"kind":"vaccination","value":{"vaccine":"Rabies","validUntil":"2027-02-12"}}"#)
    }

    @Test func detailsSurviveARoundTrip() throws {
        let all: [RecordDetails] = [
            .vaccination(.init(vaccine: "DHP", batch: "1")), .checkup(.init(weightKilograms: 28.4, plan: "Rest")),
            .labPanel(.init(name: "Senior")), .treatment(.init(product: "Librela")),
            .invoice(.init(lines: [.init(label: "Visit", cents: 4500)], totalCents: 4500, currency: "EUR")),
            .weight(kilograms: 28.4), .facts([.init(label: "Site", value: "Left")])
        ]
        #expect(try SoniaJSON.decode([RecordDetails].self, from: SoniaJSON.encode(all)) == all)
    }

    @Test func invalidStoredValuesDoNotDecode() {
        func decodes<Value: Decodable>(_ type: Value.Type, _ json: String) -> Bool {
            (try? SoniaJSON.decode(type, from: Data(json.utf8))) != nil
        }
        #expect(decodes(TimeOfDay.self, #"{"hour":8,"minute":0}"#))
        #expect(!decodes(TimeOfDay.self, #"{"hour":25,"minute":0}"#))
        #expect(!decodes([CalendarDay].self, #"["2027-02-30"]"#))
    }

    @Test func unknownBlocksReturnUnchanged() throws {
        let source = #"[{"count":3,"ratio":0.5,"signature":"a/b","thinking":"","type":"thinking"},{"text":"Hi","type":"text"}]"#
        let blocks = try SoniaJSON.decode([LLMBlock].self, from: Data(source.utf8))
        #expect(blocks[0].text == nil)
        #expect(blocks[1].text == "Hi")
        #expect(String(decoding: try SoniaJSON.encode(blocks), as: UTF8.self) == source)
    }

    @Test func toolCallsRunOnlyAfterACompleteStop() {
        let call = LLMBlock(json: ["type": "tool_use", "id": "t1", "name": "get_record", "input": ["id": "r1"]])
        func response(_ stop: LLMStopReason) -> LLMResponse {
            LLMResponse(model: "m", content: [.text("Looking."), call], stopReason: stop, usage: LLMUsage())
        }
        #expect(response(.toolUse).toolCalls == [LLMToolCall(id: "t1", name: "get_record", input: ["id": "r1"])])
        #expect(response(.maxTokens).toolCalls.isEmpty)
        #expect(response(.schemaEnforcementFailed).toolCalls.isEmpty)
        #expect(response(.toolUse).text == "Looking.")
    }

    @Test func aNewAnimalCanBeReplacedOnTheReviewCard() {
        let found = Animal(name: "Kiwi", species: .other("rabbit"))
        let day = SampleData.today
        let reminder = Reminder(animalID: Animal.ID(), title: "Vaccine", typeID: .vaccination, pattern: .expiry,
                                startsOn: day, nextDue: day, dateSource: .vet, isConfirmed: false,
                                alerts: .appointment, givenBy: .vet)
        let record = HealthRecord(animalID: Animal.ID(), typeID: .vaccination, date: day, title: "Vaccine")
        var extracted = ExtractedRecord(animalMatch: .new(found), record: record, reminders: [reminder])
        #expect(extracted.record.animalID == found.id && extracted.reminders[0].animalID == found.id)
        extracted.assign(to: SampleData.cat.id)
        #expect(extracted.record.animalID == SampleData.cat.id && extracted.reminders[0].animalID == SampleData.cat.id)
        #expect(extracted.animalMatch.animalID == found.id)
    }

    @Test func speciesIsOneWord() throws {
        let all: [Animal.Species] = [.dog, .cat, .other("rabbit")]
        let json = try SoniaJSON.encode(all)
        #expect(String(decoding: json, as: UTF8.self) == #"["dog","cat","rabbit"]"#)
        #expect(try SoniaJSON.decode([Animal.Species].self, from: json) == all)
    }
}
