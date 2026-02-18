import SwiftUI

struct DigitSpanView: View {
    enum Mode { case forward, backward }
    enum Phase { case instructions, showing, input, feedback, results }

    @Environment(\.dismiss) var dismiss
    @State private var mode: Mode = .forward
    @State private var phase: Phase = .instructions
    @State private var span = 3
    @State private var trialNum = 0
    @State private var sequence: [Int] = []
    @State private var displayedDigit = "·"
    @State private var answer = ""
    @State private var lastCorrect: Bool? = nil
    @State private var rows: [TrialRow] = []
    @State private var currentRow = TrialRow(span: 0)
    @State private var runningTask: Task<Void, Never>?

    struct TrialRow: Identifiable {
        let id = UUID()
        var span: Int; var t1: Bool? = nil; var t2: Bool? = nil
    }

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .showing, .input, .feedback: testView
            case .results: resultsView
            }
        }
        .navigationTitle("Digit Span")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { runningTask?.cancel() }
    }

    // MARK: Instructions
    private var instructionsView: some View {
        ScrollView { VStack(spacing: 24) {
            ModePicker(
                options: [("Forward", Mode.forward), ("Backward", Mode.backward)],
                selection: $mode)
            InstructionCard(title: "Digit Span", bullets: [
                "Digits appear one at a time on screen.",
                "Forward: type them back in the same order.",
                "Backward: type them in reverse order.",
                "Sequences start at 3 digits and grow longer.",
                "Two trials per length; fail both to end."
            ]) { beginTest() }
        }.padding() }
    }

    // MARK: Test view
    private var testView: some View {
        VStack(spacing: 28) {
            TrialInfoBar(items: [
                ("Span", "\(span)"),
                ("Trial", "\(trialNum) / 2"),
                ("Mode", mode == .forward ? "Forward" : "Backward")
            ])

            StimulusLabel(text: displayedDigit, size: 90)

            if phase == .input {
                VStack(spacing: 14) {
                    Text(mode == .forward ? "Type the digits in the same order." : "Type the digits in REVERSE order.")
                        .font(.callout).foregroundColor(.textMuted)
                    TextField("Your answer…", text: $answer)
                        .keyboardType(.numberPad)
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(Color.card3)
                        .clipShape(RoundedRectangle(cornerRadius: .rSm))
                    Button("Submit →") { submitAnswer() }
                        .buttonStyle(PrimaryButtonStyle())
                        .frame(maxWidth: .infinity)
                }
            }

            if phase == .feedback, let correct = lastCorrect {
                VStack(spacing: 16) {
                    FeedbackBanner(correct: correct,
                                   message: correct ? "✓ Correct!" : "✗ Incorrect – expected: \(expectedAnswer)")
                    Button("Next →") { advanceTrial() }
                        .buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding()
        .frame(maxWidth: 560)
    }

    // MARK: Results
    private var resultsView: some View {
        ScrollView { VStack(spacing: 24) {
            ScoreDisplay(value: "\(finalSpan)",
                         label: "\(mode == .forward ? "Forward" : "Backward") Digit Span")
            VStack(spacing: 0) {
                HStack { Text("Span").bold(); Spacer(); Text("Trial 1"); Spacer(); Text("Trial 2") }
                    .font(.caption).foregroundColor(.textMuted).padding(10)
                    .background(Color.card3)
                ForEach(rows) { row in
                    HStack {
                        Text("\(row.span) digits"); Spacer()
                        resultIcon(row.t1); Spacer(); resultIcon(row.t2)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .overlay(Divider().opacity(0.3), alignment: .bottom)
                }
            }
            .cardStyle()
            ResultButtons(onHome: { dismiss() }, onRetry: { resetTest() })
        }.padding() }
    }

    @ViewBuilder private func resultIcon(_ v: Bool?) -> some View {
        if let v = v {
            Image(systemName: v ? "checkmark" : "xmark")
                .foregroundColor(v ? .appSuccess : .appDanger).fontWeight(.bold)
        } else { Text("–").foregroundColor(.textDim) }
    }

    // MARK: Logic
    private func beginTest() {
        span = 3; trialNum = 0; rows = []
        phase = .showing
        startTrial()
    }

    private func resetTest() { phase = .instructions }

    private func startTrial() {
        trialNum += 1
        sequence = generateSeq(span)
        answer = ""
        currentRow.span = span
        if trialNum == 1 { currentRow = TrialRow(span: span) }
        displayedDigit = "·"
        runningTask?.cancel()
        runningTask = Task { await showSequence() }
    }

    @MainActor private func showSequence() async {
        phase = .showing
        try? await Task.sleep(for: .milliseconds(500))
        for digit in sequence {
            guard !Task.isCancelled else { return }
            displayedDigit = "\(digit)"
            try? await Task.sleep(for: .milliseconds(800))
            displayedDigit = "·"
            try? await Task.sleep(for: .milliseconds(350))
        }
        guard !Task.isCancelled else { return }
        displayedDigit = "?"
        phase = .input
    }

    private var expectedAnswer: String {
        mode == .forward ? sequence.map(String.init).joined()
                         : sequence.reversed().map(String.init).joined()
    }

    private func submitAnswer() {
        let correct = answer.trimmingCharacters(in: .whitespaces) == expectedAnswer
        lastCorrect = correct
        if trialNum == 1 { currentRow.t1 = correct }
        else              { currentRow.t2 = correct }
        phase = .feedback
    }

    private func advanceTrial() {
        if trialNum == 1 {
            startTrial()
        } else {
            rows.append(currentRow)
            let passed = (currentRow.t1 == true) || (currentRow.t2 == true)
            if !passed { phase = .results }
            else { span += 1; trialNum = 0; startTrial() }
        }
    }

    private var finalSpan: Int {
        rows.filter { $0.t1 == true || $0.t2 == true }.last?.span ?? 0
    }

    private func generateSeq(_ len: Int) -> [Int] {
        var seq: [Int] = []
        while seq.count < len {
            var d: Int
            repeat { d = Int.random(in: 1...9) }
            while seq.last == d
            seq.append(d)
        }
        return seq
    }
}
