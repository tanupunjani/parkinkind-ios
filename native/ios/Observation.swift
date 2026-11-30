import Foundation

/// A local, user-selected wall-clock reminder time. This contains no medication
/// name or dosage and is validated before it is scheduled with iOS.
struct LocalReminderSchedule: Equatable {
    let hour: Int
    let minute: Int

    init?(hour: Int, minute: Int) {
        guard (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        self.hour = hour
        self.minute = minute
    }

    var dateComponents: DateComponents {
        DateComponents(hour: hour, minute: minute)
    }

    static func from(_ date: Date, calendar: Calendar = .current) -> LocalReminderSchedule? {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        guard let hour = components.hour, let minute = components.minute else { return nil }
        return LocalReminderSchedule(hour: hour, minute: minute)
    }
}

/// User-authored schedule data. The app stores what the person enters and does
/// not calculate or recommend a dose or time.
struct MedicationScheduleSlot: Codable, Equatable, Identifiable {
    let id: UUID
    let hour: Int
    let minute: Int

    init?(id: UUID = UUID(), hour: Int, minute: Int) {
        guard (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        self.id = id
        self.hour = hour
        self.minute = minute
    }

    var time: LocalReminderSchedule? { LocalReminderSchedule(hour: hour, minute: minute) }
    var sortValue: Int { hour * 60 + minute }
}

struct MedicationPlan: Codable, Equatable, Identifiable {
    let id: UUID
    var name: String
    var prescribedDose: String
    var scheduleSlots: [MedicationScheduleSlot]
    /// Foundation weekday values: 1 is Sunday through 7 is Saturday.
    var weekdays: Set<Int>
    var isActive: Bool
    let createdAt: Date

    init(id: UUID = UUID(), name: String, prescribedDose: String,
         scheduleSlots: [MedicationScheduleSlot], weekdays: Set<Int> = Set(1...7),
         isActive: Bool = true, createdAt: Date = Date()) {
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.prescribedDose = prescribedDose.trimmingCharacters(in: .whitespacesAndNewlines)
        self.scheduleSlots = scheduleSlots.sorted { $0.sortValue < $1.sortValue }
        self.weekdays = weekdays
        self.isActive = isActive
        self.createdAt = createdAt
    }

    var isValid: Bool {
        !name.isEmpty && name.count <= 80 && !prescribedDose.isEmpty && prescribedDose.count <= 80 &&
        (1...4).contains(scheduleSlots.count) &&
        Set(scheduleSlots.map(\.id)).count == scheduleSlots.count &&
        Set(scheduleSlots.map(\.sortValue)).count == scheduleSlots.count &&
        !weekdays.isEmpty && weekdays.allSatisfy { (1...7).contains($0) }
    }
}

enum MedicationDoseStatus: String, Codable, CaseIterable {
    case taken
    case skipped
}

struct MedicationDoseDetails: Codable, Equatable {
    let planID: UUID
    let slotID: UUID
    let medicationName: String
    let prescribedDose: String
    var status: MedicationDoseStatus
    let scheduledAt: Date
    var intakeAt: Date?

    var isValid: Bool {
        !medicationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        medicationName.count <= 80 &&
        !prescribedDose.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        prescribedDose.count <= 80 &&
        (status == .taken ? intakeAt != nil : intakeAt == nil)
    }
}

struct VoiceNoteAttachment: Codable, Equatable {
    enum SpokenLanguage: String, Codable, CaseIterable, Identifiable {
        case unspecified, english, gujarati, hindi, urdu, kutchi

        var id: String { rawValue }
        var label: String {
            switch self {
            case .unspecified: return "Not specified"
            case .english: return "English"
            case .gujarati: return "Gujarati"
            case .hindi: return "Hindi"
            case .urdu: return "Urdu"
            case .kutchi: return "Kutchi"
            }
        }
    }

    static let maximumDuration: TimeInterval = 120
    static let maximumAudioBytes = 512 * 1024

    let audioData: Data
    let spokenLanguage: SpokenLanguage
    let durationSeconds: TimeInterval

    init(audioData: Data, spokenLanguage: SpokenLanguage, durationSeconds: TimeInterval) throws {
        guard !audioData.isEmpty,
              audioData.count <= Self.maximumAudioBytes,
              durationSeconds.isFinite,
              durationSeconds > 0,
              durationSeconds <= Self.maximumDuration else {
            throw ObservationServiceError.invalidVoiceNote
        }
        self.audioData = audioData
        self.spokenLanguage = spokenLanguage
        self.durationSeconds = durationSeconds
    }

