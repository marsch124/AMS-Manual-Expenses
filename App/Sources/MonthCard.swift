import ExpenseCore
import SwiftUI

/// 1.38 (his yes): under the three small day cards — this month so far against the same days
/// of last month. Orange arrow up = more than last month, green arrow down = less. Hidden when
/// last month had nothing on those days (nothing to compare).
struct MonthCard: View {
    let compare: MonthCompare

    var body: some View {
        if let percent = compare.percent {
            let more = percent > 0
            let same = percent == 0
            let colour: Color = same ? .secondary : (more ? .orange : .green)
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("This month")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.purple)
                    Text(Money.kronor(compare.thisKronor))
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .accessibilityIdentifier("month-card-total")
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 1) {
                    Label(same ? "Same as last month" : (more ? "\(percent) % more" : "\(-percent) % less"),
                          systemImage: same ? "equal" : (more ? "arrow.up.right" : "arrow.down.right"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(colour)
                        .accessibilityIdentifier("month-card-change")
                    Text("than the same days of last month (\(Money.kronor(compare.lastKronor)))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground)))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("month-card")
        }
    }
}
