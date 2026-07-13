import SwiftUI
import Charts

/// Tiny inline trend line for the App Home mini-stat cards. Full, interactive
/// charts live on the Dashboard (Phase 5).
struct MiniSparkline: View {
    let values: [Double]
    var color: Color = Theme.accent

    var body: some View {
        Chart(Array(values.enumerated()), id: \.offset) { index, value in
            LineMark(x: .value("i", index), y: .value("v", value))
                .interpolationMethod(.catmullRom)
                .foregroundStyle(color)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .frame(height: 28)
    }
}