    func replacingSpokenLanguage(with language: SpokenLanguage) throws -> VoiceNoteAttachment {
        try VoiceNoteAttachment(audioData: audioData,
                                spokenLanguage: language,
                                durationSeconds: durationSeconds)
    }

    var isValid: Bool {
        !audioData.isEmpty && audioData.count <= Self.maximumAudioBytes &&
        durationSeconds.isFinite && durationSeconds > 0 && durationSeconds <= Self.maximumDuration
    }
}

enum VaultError: Error {
    case keyUnavailable(Int32)
    case invalidArchive
    case deletionIntentUnavailable
    case deletionPending
    case deletedVaultRequiresUserAction
    case staleWatchEvent
}

// Platform-neutral record. External input remains pending until the person confirms it.
struct Observation: Codable, Identifiable, Equatable {
    enum Category: String, Codable, CaseIterable, Identifiable {
        case movement, fallsBalance, medicationExperience, sleepEnergy, moodFeelings
        case painDiscomfort, digestionBladder, speechSwallowing, memoryConcentration
        case dailyActivity, custom

        var id: String { rawValue }
        var title: String {
            switch self {
            case .movement: return "Movement"
            case .fallsBalance: return "Falls and balance"
            case .medicationExperience: return "Medication experience"
            case .sleepEnergy: return "Sleep and energy"
            case .moodFeelings: return "Mood and feelings"
            case .painDiscomfort: return "Pain and discomfort"
            case .digestionBladder: return "Digestion and bladder"
            case .speechSwallowing: return "Speech and swallowing"
            case .memoryConcentration: return "Memory and concentration"
            case .dailyActivity: return "Daily activity and rehabilitation"
            case .custom: return "Custom observation"
            }
        }
    }

    enum Kind: String, Codable, CaseIterable {
        case note, fall, nearFall, freezing, tremor, movement, otherSymptom
        case stiffness, slowness, dyskinesia, dystonia, balanceDifficulty
        case onState, offState, wearingOff, medicationNotSure, medication
        case sleep, fatigue, energy, mood, pain, dizziness, digestion, bladder
        case speech, drooling, swallowing, memory, concentration, exercise, rehabilitation, custom

        var category: Category {
            switch self {
            case .tremor, .movement, .stiffness, .slowness, .dyskinesia, .dystonia:
                return .movement
            case .fall, .nearFall, .freezing, .balanceDifficulty:
                return .fallsBalance
            case .onState, .offState, .wearingOff, .medicationNotSure, .medication:
                return .medicationExperience
            case .sleep, .fatigue, .energy:
                return .sleepEnergy
            case .mood:
                return .moodFeelings
            case .pain, .dizziness:
                return .painDiscomfort
            case .digestion, .bladder:
                return .digestionBladder
            case .speech, .drooling, .swallowing:
                return .speechSwallowing
            case .memory, .concentration:
                return .memoryConcentration
            case .exercise, .rehabilitation:
                return .dailyActivity
            case .note, .otherSymptom, .custom:
                return .custom
            }
        }
    }
    enum Origin: String, Codable, CaseIterable { case manual, appleHealth, fictionalWatch }
    enum Confirmation: String, Codable { case pendingReview, userConfirmed }

    enum Author: String, Codable, CaseIterable {
        case unspecified
        case patient
        case caregiverAssisted

        var label: String {
            switch self {
            case .unspecified: return "Author not recorded"
            case .patient: return "Patient-entered"
            case .caregiverAssisted: return "Caregiver-assisted"
            }
        }
    }

    enum SleepQuality: String, Codable, CaseIterable, Identifiable {
        case veryPoor, poor, mixed, good, veryGood
        var id: String { rawValue }
        var label: String {
            switch self {
            case .veryPoor: return "Very poor"
            case .poor: return "Poor"
            case .mixed: return "Mixed"
            case .good: return "Good"
            case .veryGood: return "Very good"
            }
        }
    }

    enum SubjectiveLevel: String, Codable, CaseIterable, Identifiable {
        case low, medium, high
        var id: String { rawValue }
        var label: String { rawValue.capitalized }
    }

    enum Mood: String, Codable, CaseIterable, Identifiable {
        case calm, content, low, worried, frustrated, irritable, other
        var id: String { rawValue }
        var label: String {
            switch self {
            case .calm: return "Calm"
            case .content: return "Content"
            case .low: return "Low"
            case .worried: return "Worried"
            case .frustrated: return "Frustrated"
            case .irritable: return "Irritable"
            case .other: return "Other feeling"
            }
        }
    }

