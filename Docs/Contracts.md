# Contracts between the packages

Everything here lives in `SoniaCore`. A package may add to a protocol through a pull request. It never changes one silently.

## Rules

- **Screens get `SoniaServices`** and use only its protocols. `SoniaServices.sample()` holds a fictional dog with 30 records and a cat with 8. `SoniaServices.inMemory(.empty)` is a first launch.
- **Nothing assumes one animal, or a name.** A query takes an `AnimalScope`: one animal, or all of them.
- **New modules use main-actor isolation by default**, like the original calendar. Types in Core, and everything that must run off the main actor in Data and AI, are therefore marked `nonisolated` or are actors. Extensions need the mark too.
- **Dates on documents are `CalendarDay`**, never `Date`. They have no time zone. `Date` is only for moments, such as an import or a logged answer.
- **JSON goes through `SoniaJSON`**, which writes the same bytes every time. The prompt cache depends on that.

## Where things are

| Need | Type | Built by package |
| --- | --- | --- |
| Entries on the calendar | `CalendarEntry`, `RecordEntry`, `ReminderEntry` | 1 |
| Stored data | `AnimalStore`, `RecordStore`, `DocumentStore`, `ReminderStore`, `ChatStore` | 2 |
| Search | `SearchService` | 8 |
| Claude | `LLMClient` | 3 |
| Reading a scan | `Extractor`, `Extraction`, `ExtractedRecord` | 9 |
| The active animal | `AppModel` in SoniaFeatures | 6 |

`InMemoryStore` follows the written rules of all the store protocols. `InMemoryStoreTests` uses only the protocols, so the SQLite stores can run the same tests.

## Choices worth knowing

- **`HealthRecord`** is the spec's record. GRDB already has a type named `Record`.
- **A lab result and a medication have no animal of their own.** They are part of a record, and the record names the animal, so moving a record to another animal cannot leave them behind. A database table can still carry the column. `LabPoint`, which leaves its record, names the animal.
- **A document names no animal**, because one invoice can cover two. Its records do.
- **Record types are data**, not an enum, because the owner can add one. The colours and symbols in `RecordType.builtIn` are first choices that the design package may change. The ids are stored and must stay.
- **`LLMBlock` keeps the exact JSON of the API.** Thinking blocks have to go back unchanged, and a block type we do not know must survive.
- **`Reminder.sendsNotifications`** is false for a proposal. The scheduler must also leave out archived animals.
- **`ReminderAlerts`** holds the default lead times from the spec. The 60 minutes before the one repeat for daily medicine are a guess, because the research gives no number.
- **An extracted record always has an animal id.** For an unknown animal, `AnimalMatch.new` carries an unsaved `Animal`, and the records already point to it.
