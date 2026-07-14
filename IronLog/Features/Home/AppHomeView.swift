import SwiftUI
import CoreData

/// App Home launcher (CLAUDE.md §3.2): time-of-day greeting, inline mini-stat
/// cards (tap → Dashboard), and launcher tiles. Exact spacing will be trued up
/// against the mockup; structure and behavior follow the spec + captured screen.
struct AppHomeView: View {
    @Environment(\.managedObjectContext) private var context

    @State private var name = ""
    @State private var est1RM: Double?
    @State private var bodyWeight: Double?
    @State private var bodyWeightTrend: Double = 0   // latest minus previous
    @State private var completedThisWeek = 0
    @State private var oneRMSpark: [Double] = []
    @State private var weightSpark: [Double] = []
    @State private var programName = TrainingProgram.hypertrophy.displayName

    @State private var path: [AppRoute] = []
    @State private var didAttemptResume = false

    private let dateText = Date().formatted(.dateTime.weekday(.wide).month().day())

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    statCards
                    tiles
                }
                .padding(Theme.pagePadding)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .workouts: WorkoutsView()
                case let .activeWorkout(resume): ActiveWorkoutView(resume: resume)
                case .dashboard: DashboardView()
                case .settings: SettingsView()
                case .biometrics: BiometricsView()
                case .user: UserView()
                default: ComingSoonView(route: route)
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accent)
        .onAppear {
            load()
            resumeInProgressWorkoutIfNeeded()
        }
    }

    /// On a cold launch, jump straight to the in-progress set if a workout was
    /// left mid-session (CLAUDE.md §3.4). Runs once so popping back to Home
    /// during the session doesn't re-trap the user in Active Workout.
    private func resumeInProgressWorkoutIfNeeded() {
        guard !didAttemptResume else { return }
        didAttemptResume = true
        if InProgressWorkoutState.singleton(in: context).isActive {
            path = [.activeWorkout(resume: true)]
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(dateText).ironCaption()
            Text("\(Greeting.forNow()), \(name.isEmpty ? "there" : name)")
                .font(.ironHeading()).foregroundStyle(Theme.textPrimary)
            HStack(spacing: 8) {
                Circle().fill(Theme.accent).frame(width: 8, height: 8)
                Text("\(completedThisWeek)-day week · keep it up")
                    .font(.footnote.weight(.medium)).foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Theme.surface, in: Capsule())
        }
    }

    // MARK: Mini-stat cards

    private var statCards: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                NavigationLink(value: AppRoute.dashboard) {
                    statCard("Est. 1RM",
                             value: est1RM.map { MetricType.estimatedOneRepMax.formatted($0) } ?? "—",
                             valueColor: Theme.accentSteel, spark: oneRMSpark, sparkColor: Theme.accentSteel)
                }
                NavigationLink(value: AppRoute.dashboard) {
                    statCard("Body Weight",
                             value: bodyWeight.map { MetricType.bodyWeight.formatted($0) } ?? "—",
                             valueColor: Theme.accent, spark: weightSpark, sparkColor: Theme.accent,
                             trend: bodyWeightTrend)
                }
                NavigationLink(value: AppRoute.dashboard) {
                    weekCard
                }
            }
            .buttonStyle(.plain)
            Text("Tap any stat for full trends & history")
                .font(.caption2).foregroundStyle(Theme.textFaint)
                .frame(maxWidth: .infinity)
        }
    }

    private func statCard(_ label: String, value: String, valueColor: Color,
                          spark: [Double], sparkColor: Color, trend: Double? = nil) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).ironCaption().lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: 4) {
                Text(value).font(.ironValue(18)).foregroundStyle(valueColor)
                    .lineLimit(1).minimumScaleFactor(0.55)
                if let trend { trendArrow(trend) }
            }
            if spark.count > 1 { MiniSparkline(values: spark, color: sparkColor) }
            else { Spacer(minLength: 28) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ironCard()
    }

    private var weekCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("This Week").ironCaption().lineLimit(1).minimumScaleFactor(0.7)
            Text("\(completedThisWeek) / 7").font(.ironValue(18)).foregroundStyle(Theme.textPrimary)
                .lineLimit(1).minimumScaleFactor(0.55)
            HStack(spacing: 5) {
                ForEach(0..<7, id: \.self) { i in
                    Circle()
                        .fill(i < completedThisWeek ? Theme.positive : Theme.surfaceRaised)
                        .frame(width: 8, height: 8)
                }
            }
            .frame(height: 28, alignment: .center)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ironCard()
    }

    private func trendArrow(_ trend: Double) -> some View {
        let down = trend < 0
        return Image(systemName: down ? "arrow.down.right" : "arrow.up.right")
            .font(.caption2.weight(.bold))
            .foregroundStyle(down ? Theme.positive : Theme.warning)
    }

    // MARK: Launcher tiles

    private var tiles: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            tile(.workouts, systemImage: "dumbbell.fill", subtitle: programName)
            tile(.biometrics, systemImage: "heart.text.square.fill", subtitle: "Weigh-ins & body comp")
            tile(.settings, systemImage: "gearshape.fill", subtitle: "Program · equipment · limits")
            tile(.user, systemImage: "person.fill", subtitle: name.isEmpty ? "Profile" : "@\(username)")
        }
    }

    @State private var username = ""

    private func tile(_ route: AppRoute, systemImage: String, subtitle: String) -> some View {
        NavigationLink(value: route) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: systemImage).font(.title2).foregroundStyle(Theme.accent)
                Spacer(minLength: 12)
                Text(route.title).font(.headline).foregroundStyle(Theme.textPrimary)
                Text(subtitle).font(.caption).foregroundStyle(Theme.textSecondary).lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 110, alignment: .leading)
            .ironCard()
        }
        .buttonStyle(.plain)
    }

    // MARK: Data

    private func load() {
        if let profile = UserProfile.current(in: context) {
            name = profile.name ?? ""
            username = profile.username ?? ""
        }
        est1RM = BiometricEntry.latest(.estimatedOneRepMax, in: context)?.value
        let weightHistory = BiometricEntry.history(.bodyWeight, in: context)
        bodyWeight = weightHistory.last?.value
        if weightHistory.count >= 2 {
            bodyWeightTrend = weightHistory[weightHistory.count - 1].value - weightHistory[weightHistory.count - 2].value
        }
        weightSpark = weightHistory.suffix(20).map(\.value)
        oneRMSpark = BiometricEntry.history(.estimatedOneRepMax, in: context).suffix(20).map(\.value)
        completedThisWeek = LoggedSet.completedDaysThisWeek(in: context)

        if let cycle = activeCycle(), let raw = cycle.trainingProgram,
           let program = TrainingProgram(rawValue: raw) {
            programName = program.displayName
        }
    }

    private func activeCycle() -> TrainingCycle? {
        let request = TrainingCycle.fetchRequest()
        request.predicate = NSPredicate(format: "isActive == YES")
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
    }
}