    struct Details: Codable, Equatable {
        var author: Author
        var customLabel: String?
        var sleepDurationMinutes: Int?
        var sleepQuality: SleepQuality?
        var energyLevel: SubjectiveLevel?
        var mood: Mood?
        var context: String?
        var personalImpact: String?
        var medicationDose: MedicationDoseDetails?

        init(author: Author = .patient, customLabel: String? = nil,
             sleepDurationMinutes: Int? = nil, sleepQuality: SleepQuality? = nil,
             energyLevel: SubjectiveLevel? = nil, mood: Mood? = nil,
             context: String? = nil, personalImpact: String? = nil,
             medicationDose: MedicationDoseDetails? = nil) {
            self.author = author
            self.customLabel = customLabel
            self.sleepDurationMinutes = sleepDurationMinutes
            self.sleepQuality = sleepQuality
            self.energyLevel = energyLevel
            self.mood = mood
            self.context = context
            self.personalImpact = personalImpact
            self.medicationDose = medicationDose
        }

        private enum CodingKeys: String, CodingKey {
            case author, customLabel, sleepDurationMinutes, sleepQuality, energyLevel
            case mood, context, personalImpact, medicationDose
        }

        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            // Older diary records did not store authorship. Keep that unknown
            // rather than retroactively attributing them to the patient.
            author = try values.decodeIfPresent(Author.self, forKey: .author) ?? .unspecified
            customLabel = try values.decodeIfPresent(String.self, forKey: .customLabel)
            sleepDurationMinutes = try values.decodeIfPresent(Int.self, forKey: .sleepDurationMinutes)
            sleepQuality = try values.decodeIfPresent(SleepQuality.self, forKey: .sleepQuality)
            energyLevel = try values.decodeIfPresent(SubjectiveLevel.self, forKey: .energyLevel)
            mood = try values.decodeIfPresent(Mood.self, forKey: .mood)
            context = try values.decodeIfPresent(String.self, forKey: .context)
            personalImpact = try values.decodeIfPresent(String.self, forKey: .personalImpact)
            medicationDose = try values.decodeIfPresent(MedicationDoseDetails.self, forKey: .medicationDose)
        }

        var isValid: Bool {
            (sleepDurationMinutes.map { (0...1_440).contains($0) } ?? true) &&
            (customLabel.map { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && $0.count <= 80 } ?? true) &&
            (context.map { $0.count <= 2_000 } ?? true) &&
            (personalImpact.map { $0.count <= 500 } ?? true) &&
            (medicationDose?.isValid ?? true)
        }
    }

    let id: UUID
    let kind: Kind
    let originalText: String
    var savedText: String
    let occurredAt: Date
    let recordedAt: Date
    let origin: Origin
    let sourceRecordID: String?
    var confirmation: Confirmation
    var previousWording: [String]
    var includeInAppointment: Bool
    var voiceNote: VoiceNoteAttachment?
    var details: Details

    init(id: UUID, kind: Kind, originalText: String, savedText: String,
         occurredAt: Date, recordedAt: Date, origin: Origin,
         sourceRecordID: String?, confirmation: Confirmation,
         previousWording: [String], includeInAppointment: Bool = false,
         voiceNote: VoiceNoteAttachment? = nil, details: Details = Details()) {
        self.id = id
        self.kind = kind
        self.originalText = originalText
        self.savedText = savedText
        self.occurredAt = occurredAt
        self.recordedAt = recordedAt
        self.origin = origin
        self.sourceRecordID = sourceRecordID
        self.confirmation = confirmation
        self.previousWording = previousWording
        self.includeInAppointment = includeInAppointment
        self.voiceNote = voiceNote
        self.details = details
    }

    private enum CodingKeys: String, CodingKey {
        case id, kind, originalText, savedText, occurredAt, recordedAt
        case origin, sourceRecordID, confirmation, previousWording, includeInAppointment, voiceNote, details
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        kind = try values.decode(Kind.self, forKey: .kind)
        originalText = try values.decode(String.self, forKey: .originalText)
        savedText = try values.decode(String.self, forKey: .savedText)
        occurredAt = try values.decode(Date.self, forKey: .occurredAt)
        recordedAt = try values.decode(Date.self, forKey: .recordedAt)
        origin = try values.decode(Origin.self, forKey: .origin)
        sourceRecordID = try values.decodeIfPresent(String.self, forKey: .sourceRecordID)
        confirmation = try values.decode(Confirmation.self, forKey: .confirmation)
        previousWording = try values.decode([String].self, forKey: .previousWording)
        includeInAppointment = try values.decodeIfPresent(Bool.self, forKey: .includeInAppointment) ?? false
        voiceNote = try values.decodeIfPresent(VoiceNoteAttachment.self, forKey: .voiceNote)
        details = try values.decodeIfPresent(Details.self, forKey: .details) ?? Details()
    }

