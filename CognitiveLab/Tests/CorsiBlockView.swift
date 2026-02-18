import SwiftUI

struct CorsiBlockView: View {
    enum Mode { case forward, backward }
    enum Phase { case instructions, showing, tapping, feedback, results }

    @Environment(\.dismiss) var dismiss
    @State private var mode: Mode = .forward
    @State private var phase: Phase = .instructions
    @State private var span = 3
    @State private var trialNum = 0
    @State private var sequence: [Int] = []
    @State private var activeBlock: Int? = nil
    @State private var clickedBlocks: [Int] = []
    @State private var clickColors: [Int: Color] = [:]
    @State private var statusMessage = ""
    @State private var lastCorrect: Bool? = nil
    @State private var rows: [TrialRow] = []
    @State private var currentRow = TrialRow(span: 0)
    @State private var runningTask: Task<Void, Never>?

    struct TrialRow: Identifiable {
        let id = UUID(); var span: Int; var t1: Bool? = nil; var t2: Bool? = nil
    }

    // Positions as fraction of container (x%, y%)
    let positions: [(CGFloat, CGFloat)] = [
        (0.10,0.38),(0.33,0.12),(0.58,0.06),(0.80,0.22),
        (0.06,0.60),(0.28,0.52),(0.50,0.36),(0.72,0.50),(0.20,0.78)
    ]
    let blockSize: CGFloat = 68

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .showing, .tapping, .feedback: testView
            case .results: resultsView
            }
        }
        .navigationTitle("Corsi Block-Tapping")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { runningTask?.cancel() }
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing: 24) {
            ModePicker(options: [("Forward",.forward),("Backward",.backward)], selection: $mode)
            InstructionCard(title: "Corsi Block-Tapping", bullets: [
                "9 blocks are laid out on a spatial board.",
                "They light up one at a time in a sequence.",
                "Forward: tap them in the same order.",
                "Backward: tap them in reverse order.",
                "Two trials per span; fail both to stop."
            ]) { beginTest() }
        }.padding() }
    }

    private var testView: some View {
        VStack(spacing: 20) {
            TrialInfoBar(items: [
                ("Span","\(span)"),("Trial","\(trialNum) / 2"),
                ("Mode",mode == .forward ? "Forward" : "Backward")])
            Text(statusMessage).font(.callout).foregroundColor(.textMuted)
            GeometryReader { geo in
                let w = min(geo.size.width, 460)
                let h: CGFloat = 400
                ZStack {
                    ForEach(0..<9) { i in
                        RoundedRectangle(cornerRadius: 10)
                            .fill(blockColor(i))
                            .overlay(RoundedRectangle(cornerRadius:10)
                                .stroke(Color.appBorder,lineWidth:1))
                            .frame(width:blockSize,height:blockSize)
                            .position(
                                x: positions[i].0 * w + blockSize/2,
                                y: positions[i].1 * h + blockSize/2)
                            .onTapGesture { tapBlock(i) }
                            .animation(.easeInOut(duration:0.12), value: activeBlock)
                    }
                }
                .frame(width:w,height:h)
            }
            .frame(height:420)

            if phase == .feedback, let correct = lastCorrect {
                VStack(spacing:14) {
                    FeedbackBanner(correct:correct, message:correct ? "✓ Correct!" : "✗ Incorrect")
                    Button("Next →") { advanceTrial() }.buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding()
    }

    private func blockColor(_ i: Int) -> Color {
        if activeBlock == i        { return .blue }
        if let c = clickColors[i]  { return c }
        return Color.card3
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            ScoreDisplay(value:"\(finalSpan)",
                         label:"\(mode == .forward ? "Forward":"Backward") Spatial Span")
            VStack(spacing:0) {
                HStack { Text("Span").bold();Spacer();Text("Trial 1");Spacer();Text("Trial 2")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach(rows) { row in
                    HStack {
                        Text("\(row.span) blocks");Spacer()
                        icon(row.t1);Spacer();icon(row.t2)
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()}, onRetry:{phase = .instructions})
        }.padding() }
    }

    @ViewBuilder private func icon(_ v: Bool?) -> some View {
        if let v=v { Image(systemName:v ? "checkmark":"xmark")
            .foregroundColor(v ? .appSuccess:.appDanger).fontWeight(.bold) }
        else { Text("–").foregroundColor(.textDim) }
    }

    private func beginTest() {
        span=3;trialNum=0;rows=[];phase = .showing;startTrial()
    }

    private func startTrial() {
        trialNum += 1
        clickedBlocks = []; clickColors = [:]
        if trialNum==1 { currentRow = TrialRow(span:span) }
        sequence = generateSeq(span)
        runningTask?.cancel()
        runningTask = Task { await playSequence() }
    }

    @MainActor private func playSequence() async {
        phase = .showing
        statusMessage = "Watch the sequence…"
        try? await Task.sleep(for:.milliseconds(700))
        for idx in sequence {
            guard !Task.isCancelled else { return }
            activeBlock = idx
            try? await Task.sleep(for:.milliseconds(600))
            activeBlock = nil
            try? await Task.sleep(for:.milliseconds(350))
        }
        guard !Task.isCancelled else { return }
        let dir = mode == .forward ? "same":"REVERSE"
        statusMessage = "Tap the blocks in \(dir) order. (\(span) taps)"
        phase = .tapping
    }

    private func tapBlock(_ i: Int) {
        guard phase == .tapping else { return }
        guard !clickedBlocks.contains(i) else { return }
        clickedBlocks.append(i)
        clickColors[i] = .appSuccess

        if clickedBlocks.count == span {
            let target = mode == .forward ? sequence : sequence.reversed()
            let correct = zip(clickedBlocks, target).allSatisfy { $0.0 == $0.1 }
            if !correct {
                let targetArr = mode == .forward ? sequence : sequence.reversed()
                for (j, idx) in clickedBlocks.enumerated() {
                    if idx != targetArr[j] { clickColors[idx] = .appDanger }
                }
            }
            lastCorrect = correct
            if trialNum==1 { currentRow.t1 = correct } else { currentRow.t2 = correct }
            phase = .feedback
        }
    }

    private func advanceTrial() {
        if trialNum==1 { startTrial() }
        else {
            rows.append(currentRow)
            if !(currentRow.t1==true || currentRow.t2==true) { phase = .results }
            else { span+=1;trialNum=0;startTrial() }
        }
    }

    private var finalSpan: Int { rows.filter{$0.t1==true||$0.t2==true}.last?.span ?? 0 }

    private func generateSeq(_ len: Int) -> [Int] {
        var seq: [Int] = []
        while seq.count < len {
            var b: Int
            repeat { b = Int.random(in:0..<9) } while seq.last == b
            seq.append(b)
        }
        return seq
    }
}
