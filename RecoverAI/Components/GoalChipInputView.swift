import SwiftUI

struct GoalChipInputView: View {
    @Binding var goals: [String]
    @State private var newGoal = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            FlowLayout(spacing: 8) {
                ForEach(goals, id: \.self) { goal in
                    HStack(spacing: 4) {
                        Text(goal)
                            .font(.subheadline)
                        Button {
                            goals.removeAll { $0 == goal }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.accentColor.opacity(0.15))
                    .clipShape(Capsule())
                }
            }

            HStack {
                TextField("Add a goal…", text: $newGoal)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { addGoal() }

                Button("Add") { addGoal() }
                    .disabled(newGoal.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func addGoal() {
        let trimmed = newGoal.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !goals.contains(trimmed) else { return }
        goals.append(trimmed)
        newGoal = ""
    }
}