    var hasValidVoiceNote: Bool {
        guard let voiceNote else { return true }
        return kind == .note && voiceNote.isValid
    }

    var hasValidDetails: Bool {
        guard details.isValid else { return false }
        if kind == .medication { return details.medicationDose?.isValid == true }
        return details.medicationDose == nil
    }

    static func sourceKey(origin: Origin, recordID: String) -> String {
        return origin.rawValue + ":" + recordID
    }

    /// The initial wording is already shown separately. Older archives also
    /// store it as the first prior value after the first edit, so omit that one
    /// duplicate here while retaining every later correction in order.
    var priorCorrections: [String] {
        guard previousWording.first == originalText else { return previousWording }
        return Array(previousWording.dropFirst())
    }
}

enum ObservationSearch {
    static func matches(_ observation: Observation, query: String,
                        kindLabel: String, sourceLabel: String) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return true }
        let details = observation.details
        let dose = details.medicationDose
        let searchable = [
            observation.savedText, observation.originalText,
            observation.voiceNote?.spokenLanguage.label ?? "",
            kindLabel, sourceLabel, details.author.label, details.customLabel ?? "",
            details.context ?? "", details.personalImpact ?? "",
            details.sleepQuality?.label ?? "", details.energyLevel?.label ?? "",
            details.mood?.label ?? "", dose?.medicationName ?? "",
            dose?.prescribedDose ?? "", dose?.status.rawValue ?? ""
        ] + observation.previousWording
        return searchable.contains { $0.localizedCaseInsensitiveContains(needle) }
    }
}

enum ObservationTimeLabels {
    /// Manual notes do not have a separate event-time field, so the diary's
    /// timestamp is the time it was recorded. External events can carry a
    /// source occurrence time and a later receipt time.
    static func primary(for observation: Observation, dateLabel: (Date) -> String) -> String {
        if observation.origin == .manual {
            return "Recorded in ParkinKind: \(dateLabel(observation.recordedAt))"
        }
        return "Occurred: \(dateLabel(observation.occurredAt))"
    }

    static func secondaryRecorded(for observation: Observation,
                                  dateLabel: (Date) -> String) -> String? {
        guard observation.origin != .manual,
              observation.recordedAt != observation.occurredAt else { return nil }
        return "Recorded in ParkinKind: \(dateLabel(observation.recordedAt))"
    }

    static func primaryDisplay(for observation: Observation) -> String {
        primary(for: observation) { $0.formatted(date: .abbreviated, time: .shortened) }
    }

    static func secondaryRecordedDisplay(for observation: Observation) -> String? {
        secondaryRecorded(for: observation) { $0.formatted(date: .abbreviated, time: .shortened) }
    }
}

/// The Appointment screen and print/export output use the same eligibility and
/// ordering rules so displayed counts cannot drift from the generated report.
enum AppointmentReport {
    private static let kinds = Observation.Kind.allCases

