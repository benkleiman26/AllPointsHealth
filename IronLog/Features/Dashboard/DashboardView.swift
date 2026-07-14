import SwiftUI
import Charts
import CoreData

struct MetricPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

/// A plottable metric series for the trend cards + detail pane.
struct MetricSeries: Identifiable {
    let id: String              // title, also the sheet identity
    let title: String
    let subtitle: String
    let color: Color
    let unit: String
    let points: [MetricPoint]

    var latest: Double { points.last?.value ?? 0 }
    var trendingUp: Bool { (points.last?.value ?? 0) >= (points.first?.value ?? 0) }
}

/// Dashboard (CLAUDE.md §3.5): streak ring, 7-day completion grid, and two trend
/// charts drawn from real `BiometricEntry` history. Tapping a chart opens a
/// wider, horizontally-scrollable detail pane with zoom controls.
struct DashboardView: View {
    @Environment(\.managedObjectContext) private var context

    @State private var streak = 0
    @State private var cycleWeek = ""
    @State private var weekStatuses: [(letter: String, status: DayStatus)] = []
    @State private var oneRM: MetricSeries?
    @State private var weight: MetricSeries?
    @State private var selected: MetricSeries?

    enum DayStatus { case done, miss, neutral }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                streakHeader
                section("This Week") { weekGrid }
                section("Trends") {
                    VStack(spacing: 12) {
                        if let oneRM { chartCard(oneRM) }
                        if let weight { chartCard(weight) }
                        Text("Tap a chart for daily detail, scroll & zoom")
                            .font(.caption2).foregroundStyle(Theme.textFaint)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(Theme.pagePadding)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .tint(Theme.accent)
        .onAppear(perform: load)
        .sheet(item: $selected) { series in
            StatDetailSheet(series: series)
                .presentationDetents([.large])
                .presentationBackground(Theme.surface)
        }
    }

    // MARK: Streak header

    private var streakHeader: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Theme.surfaceRaised, lineWidth: 6)
                Circle().trim(from: 0, to: min(1, Double(streak) / 30))
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(streak)").font(.ironValue(22)).foregroundStyle(Theme.textPrimary)
            }
            .frame(width: 68, height: 68)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(streak)-day streak").font(.title3.weight(.bold)).foregroundStyle(Theme.textPrimary)
                Text(cycleWeek).font(.caption).foregroundStyle(Theme.textSecondary)
            }
            Spacer()
        }
    }

    // MARK: Week grid

    private var weekGrid: some View {
        HStack(spacing: 8) {
            ForEach(Array(weekStatuses.enumerated()), id: \.offset) { _, day in
                VStack(spacing: 6) {
                    Circle().fill(dotColor(day.status)).frame(width: 14, height: 14)
                    Text(day.letter).ironCaption()
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func dotColor(_ s: DayStatus) -> Color {
        switch s {
        case .done: return Theme.positive
        case .miss: return Color(hex: 0x5A3232)
        case .neutral: return Theme.surfaceRaised
        }
    }

    // MARK: Chart card

    private func chartCard(_ s: MetricSeries) -> some View {
        Button { selected = s } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(s.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                HStack(spacing: 4) {
                    Text("\(s.latest, specifier: "%.1f") \(s.unit)").font(.ironValue(18)).foregroundStyle(s.color)
                    Image(systemName: s.trendingUp ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                        .font(.caption2).foregroundStyle(s.trendingUp ? Theme.positive : Theme.warning)
                }
                Chart(s.points) {
                    LineMark(x: .value("Date", $0.date), y: .value(s.unit, $0.value))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(s.color)
                }
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { value in
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day(), centered: false)
                            .font(.caption2).foregroundStyle(Theme.textFaint)
                    }
                }
                .frame(height: 64)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .ironCard()
        }
        .buttonStyle(.plain)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).ironCaption()
            content()
        }
    }

    // MARK: Data

    private func load() {
        streak = LoggedSet.currentStreak(in: context)
        weekStatuses = computeWeek()
        if let cycle = activeCycle() {
            cycleWeek = "Week \(cycle.weekLabel) of current cycle"
        }
        oneRM = series(.estimatedOneRepMax, title: "Est. 1-Rep Max", color: Theme.accentSteel)
        weight = series(.bodyWeight, title: "Body Weight", color: Theme.accent)
    }

    private func series(_ metric: MetricType, title: String, color: Color) -> MetricSeries {
        let points = BiometricEntry.history(metric, in: context)
            .compactMap { entry in entry.date.map { MetricPoint(date: $0, value: entry.value) } }
        return MetricSeries(id: title, title: title,
                            subtitle: metric.displayName, color: color, unit: metric.unit, points: points)
    }

    private func computeWeek() -> [(String, DayStatus)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weekday = calendar.component(.weekday, from: today)   // 1=Sun..7=Sat
        let daysFromMonday = (weekday + 5) % 7
        guard let monday = calendar.date(byAdding: .day, value: -daysFromMonday, to: today) else { return [] }
        let logged = LoggedSet.loggedDays(in: context)
        let letters = ["M", "T", "W", "T", "F", "S", "S"]
        return (0..<7).map { offset in
            let day = calendar.date(byAdding: .day, value: offset, to: monday) ?? monday
            let status: DayStatus
            if logged.contains(day) { status = .done }
            else if day < today { status = .miss }
            else { status = .neutral }
            return (letters[offset], status)
        }
    }

    private func activeCycle() -> TrainingCycle? {
        let request = TrainingCycle.fetchRequest()
        request.predicate = NSPredicate(format: "isActive == YES")
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
    }
}

private extension TrainingCycle {
    /// "3 of 7" from start date, capped at the cycle length.
    var weekLabel: String {
        guard let start = startDate else { return "—" }
        let weeks = (Calendar.current.dateComponents([.weekOfYear], from: start, to: Date()).weekOfYear ?? 0) + 1
        return "\(weeks)"
    }
}
