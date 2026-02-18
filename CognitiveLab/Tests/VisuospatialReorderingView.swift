import SwiftUI

struct VisuospatialReorderingView: View {
    enum Mode { case forward, backward }
    enum Phase { case instructions, showing, tapping, feedback, results }

    @Environment(\.dismiss) var dismiss
    @State private var mode: Mode = .forward
    @State private var phase: Phase = .instructions
    @State private var span = 3
    @State private var trialNum = 0
    @State private var sequence: [Int] = []
    @State private var clickSeq: [Int] = []
    @State private var activeCell: Int? = nil
    @State private var cellColors: [Int:Color] = [:]
    @State private var cellNums: [Int:Int] = [:]
    @State private var statusMsg = ""
    @State private var lastCorrect: Bool? = nil
    @State private var rows: [TrialRow] = []
    @State private var currentRow = TrialRow(span:0)
    @State private var runningTask: Task<Void,Never>?

    struct TrialRow: Identifiable {
        let id=UUID(); var span:Int; var t1:Bool?=nil; var t2:Bool?=nil
    }

    let cellSize: CGFloat = 90

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .showing,.tapping,.feedback: testView
            case .results: resultsView
            }
        }
        .navigationTitle("Visuospatial Reordering")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { runningTask?.cancel() }
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            ModePicker(options:[("Forward",.forward),("Backward",.backward)],selection:$mode)
            InstructionCard(title:"Visuospatial Reordering", bullets:[
                "A 3×3 grid of cells lights up in a sequence.",
                "Forward: tap the cells in the same order.",
                "Backward: tap them in reverse order.",
                "Two trials per span; fail both to end."
            ]) { beginTest() }
        }.padding() }
    }

    private var testView: some View {
        VStack(spacing:24) {
            TrialInfoBar(items:[
                ("Span","\(span)"),("Trial","\(trialNum) / 2"),
                ("Mode",mode == .forward ? "Forward":"Backward")])
            Text(statusMsg).font(.callout).foregroundColor(.textMuted).multilineTextAlignment(.center)

            LazyVGrid(columns:Array(repeating:.init(.fixed(cellSize),spacing:10),count:3),spacing:10) {
                ForEach(0..<9,id:\.self) { i in
                    ZStack {
                        RoundedRectangle(cornerRadius:12)
                            .fill(cellColors[i] ?? Color.card3)
                            .overlay(RoundedRectangle(cornerRadius:12).stroke(Color.appBorder,lineWidth:1.5))
                        if let n=cellNums[i] {
                            Text("\(n)").font(.system(size:22,weight:.bold)).foregroundColor(.white)
                        }
                    }
                    .frame(width:cellSize,height:cellSize)
                    .onTapGesture { tapCell(i) }
                    .animation(.easeInOut(duration:0.12),value:activeCell)
                    .animation(.easeInOut(duration:0.12),value:cellColors[i])
                }
            }

            if phase == .feedback, let correct=lastCorrect {
                VStack(spacing:16) {
                    FeedbackBanner(correct:correct,message:correct ? "✓ Correct!":"✗ Incorrect")
                    Button("Next →") { advanceTrial() }.buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding()
        .frame(maxWidth:420)
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            ScoreDisplay(value:"\(finalSpan)",label:"\(mode == .forward ? "Forward":"Backward") Visuospatial Span")
            VStack(spacing:0) {
                HStack { Text("Span").bold();Spacer();Text("Trial 1");Spacer();Text("Trial 2")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach(rows) { r in
                    HStack {
                        Text("\(r.span) cells");Spacer();icon(r.t1);Spacer();icon(r.t2)
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    @ViewBuilder private func icon(_ v:Bool?) -> some View {
        if let v=v { Image(systemName:v ? "checkmark":"xmark").foregroundColor(v ? .appSuccess:.appDanger).fontWeight(.bold) }
        else { Text("–").foregroundColor(.textDim) }
    }

    private func beginTest() { span=3;trialNum=0;rows=[];startTrial() }

    private func startTrial() {
        trialNum+=1
        if trialNum==1 { currentRow=TrialRow(span:span) }
        sequence=generateSeq(span); clickSeq=[]; cellColors=[:]; cellNums=[:]
        runningTask?.cancel()
        runningTask=Task{ await playSequence() }
    }

    @MainActor private func playSequence() async {
        phase = .showing; statusMsg="Watch the sequence…"
        try? await Task.sleep(for:.milliseconds(700))
        for (i,idx) in sequence.enumerated() {
            guard !Task.isCancelled else { return }
            activeCell=idx; cellColors[idx]=Color.blue; cellNums[idx]=i+1
            try? await Task.sleep(for:.milliseconds(600))
            cellColors[idx]=nil; cellNums[idx]=nil; activeCell=nil
            try? await Task.sleep(for:.milliseconds(350))
        }
        guard !Task.isCancelled else { return }
        let dir=mode == .forward ? "same":"REVERSE"
        statusMsg="Tap the cells in \(dir) order. (\(span) taps)"
        phase = .tapping
    }

    private func tapCell(_ i:Int) {
        guard phase == .tapping else { return }
        guard !clickSeq.contains(i) else { return }
        clickSeq.append(i)
        cellColors[i]=Color.appSuccess
        cellNums[i]=clickSeq.count

        if clickSeq.count==span {
            let target=mode == .forward ? sequence : sequence.reversed()
            let correct=zip(clickSeq,target).allSatisfy{$0.0==$0.1}
            if !correct {
                let tArr=mode == .forward ? sequence : Array(sequence.reversed())
                for (j,idx) in clickSeq.enumerated() where idx != tArr[j] {
                    cellColors[idx]=Color.appDanger
                }
            }
            lastCorrect=correct
            if trialNum==1 { currentRow.t1=correct } else { currentRow.t2=correct }
            phase = .feedback
        }
    }

    private func advanceTrial() {
        if trialNum==1 { startTrial() }
        else {
            rows.append(currentRow)
            if !(currentRow.t1==true||currentRow.t2==true) { phase = .results }
            else { span+=1;trialNum=0;startTrial() }
        }
    }

    private var finalSpan:Int { rows.filter{$0.t1==true||$0.t2==true}.last?.span ?? 0 }

    private func generateSeq(_ len:Int) -> [Int] {
        var seq:[Int]=[]
        while seq.count<len {
            var c:Int; repeat { c=Int.random(in:0..<9) } while seq.contains(c)
            seq.append(c)
        }
        return seq
    }
}
