import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif

@MainActor
final class LiveActivityManager {
    private let isEnabled: Bool

    init(isEnabled: Bool = true) {
        self.isEnabled = isEnabled
    }

    func startOrUpdate(
        spec: LiveActivitySpec,
        startDate: Date,
        endDate: Date,
        integrityPercent: Int,
        themeID: String,
        brandTitle: String,
        metricLabel: String,
        senderName: String = "",
        signalCode: String = "",
        storyID: String,
        sessionID: String,
        language: AppLanguage
    ) async {
        guard isEnabled else { return }
        #if canImport(ActivityKit) && !targetEnvironment(macCatalyst)
        guard #available(iOS 17.0, *) else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let statusWord: String = switch (integrityPercent, language) {
        case (80..., .tr): "Çok İyi"
        case (80..., .en): "Great"
        case (55..., .tr): "İyi"
        case (55..., .en): "Good"
        case (35..., .tr): "Gergin"
        case (35..., .en): "Tense"
        case (_, .tr): "Kritik"
        case (_, .en): "Critical"
        }

        let readyTitle: String = if !senderName.isEmpty {
            language == .tr ? "\(senderName) hatta döndü — Yeni mesaj var" : "\(senderName) is back — New message"
        } else {
            language == .tr ? "Hazır — Yeni mesaj var" : "Ready — New message"
        }
        let readyShortTitle = language == .tr ? "Yeni" : "New"

        let state = OpenLineActivityAttributes.ContentState(
            phase: spec.phase,
            currentStage: spec.currentStage,
            totalStages: spec.totalStages,
            stageLabels: spec.stages.map { $0.text(for: language) },
            shortTitle: spec.shortTitle.text(for: language),
            statusBody: spec.statusBody.text(for: language),
            readyTitle: readyTitle,
            readyShortTitle: readyShortTitle,
            iconName: spec.icon,
            integrityPercent: integrityPercent,
            themeID: themeID,
            brandTitle: brandTitle,
            metricLabel: metricLabel,
            senderName: senderName,
            signalCode: signalCode,
            statusWord: statusWord,
            startDate: startDate,
            endDate: endDate
        )

        let content = ActivityContent(state: state, staleDate: endDate)

        if let existing = Activity<OpenLineActivityAttributes>.activities.first(where: { $0.attributes.storySessionID == sessionID }) {
            await existing.update(content)
        } else {
            let attrs = OpenLineActivityAttributes(storyID: storyID, storySessionID: sessionID)
            _ = try? Activity.request(attributes: attrs, content: content, pushType: nil)
        }
        #endif
    }

    func end(sessionID: String) async {
        guard isEnabled else { return }
        #if canImport(ActivityKit) && !targetEnvironment(macCatalyst)
        guard #available(iOS 17.0, *) else { return }
        for activity in Activity<OpenLineActivityAttributes>.activities where activity.attributes.storySessionID == sessionID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }
}
