import SwiftUI
import Charts

/// The stat detail pop-out (CLAUDE.md §3.5): a wider, horizontally-scrollable
/// chart with +/- zoom and dated x-axis labels. Tapping the header closes it.
struct StatDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let series: MetricSeries

    /// Visible window in days per zoom level (higher zoom = fewer days = wider spacing).
    private let windows = [90, 45, 21, 10]
    @State private var zoomIndex = 0

    private var visibleSeconds: TimeInterval { Double(windows[zoomIndex]) * 86_400 }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Capsule().fill(Theme.stroke).frame(width: 40, height: 5)
                .frame(maxWidth: .infinity).padding(.top, 10)

            Button(action: { dismiss() }) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(series.title).font(.headline).foregroundStyle(Theme.textPrimary)
                        Text("\(series.latest, specifier: "%.1f") \(series.unit), trending \(series.trendingUp ? "up" : "down")")
                            .font(.caption).foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.up").font(.subheadline.weight(.bold)).foregroundStyle(Theme.textFaint)
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 16) {
                zoomButton("minus") { if zoomIndex > 0 { zoomIndex -= 1 } }
                Text("Zoom: \(zoomIndex + 1)×").font(.subheadline.monospacedDigit()).foregroundStyle(Theme.textSecondary)
                zoomButton("plus") { if zoomIndex < windows.count - 1 { zoomIndex += 1 } }
                Spacer()
            }

            Chart(series.points) {
                LineMark(x: .value("Date", $0.date), y: .value(series.unit, $0.value))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(series.color)
                PointMark(x: .value("Date", $0.date), y: .value(series.unit, $0.value))
                    .foregroundStyle(series.color).symbolSize(14)
            }
            .chartScrollableAxes(.horizontal)
            .chartXVisibleDomain(length: visibleSeconds)
            .chartXAxis {
                AxisMarks(values: .stride(by: .weekOfYear, count: 1)) {
                    AxisGridLine().foregroundStyle(Theme.stroke.opacity(0.4))
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        .font(.caption2).foregroundStyle(Theme.textFaint)
                }
            }
            .chartYAxis {
                AxisMarks { AxisValueLabel().font(.caption2).foregroundStyle(Theme.textFaint) }
            }
            .frame(height: 200)

            Text("Swipe to scroll through time · use +/− to zoom")
                .font(.caption2).foregroundStyle(Theme.textFaint)
                .frame(maxWidth: .infinity)

            Spacer()
        }
        .padding(Theme.pagePadding)
    }

    private func zoomButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.headline.weight(.bold))
                .frame(width: 40, height: 40)
                .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .foregroundStyle(Theme.textPrimary)
        }
    }
}