    static func orderedEntries(from observations: [Observation]) -> [Observation] {
        observations.sorted { lhs, rhs in
            if lhs.occurredAt != rhs.occurredAt { return lhs.occurredAt > rhs.occurredAt }
            if lhs.recordedAt != rhs.recordedAt { return lhs.recordedAt > rhs.recordedAt }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }

    static func selectedEntries(from observations: [Observation]) -> [Observation] {
        orderedEntries(from: observations.filter {
            $0.confirmation == .userConfirmed && $0.includeInAppointment
        })
    }

    /// Applies appointment filters to the same confirmed, included entries
    /// used by the report. Date ranges use the time the entry was saved here.
    static func filteredEntries(from observations: [Observation],
                                recordedIn range: DateInterval? = nil,
                                category: Observation.Category? = nil) -> [Observation] {
        selectedEntries(from: observations.filter { item in
            let dateMatches = range.map { item.recordedAt >= $0.start && item.recordedAt < $0.end } ?? true
            let categoryMatches = category.map { item.kind.category == $0 } ?? true
            return dateMatches && categoryMatches
        })
    }

    /// Confirmed records that remain saved in History but have not been
    /// selected for this report. Filtering never changes their selection flag.
    static func availableEntries(from observations: [Observation],
                                 recordedIn range: DateInterval? = nil,
                                 category: Observation.Category? = nil) -> [Observation] {
        orderedEntries(from: observations.filter { item in
            guard item.confirmation == .userConfirmed, !item.includeInAppointment else { return false }
            let dateMatches = range.map { item.recordedAt >= $0.start && item.recordedAt < $0.end } ?? true
            let categoryMatches = category.map { item.kind.category == $0 } ?? true
            return dateMatches && categoryMatches
        })
    }

    /// Builds a factual text report from the same selected entries used by the
    /// UI. A delayed external event records both when it occurred and when this
    /// diary received it; unchanged manual entries avoid a redundant second time.
    static func text(from observations: [Observation],
                     kindLabel: (Observation.Kind) -> String,
                     sourceLabel: (Observation.Origin) -> String,
                     dateLabel: (Date) -> String) -> String {
        let entries = selectedEntries(from: observations)
        guard !entries.isEmpty else { return "" }

        let totals = kinds.compactMap { kind -> String? in
            let count = entries.filter { $0.kind == kind }.count
            return count > 0 ? "\(kindLabel(kind)): \(count)" : nil
        }
        let lines = entries.map { item in
            var parts = [
                "\(ObservationTimeLabels.primary(for: item, dateLabel: dateLabel)) · \(kindLabel(item.kind)) · \(sourceLabel(item.origin))",
                "Recorded by: \(item.details.author.label)",
                "Recorded wording: \(item.savedText)"
            ]
            if let customLabel = item.details.customLabel, !customLabel.isEmpty {
                parts.append("Custom observation label: \(customLabel)")
            }
            if let context = item.details.context, !context.isEmpty { parts.append("Context: \(context)") }
            if let impact = item.details.personalImpact, !impact.isEmpty { parts.append("Personal impact: \(impact)") }
            if let minutes = item.details.sleepDurationMinutes {
                parts.append("Self-reported sleep duration: \(minutes / 60) h \(minutes % 60) min")
            }
            if let quality = item.details.sleepQuality { parts.append("Self-reported sleep quality: \(quality.label)") }
            if let energy = item.details.energyLevel { parts.append("Self-reported energy: \(energy.label)") }
            if let mood = item.details.mood { parts.append("Self-reported mood: \(mood.label)") }
            if let dose = item.details.medicationDose {
                parts.append("Medication: \(dose.medicationName) · prescribed dose as entered: \(dose.prescribedDose)")
                parts.append("Schedule time: \(dateLabel(dose.scheduledAt)) · status: \(dose.status.rawValue)")
                if let intakeAt = dose.intakeAt { parts.append("User-recorded intake time: \(dateLabel(intakeAt))") }
                if dose.status == .taken {
                    parts.append("This is a user-entered record and does not verify ingestion.")
                }
            }
            if let recorded = ObservationTimeLabels.secondaryRecorded(for: item, dateLabel: dateLabel) {
                parts.append(recorded)
            }
            if let sourceRecordID = item.sourceRecordID {
                parts.append("Source reference: \(sourceRecordID)")
            }
            if let voiceNote = item.voiceNote {
                parts.append("Original audio retained on this iPhone; not transcribed. Spoken language tag: \(voiceNote.spokenLanguage.label). Audio is not embedded in this printable report.")
            }
            if item.savedText != item.originalText || !item.priorCorrections.isEmpty {
                parts.append("Originally recorded: \(item.originalText)")
                parts += item.priorCorrections.enumerated().map {
                    "Earlier wording \($0.offset + 1): \($0.element)"
                }
            }
            return parts.joined(separator: "\n")
        }
        return (["ParkinKind — selected observations", "Factual list for appointment preparation", ""] +
                totals + [""] + lines).joined(separator: "\n\n")
    }
}

struct ObservationArchive: Equatable {
    var observations: [Observation]
    var medicationPlans: [MedicationPlan] = []
    // A deleted watch event's opaque source key remains so delayed repeat delivery
    // cannot silently resurrect it. No note text is retained in this tombstone.
    var processedSourceKeys: Set<String>
}

enum ObservationSaveIntent {
    case ordinary
    case explicitUserAction
    case watchDelivery(occurredAt: Date)
}

protocol ObservationVault {
    func loadArchive() throws -> ObservationArchive
    func saveArchive(_ archive: ObservationArchive, intent: ObservationSaveIntent) throws
    func deleteAll() throws
}

struct ExternalEventCandidate: Equatable {
    let source: String
    let sourceRecordID: String
    let occurredAt: Date
    let count: Int
    let sourceLabel: String
}

protocol ExternalEventSource {
    var sourceID: String { get }
    func historicalCandidates() throws -> [ExternalEventCandidate]
}

enum ObservationDeduplication {
    static func isDuplicate(_ candidate: ExternalEventCandidate, in observations: [Observation]) -> Bool {
        return observations.contains { item in
            item.origin.rawValue == candidate.source && item.sourceRecordID == candidate.sourceRecordID
        }
    }
}
