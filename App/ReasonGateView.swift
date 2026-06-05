import SwiftUI

/// The escalating friction gate window: the user must type a sufficiently long
/// reason to earn another block-free interval.
struct ReasonGateView: View {
    @ObservedObject var controller: AppController
    @ObservedObject private var gate: GateController
    @Environment(\.dismiss) private var dismiss

    @State private var reason = ""
    @State private var errorText: String?

    init(controller: AppController) {
        self.controller = controller
        self.gate = controller.gate
    }

    private var required: Int { gate.requiredLength() }
    private var count: Int { reason.trimmingCharacters(in: .whitespacesAndNewlines).count }
    private var remaining: Int { max(0, required - count) }
    private var longEnough: Bool { count >= required }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Why do you want to watch YouTube right now?")
                .font(.headline)
            Text("Write at least \(required) characters. A genuine reason grants \(gate.grantMinutes) more minutes. Each request after this needs an even longer reason.")
                .font(.subheadline).foregroundStyle(.secondary)

            TextEditor(text: $reason)
                .font(.body)
                .frame(minWidth: 460, minHeight: 220)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.secondary.opacity(0.3)))

            HStack {
                Text("\(count) / \(required) characters")
                    .foregroundStyle(longEnough ? .green : .secondary)
                if remaining > 0 {
                    Text("· \(remaining) more needed").foregroundStyle(.secondary)
                }
                Spacer()
            }
            .font(.caption)

            if let errorText {
                Text(errorText).font(.caption).foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Grant \(gate.grantMinutes) minutes") { submit() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!longEnough || !gate.canRequest())
            }
        }
        .padding(20)
        .frame(width: 520)
    }

    private func submit() {
        switch controller.submitReason(reason) {
        case .success:
            dismiss()
        case .failure(.tooShort(let req)):
            errorText = "Please write at least \(req) characters."
        }
    }
}
