import SwiftUI

struct ScoreBoardView: View {
    let score: Int
    let best: Int
    let moves: Int
    let timer: String

    var body: some View {
        HStack(spacing: 8) {
            ScoreBox(label: "Score", value: "\(score)", color: .purple)
            ScoreBox(label: "Best", value: "\(best)")
            ScoreBox(label: "Moves", value: "\(moves)")
            ScoreBox(label: "Time", value: timer)
        }
        .padding(.horizontal)
    }
}

struct ScoreBox: View {
    let label: String
    let value: String
    var color: Color = .primary

    var body: some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.title3.monospacedDigit())
                .fontWeight(.bold)
                .foregroundColor(color)
                // 单行显示，空间不足时自动缩小字号，避免 "00:00" 换行或溢出边框
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(Color(hex: "E7E0EC").opacity(0.5))
        .cornerRadius(12)
    }
}
