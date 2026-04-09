import SwiftUI
import SwiftData

struct OnboardingFlowView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\UserProfile.createdAt)]) private var profiles: [UserProfile]
    @Query(sort: [SortDescriptor(\StudyGoal.targetDate)]) private var goals: [StudyGoal]
    @Query(sort: [SortDescriptor(\Subject.createdAt)]) private var subjects: [Subject]
    @Query(sort: [SortDescriptor(\Topic.createdAt)]) private var topics: [Topic]
    @Query(
        sort: [
            SortDescriptor(\AvailabilityBlock.weekdayValue),
            SortDescriptor(\AvailabilityBlock.startHour)
        ]
    ) private var blocks: [AvailabilityBlock]

    let onFinished: () -> Void

    @State private var viewModel = OnboardingViewModel()
    @State private var activeSheet: ActiveSheet?
    @State private var quickSubjectName = ""
    @State private var quickTopicInput = ""
    @State private var quickDefaultMinutes = 90
    @State private var quickGoalID: UUID?
    @State private var quickSetupMessage: String?
    @State private var availabilityPresetMessage: String?

    private let quickCaptureService = TopicQuickCaptureService()
    private let availabilityTemplateService = AvailabilityTemplateService()
    private let planningEngine = PlanningEngine()

    private enum ActiveSheet: Identifiable {
        case goal(StudyGoal?)
        case subject(Subject?)
        case topic(subject: Subject, topic: Topic?)
        case block(AvailabilityBlock?)

        var id: String {
            switch self {
            case .goal(let goal):
                return "goal-\(goal?.id.uuidString ?? "new")"
            case .subject(let subject):
                return "subject-\(subject?.id.uuidString ?? "new")"
            case .topic(let subject, let topic):
                return "topic-\(subject.id.uuidString)-\(topic?.id.uuidString ?? "new")"
            case .block(let block):
                return "block-\(block?.id.uuidString ?? "new")"
            }
        }
    }

    var body: some View {
        NavigationStack {
            PathlyScreen {
                VStack(spacing: 0) {
                    TabView(selection: $viewModel.currentStep) {
                        welcomeStep.tag(0)
                        setupStep.tag(1)
                        availabilityStep.tag(2)
                        finishStep.tag(3)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))

                    footer
                }
                .padding(.vertical, 18)
            }
            .navigationBarHidden(true)
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .goal(let goal):
                    GoalEditorView(goal: goal)
                case .subject(let subject):
                    SubjectEditorView(subject: subject)
                case .topic(let subject, let topic):
                    TopicEditorView(subject: subject, topic: topic)
                case .block(let block):
                    AvailabilityBlockEditorView(block: block)
                }
            }
            .onAppear {
                viewModel.load(profile: profiles.first)
            }
            .alert("Pathly couldn't finish setup", isPresented: .constant(viewModel.errorMessage != nil), actions: {
                Button("OK", role: .cancel) {
                    viewModel.errorMessage = nil
                }
            }, message: {
                Text(viewModel.errorMessage ?? "")
            })
        }
    }

    private var welcomeStep: some View {
        ScrollView {
            VStack(spacing: 16) {
                heroStepCard(
                    eyebrow: "Pathly",
                    title: "Build a realistic study plan in a few minutes.",
                    message: "Start with your name, then add the subjects, deadlines, and study time the planning engine needs."
                )

                DashboardCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("What should we call you?")
                            .font(.headline)
                        TextField("Display name", text: $viewModel.displayName)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                DashboardCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("What to expect")
                            .font(.headline)
                        Text("Pathly turns your subjects, topics, and available study hours into a realistic weekly plan that keeps adapting as you complete work.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var setupStep: some View {
        ScrollView {
            VStack(spacing: 16) {
                heroStepCard(
                    eyebrow: "Step 2",
                    title: "Add the exams and topics that matter.",
                    message: "Weakness levels, estimates, and target dates are what make the plan adaptive instead of random."
                )

                DashboardCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Quick setup", systemImage: "wand.and.stars")
                            .font(.headline)
                            .foregroundStyle(PathlyTheme.ink)

                        Text("Create a subject and paste its outline in one shot. Pathly will fill in sensible defaults so you can refine later instead of up front.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        TextField("Subject name", text: $quickSubjectName)
                            .textFieldStyle(.roundedBorder)

                        TextField(
                            "Functions\nLimits\nDerivatives\nIntegrals | 120",
                            text: $quickTopicInput,
                            axis: .vertical
                        )
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(6...10)

                        Picker("Default workload", selection: $quickDefaultMinutes) {
                            Text("45m").tag(45)
                            Text("90m").tag(90)
                            Text("150m").tag(150)
                        }
                        .pickerStyle(.segmented)

                        Picker("Attach to goal", selection: $quickGoalID) {
                            Text("None").tag(UUID?.none)
                            ForEach(goals) { goal in
                                Text(goal.title).tag(UUID?.some(goal.id))
                            }
                        }
                        .pickerStyle(.menu)

                        Button {
                            createQuickSubject()
                        } label: {
                            Label("Create Subject + Topics", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(PathlyTheme.accent)
                        .disabled(
                            quickSubjectName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                            quickTopicInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        )

                        if let quickSetupMessage {
                            Text(quickSetupMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                DashboardCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Goals")
                                .font(.headline)
                            Spacer()
                            Button("Add") {
                                activeSheet = .goal(nil)
                            }
                        }

                        if goals.isEmpty {
                            Text("Add an exam or target date to activate urgency boosts.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(goals) { goal in
                                Button {
                                    activeSheet = .goal(goal)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(goal.title)
                                                .foregroundStyle(PathlyTheme.ink)
                                            Text(goal.targetDate, format: Date.FormatStyle(date: .abbreviated, time: .omitted))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .foregroundStyle(.tertiary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                DashboardCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Subjects")
                                .font(.headline)
                            Spacer()
                            Button("Add") {
                                activeSheet = .subject(nil)
                            }
                        }

                        if subjects.isEmpty {
                            Text("Add at least one subject, then add topics inside it.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(subjects) { subject in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Text(subject.name)
                                            .font(.subheadline.weight(.semibold))
                                        Spacer()
                                        Button("Edit") {
                                            activeSheet = .subject(subject)
                                        }
                                        .font(.caption.weight(.semibold))
                                    }

                                    let subjectTopics = topics.filter { $0.subject.id == subject.id }
                                    if subjectTopics.isEmpty {
                                        Text("No topics yet.")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    } else {
                                        ForEach(subjectTopics) { topic in
                                            Button {
                                                activeSheet = .topic(subject: subject, topic: topic)
                                            } label: {
                                                HStack {
                                                    Text(topic.name)
                                                    Spacer()
                                                    Text("W\(topic.clampedWeakness)")
                                                        .font(.caption)
                                                        .foregroundStyle(.secondary)
                                                }
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }

                                    Button {
                                        activeSheet = .topic(subject: subject, topic: nil)
                                    } label: {
                                        Label("Add topic to \(subject.name)", systemImage: "plus")
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(PathlyTheme.accent)
                                }
                                .padding(14)
                                .background(PathlyTheme.accentSoft.opacity(0.5), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var availabilityStep: some View {
        ScrollView {
            VStack(spacing: 16) {
                heroStepCard(
                    eyebrow: "Step 3",
                    title: "Tell Pathly when studying actually fits.",
                    message: "The planner never schedules more minutes than the availability blocks you define here."
                )

                DashboardCard {
                    VStack(alignment: .leading, spacing: 12) {
                        AvailabilityPresetPicker { template in
                            applyAvailabilityPreset(template)
                        }

                        if let availabilityPresetMessage {
                            Text(availabilityPresetMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                DashboardCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Weekly availability")
                                .font(.headline)
                            Spacer()
                            Button("Add") {
                                activeSheet = .block(nil)
                            }
                        }

                        if blocks.isEmpty {
                            Text("Add at least one block before generating your first plan.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(Weekday.allCases) { weekday in
                                let dayBlocks = blocks.filter { $0.weekday == weekday }
                                if !dayBlocks.isEmpty {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(weekday.longName)
                                            .font(.subheadline.weight(.semibold))
                                        ForEach(dayBlocks) { block in
                                            Button {
                                                activeSheet = .block(block)
                                            } label: {
                                                HStack {
                                                    Text(block.timeRangeLabel)
                                                    Spacer()
                                                    Text("\(block.effectiveMinutes) min")
                                                }
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(14)
                                    .background(PathlyTheme.accentSoft.opacity(0.45), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var finishStep: some View {
        ScrollView {
            VStack(spacing: 16) {
                heroStepCard(
                    eyebrow: "Final Step",
                    title: "Generate your first adaptive study plan.",
                    message: "Pathly will build today plus the next 7 days using weakness, urgency, recency, missed history, and remaining workload."
                )

                DashboardCard {
                    HStack(spacing: 12) {
                        MetricTile(title: "Goals", value: "\(goals.count)")
                        MetricTile(title: "Subjects", value: "\(subjects.count)")
                        MetricTile(title: "Topics", value: "\(topics.count)")
                    }
                }

                DashboardCard {
                    HStack(spacing: 12) {
                        MetricTile(title: "Availability", value: "\(blocks.count) blocks")
                        MetricTile(
                            title: "Profile",
                            value: LocalizedStringKey(
                                viewModel.displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? PathlyL10n.string("common.student", fallback: "Student")
                                    : viewModel.displayName
                            )
                        )
                    }
                }

                DashboardCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("What happens next")
                            .font(.headline)
                        Text("Today’s screen will surface one clear next session first. Completing, logging details, or skipping it will automatically reshape the next 7 days.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            if viewModel.currentStep > 0 {
                Button("Back") {
                    viewModel.previousStep()
                }
                .buttonStyle(.bordered)
            }

            Spacer()

            if viewModel.currentStep < 3 {
                Button("Continue") {
                    if viewModel.currentStep == 0 {
                        try? viewModel.saveProfile(existingProfile: profiles.first, in: modelContext)
                    }
                    viewModel.nextStep()
                }
                .buttonStyle(.borderedProminent)
                .tint(PathlyTheme.accent)
            } else {
                Button {
                    if viewModel.finish(
                        existingProfile: profiles.first,
                        subjectCount: subjects.count,
                        topicCount: topics.count,
                        availabilityCount: blocks.count,
                        in: modelContext
                    ) {
                        onFinished()
                    }
                } label: {
                    if viewModel.isWorking {
                        ProgressView()
                    } else {
                        Text("Generate First Plan")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(PathlyTheme.accent)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private func createQuickSubject() {
        let goal = goals.first { $0.id == quickGoalID }
        let subjectName = quickSubjectName.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let result = try quickCaptureService.createSubjectAndTopics(
                subjectName: subjectName,
                goal: goal,
                topicInput: quickTopicInput,
                defaultMinutes: quickDefaultMinutes,
                in: modelContext
            )
            try modelContext.save()
            _ = try planningEngine.regeneratePlan(in: modelContext)

            let createdKey = result.createdCount == 1 ? "onboarding.quick_setup.created.singular" : "onboarding.quick_setup.created.plural"
            let createdFallback = result.createdCount == 1
                ? "Created %d topic in %@."
                : "Created %d topics in %@."
            let createdMessage = PathlyL10n.format(createdKey, fallback: createdFallback, result.createdCount, subjectName)

            if result.duplicateCount > 0 {
                let duplicateKey = result.duplicateCount == 1
                    ? "onboarding.quick_setup.duplicates.singular"
                    : "onboarding.quick_setup.duplicates.plural"
                let duplicateFallback = result.duplicateCount == 1
                    ? " %d duplicate line was skipped."
                    : " %d duplicate lines were skipped."
                quickSetupMessage = createdMessage + PathlyL10n.format(
                    duplicateKey,
                    fallback: duplicateFallback,
                    result.duplicateCount
                )
            } else {
                quickSetupMessage = createdMessage
            }
            quickSubjectName = ""
            quickTopicInput = ""
            quickGoalID = nil
            viewModel.errorMessage = nil
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }

    private func applyAvailabilityPreset(_ template: AvailabilityTemplate) {
        do {
            let result = try availabilityTemplateService.apply(template, in: modelContext)
            try modelContext.save()
            _ = try planningEngine.regeneratePlan(in: modelContext)

            if result.insertedCount > 0 {
                let key = result.insertedCount == 1
                    ? "availability.template.added.singular"
                    : "availability.template.added.plural"
                let fallback = result.insertedCount == 1
                    ? "Added %d block from %@."
                    : "Added %d blocks from %@."
                availabilityPresetMessage = PathlyL10n.format(
                    key,
                    fallback: fallback,
                    result.insertedCount,
                    template.title
                )
            } else {
                availabilityPresetMessage = PathlyL10n.format(
                    "availability.template.exists.weekly",
                    fallback: "%@ is already in your weekly plan.",
                    template.title
                )
            }
            viewModel.errorMessage = nil
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }

    private func heroStepCard(eyebrow: LocalizedStringKey, title: LocalizedStringKey, message: LocalizedStringKey) -> some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(PathlyTheme.heroGradient)

            VStack(alignment: .leading, spacing: 10) {
                Text(eyebrow)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))

                Text(title)
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(.white)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.86))
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 240)
    }
}
