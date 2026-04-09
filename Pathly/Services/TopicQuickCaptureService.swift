import Foundation
import SwiftData
import SwiftUI

struct TopicQuickCaptureResult {
    let createdCount: Int
    let duplicateCount: Int
}

enum TopicQuickCaptureError: LocalizedError {
    case subjectNameRequired
    case topicsRequired

    var errorDescription: String? {
        switch self {
        case .subjectNameRequired:
            return PathlyL10n.string(
                "error.quick_capture.subject_name_required",
                fallback: "Give the subject a name before adding its topics."
            )
        case .topicsRequired:
            return PathlyL10n.string(
                "error.quick_capture.topics_required",
                fallback: "Paste at least one topic, one topic per line."
            )
        }
    }
}

final class TopicQuickCaptureService {
    @discardableResult
    func createSubjectAndTopics(
        subjectName: String,
        goal: StudyGoal?,
        topicInput: String,
        defaultMinutes: Int = 90,
        in context: ModelContext
    ) throws -> TopicQuickCaptureResult {
        let trimmedSubjectName = subjectName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSubjectName.isEmpty else {
            throw TopicQuickCaptureError.subjectNameRequired
        }

        let drafts = parseTopicDrafts(from: topicInput, defaultMinutes: defaultMinutes)
        guard !drafts.isEmpty else {
            throw TopicQuickCaptureError.topicsRequired
        }

        let subject = Subject(
            name: trimmedSubjectName,
            colorName: try nextSubjectColor(in: context)
        )
        context.insert(subject)

        return insertTopics(from: drafts, for: subject, goal: goal, in: context)
    }

    @discardableResult
    func createTopics(
        topicInput: String,
        for subject: Subject,
        goal: StudyGoal?,
        defaultMinutes: Int = 90,
        in context: ModelContext
    ) throws -> TopicQuickCaptureResult {
        let drafts = parseTopicDrafts(from: topicInput, defaultMinutes: defaultMinutes)
        guard !drafts.isEmpty else {
            throw TopicQuickCaptureError.topicsRequired
        }

        return insertTopics(from: drafts, for: subject, goal: goal, in: context)
    }

    private func insertTopics(
        from drafts: [TopicDraft],
        for subject: Subject,
        goal: StudyGoal?,
        in context: ModelContext
    ) -> TopicQuickCaptureResult {
        var existingTopicKeys = Set(subject.topics.map(\.name).map(\.topicKey))
        var createdCount = 0
        var duplicateCount = 0

        for draft in drafts {
            let normalizedKey = draft.name.topicKey
            guard !existingTopicKeys.contains(normalizedKey) else {
                duplicateCount += 1
                continue
            }

            context.insert(
                Topic(
                    subject: subject,
                    goal: goal,
                    name: draft.name,
                    estimatedMinutesTotal: draft.estimatedMinutes,
                    weaknessLevel: 3,
                    importanceWeight: 1.0
                )
            )

            existingTopicKeys.insert(normalizedKey)
            createdCount += 1
        }

        return TopicQuickCaptureResult(
            createdCount: createdCount,
            duplicateCount: duplicateCount
        )
    }

    private func parseTopicDrafts(from input: String, defaultMinutes: Int) -> [TopicDraft] {
        input
            .split(whereSeparator: \.isNewline)
            .compactMap { parseTopicLine(String($0), defaultMinutes: defaultMinutes) }
    }

    private func parseTopicLine(_ line: String, defaultMinutes: Int) -> TopicDraft? {
        let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLine.isEmpty else { return nil }

        for pattern in Self.linePatterns {
            if let draft = pattern.match(in: trimmedLine) {
                return draft
            }
        }

        return TopicDraft(name: trimmedLine, estimatedMinutes: defaultMinutes)
    }

    private func nextSubjectColor(in context: ModelContext) throws -> String? {
        let subjects = try context.fetch(
            FetchDescriptor<Subject>(
                sortBy: [SortDescriptor(\.createdAt)]
            )
        )

        guard !PathlyTheme.subjectPalette.isEmpty else { return nil }
        return PathlyTheme.subjectPalette[subjects.count % PathlyTheme.subjectPalette.count]
    }

    private static let linePatterns = [
        TopicLinePattern(pattern: #"^(.*?)\s*\|\s*(\d{2,4})\s*(?:m|min|mins|minutes)?$"#),
        TopicLinePattern(pattern: #"^(.*?)\s*[-–]\s*(\d{2,4})\s*(?:m|min|mins|minutes)?$"#),
        TopicLinePattern(pattern: #"^(.*?)\s*\((\d{2,4})\s*(?:m|min|mins|minutes)?\)$"#)
    ]
}

private struct TopicDraft {
    let name: String
    let estimatedMinutes: Int
}

private struct TopicLinePattern {
    let regex: NSRegularExpression

    init(pattern: String) {
        self.regex = try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
    }

    func match(in line: String) -> TopicDraft? {
        let lineRange = NSRange(line.startIndex..<line.endIndex, in: line)
        guard let match = regex.firstMatch(in: line, options: [], range: lineRange) else {
            return nil
        }

        guard
            let nameRange = Range(match.range(at: 1), in: line),
            let minutesRange = Range(match.range(at: 2), in: line)
        else {
            return nil
        }

        let name = line[nameRange].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }

        let estimatedMinutes = max(Int(line[minutesRange]) ?? 90, 15)
        return TopicDraft(name: name, estimatedMinutes: estimatedMinutes)
    }
}

private extension String {
    var topicKey: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}
