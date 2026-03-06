import SwiftUI
import SwiftData
import Charts

struct InsightsView: View {
    @Query(sort: \CheckIn.date, order: .reverse) private var checkIns: [CheckIn]

    private var last7Days: [CheckIn] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .now
        return checkIns.filter { $0.date >= cutoff }.sorted { $0.date < $1.date }
    }

    private var averageScore: Double {
        guard !last7Days.isEmpty else { return 0 }
        return last7Days.map(\.overallScore).reduce(0, +) / Double(last7Days.count)
    }

    private var averageStatus: RecoveryStatus {
        switch averageScore {
        case 70...100: return .good
        case 40..<70: return .moderate
        default: return .poor
        }
    }

    private var bestDay: CheckIn? {
        last7Days.max(by: { $0.overallScore < $1.overallScore })
    }

    private var worstDay: CheckIn? {
        last7Days.min(by: { $0.overallScore < $1.overallScore })
    }

    var body: some View {
        NavigationStack {
            if checkIns.count < 2 {
                ContentUnavailableView(
                    "Not Enough Data",
                    systemImage: "chart.bar.fill",
                    description: Text("Complete at least 2 check-ins to see your recovery insights.")
                )
                .navigationTitle("Insights")
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        averageScoreCard
                        trendChart
                        metricAveragesChart

                        if last7Days.count >= 2 {
                            HStack(spacing: 12) {
                                if let best = bestDay {
                                    dayCard(title: "Best Day", checkIn: best, color: .green, icon: "arrow.up.circle.fill")
                                }
                                if let worst = worstDay {
                                    dayCard(title: "Worst Day", checkIn: worst, color: .red, icon: "arrow.down.circle.fill")
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle("Insights")
            }
        }
    }

    // MARK: - Average Score Card

    private var averageScoreCard: some View {
        VStack(spacing: 12) {
            Text("7-Day Average")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            RecoveryBadge(status: averageStatus, score: averageScore)

            Text("\(last7Days.count) check-in\(last7Days.count == 1 ? "" : "s") this week")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .gradientCard(color: .green)
        .padding(.horizontal)
    }

    // MARK: - Trend Chart

    private var trendChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recovery Trend")
                .font(.headline)

            Chart(last7Days) { checkIn in
                LineMark(
                    x: .value("Date", checkIn.date, unit: .day),
                    y: .value("Score", checkIn.overallScore)
                )
                .foregroundStyle(.accent)
                .interpolationMethod(.catmullRom)

                PointMark(
                    x: .value("Date", checkIn.date, unit: .day),
                    y: .value("Score", checkIn.overallScore)
                )
                .foregroundStyle(.accent)

                AreaMark(
                    x: .value("Date", checkIn.date, unit: .day),
                    y: .value("Score", checkIn.overallScore)
                )
                .foregroundStyle(.accent.opacity(0.1))
                .interpolationMethod(.catmullRom)
            }
            .chartYScale(domain: 0...100)
            .chartYAxis {
                AxisMarks(values: [0, 25, 50, 75, 100]) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Int.self) {
                            Text("\(v)%")
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                }
            }
            .frame(height: 200)
        }
        .padding()
        .gradientCard(color: .accentColor)
        .padding(.horizontal)
    }

    // MARK: - Metric Averages

    private var metricAveragesChart: some View {
        let count = Double(last7Days.count)
        let metrics: [(String, Double, Color)] = [
            ("Sleep", last7Days.map { Double($0.sleepQuality) }.reduce(0, +) / count, .indigo),
            ("Energy", last7Days.map { Double($0.energy) }.reduce(0, +) / count, .orange),
            ("Soreness", last7Days.map { Double($0.soreness) }.reduce(0, +) / count, .red),
            ("Mood", last7Days.map { Double($0.mood) }.reduce(0, +) / count, .mint),
            ("Stress", last7Days.map { Double($0.stressLevel) }.reduce(0, +) / count, .purple),
        ]

        return VStack(alignment: .leading, spacing: 12) {
            Text("Metric Averages")
                .font(.headline)

            Chart {
                ForEach(metrics, id: \.0) { metric in
                    BarMark(
                        x: .value("Metric", metric.0),
                        y: .value("Average", metric.1)
                    )
                    .foregroundStyle(metric.2)
                    .cornerRadius(4)
                    .annotation(position: .top) {
                        Text(String(format: "%.1f", metric.1))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .chartYScale(domain: 0...10)
            .chartYAxis {
                AxisMarks(values: [0, 2, 4, 6, 8, 10])
            }
            .frame(height: 200)
        }
        .padding()
        .gradientCard(color: .purple)
        .padding(.horizontal)
    }

    // MARK: - Day Cards

    private func dayCard(title: String, checkIn: CheckIn, color: Color, icon: String) -> some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.subheadline.bold())
            }

            Text("\(Int(checkIn.overallScore))%")
                .font(.title2.bold())
                .foregroundStyle(color)

            Text(checkIn.date, format: .dateTime.weekday(.wide))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .gradientCard(color: color)
    }
}
