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
                    eyebrow: "Pathly MVP",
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
                        Text("Want a fast test drive?")
                            .font(.headline)
                        Text("Load the built-in university demo and see the rule-based planner generate a realistic week right away.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Button {
                            if viewModel.loadDemo(in: modelContext) {
                                onFinished()
                            }
                        } label: {
                            Label("Use Demo Data", systemImage: "sparkles.rectangle.stack")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(PathlyTheme.accent)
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
                                            Text(goal.targetDate.formatted(date: .abbreviated, time: .omitted))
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
                            value: viewModel.displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Student" : viewModel.displayName
                        )
                    }
                }

                DashboardCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("What happens next")
                            .font(.headline)
                        Text("Today’s screen will show your highest-priority tasks first. Completing, partially finishing, or skipping them will automatically reshape the next 7 days.")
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

    private func heroStepCard(eyebrow: String, title: String, message: String) -> some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(PathlyTheme.heroGradient)

            VStack(alignment: .leading, spacing: 10) {
                Text(eyebrow.uppercased())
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
