import SwiftUI

struct LetterNumberSequencingView: View {
    enum Phase { case instructions, trial, feedback, results }

    @Environment(\.dismiss) var dismiss
    @State private var phase: Phase = .instructions
    @State private var seqLen = 3
    @State private var trialNum = 0
    @State private var displaySeq = ""
    @State private var expectedAns = ""
    @State private var answer = ""
    @State private var lastCorrect: Bool? = nil
    @State private var rows: [TrialRow] = []
    @State private var currentRow = TrialRow(len:0)

    struct TrialRow: Identifiable {
        let id=UUID(); var len:Int; var seq=""; var expected=""; var t1:Bool?=nil; var t2:Bool?=nil
    }

    let letters = Array("BCDFGHJKLMNPQRSTVWXYZ")

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .trial, .feedback: testView
            case .results: resultsView
            }
        }
        .navigationTitle("Letter–Number Sequencing")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            InstructionCard(title:"Letter–Number Sequencing", bullets:[
                "A mixed sequence of digits and letters appears.",
                "Reorder: digits first (ascending), then letters (alphabetical).",
                "Type your answer with no spaces.",
                "Example: 4‑H‑6‑2‑F → answer: 246FH",
                "Two trials per length; fail both to end."
            ]) { beginTest() }
        }.padding() }
    }

    private var testView: some View {
        VStack(spacing:28) {
            TrialInfoBar(items:[("Length","\(seqLen)"),("Trial","\(trialNum) / 2")])
            Text("Reorder this sequence:")
                .font(.callout).foregroundColor(.textMuted)
            Text(displaySeq)
                .font(.system(size:38,weight:.bold,design:.monospaced))
                .foregroundColor(.primary)
                .padding(20).background(Color.card3)
                .clipShape(RoundedRectangle(cornerRadius:.r))
            Text("Numbers ascending, then letters alphabetical — no spaces.")
                .font(.caption).foregroundColor(.textDim)

            if phase == .trial {
                VStack(spacing:14) {
                    TextField("Your answer…", text:$answer)
                        .font(.system(size:28,weight:.bold,design:.monospaced))
                        .autocorrectionDisabled().textInputAutocapitalization(.characters)
                        .multilineTextAlignment(.center)
                        .padding().background(Color.card3)
                        .clipShape(RoundedRectangle(cornerRadius:.rSm))
                    Button("Submit →") { submitAnswer() }.buttonStyle(PrimaryButtonStyle()).frame(maxWidth:.infinity)
                }
            }

            if phase == .feedback, let correct = lastCorrect {
                VStack(spacing:16) {
                    FeedbackBanner(correct:correct,
                                   message:correct ? "✓ Correct!" : "✗ Expected: \(expectedAns)")
                    Button("Next →") { advanceTrial() }.buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding()
        .frame(maxWidth:560)
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            ScoreDisplay(value:"\(finalSpan)", label:"Max Sequence Length")
            VStack(spacing:0) {
                HStack { Text("Len").bold();Spacer();Text("Sequence");Spacer();Text("Expected");Spacer();Text("T1");Spacer();Text("T2")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach(rows) { row in
                    HStack {
                        Text("\(row.len)");Spacer()
                        Text(row.seq).font(.caption).foregroundColor(.textMuted);Spacer()
                        Text(row.expected).font(.caption).foregroundColor(.blue);Spacer()
                        icon(row.t1);Spacer();icon(row.t2)
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    @ViewBuilder private func icon(_ v:Bool?) -> some View {
        if let v=v { Image(systemName:v ? "checkmark":"xmark").foregroundColor(v ? .appSuccess:.appDanger) }
        else { Text("–").foregroundColor(.textDim) }
    }

    private func beginTest() { seqLen=3;trialNum=0;rows=[];newTrial() }

    private func newTrial() {
        trialNum += 1
        let nDigits  = max(1,seqLen/2)
        let nLetters = seqLen - nDigits
        let digits   = Array(Array(1...9).shuffled().prefix(nDigits))
        let letts    = Array(letters.shuffled().prefix(nLetters))
        let sorted   = digits.sorted().map{String($0)} + letts.sorted().map{String($0)}
        expectedAns  = sorted.joined()
        let mixed    = (digits.map{String($0)} + letts.map{String($0)}).shuffled()
        displaySeq   = mixed.joined(separator:"‑")
        answer = ""
        if trialNum==1 { currentRow = TrialRow(len:seqLen,seq:displaySeq,expected:expectedAns) }
        phase = .trial
    }

    private func submitAnswer() {
        let a = answer.trimmingCharacters(in:.whitespaces).uppercased()
        let correct = a == expectedAns
        lastCorrect = correct
        if trialNum==1 { currentRow.t1=correct } else { currentRow.t2=correct }
        phase = .feedback
    }

    private func advanceTrial() {
        if trialNum==1 { newTrial() }
        else {
            rows.append(currentRow)
            if !(currentRow.t1==true||currentRow.t2==true) { phase = .results }
            else { seqLen+=1;trialNum=0;newTrial() }
        }
    }

    private var finalSpan: Int { rows.filter{$0.t1==true||$0.t2==true}.last?.len ?? 0 }
}
