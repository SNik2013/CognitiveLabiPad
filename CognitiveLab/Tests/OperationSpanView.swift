import SwiftUI

struct OperationSpanView: View {
    enum Phase { case instructions, math, letter, recall, results }

    @Environment(\.dismiss) var dismiss
    @State private var phase: Phase = .instructions
    @State private var setIdx = 0
    @State private var pairIdx = 0
    @State private var mathProblem = ""
    @State private var mathIsCorrect = false
    @State private var mathFeedback: String? = nil
    @State private var letterToRemember = ""
    @State private var lettersToRemember: [String] = []
    @State private var recall: [String] = []
    @State private var setScores: [(size:Int,letterDetail:String,allCorrect:Bool,mathDetail:String)] = []
    @State private var runningTask: Task<Void,Never>?

    let setSizes = [2,3,4,5]
    let letterPool = ["F","H","J","K","L","N","P","Q","R","S","T","Y"]

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .math:         mathView
            case .letter:       letterView
            case .recall:       recallView
            case .results:      resultsView
            }
        }
        .navigationTitle("Operation Span")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { runningTask?.cancel() }
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            InstructionCard(title:"Operation Span (O-Span)", bullets:[
                "A math problem appears – judge if the answer shown is correct (YES/NO).",
                "Then a letter is briefly displayed – remember it.",
                "After a series of math–letter pairs, recall all the letters in order.",
                "Set sizes increase from 2 to 5 pairs."
            ]) { beginTest() }
        }.padding() }
    }

    private var mathView: some View {
        VStack(spacing:28) {
            Text("Is this answer correct?").font(.callout).foregroundColor(.textMuted)
            Text(mathProblem)
                .font(.system(size:34,weight:.bold))
                .multilineTextAlignment(.center)
                .padding(24).background(Color.card3)
                .clipShape(RoundedRectangle(cornerRadius:.r))
            if let fb=mathFeedback {
                Text(fb).font(.headline).foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger)
            }
            YesNoButtons(onYes:{ respondMath(true) },onNo:{ respondMath(false) })
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity).padding()
    }

    private var letterView: some View {
        VStack(spacing:16) {
            Text("Remember this letter:").font(.callout).foregroundColor(.textMuted)
            Text(letterToRemember)
                .font(.system(size:110,weight:.black,design:.rounded))
                .foregroundColor(.blue)
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
    }

    private var recallView: some View {
        let size = setSizes[setIdx]
        let allChoices = (lettersToRemember + letterPool.filter{!lettersToRemember.contains($0)}.shuffled().prefix(4)).shuffled()
        return VStack(spacing:20) {
            Text("Click the letters in the order they appeared:")
                .font(.callout).foregroundColor(.textMuted)
            // Recall slots
            HStack(spacing:12) {
                ForEach(0..<size,id:\.self) { i in
                    Text(recall[safe:i] ?? "–")
                        .font(.system(size:28,weight:.bold,design:.monospaced))
                        .frame(width:52,height:52)
                        .background(i<recall.count ? Color.blue.opacity(0.2):Color.card3)
                        .clipShape(RoundedRectangle(cornerRadius:8))
                        .overlay(RoundedRectangle(cornerRadius:8)
                            .stroke(i<recall.count ? Color.blue:Color.appBorder,lineWidth:1.5))
                }
            }
            // Letter choices
            LazyVGrid(columns:[GridItem(.adaptive(minimum:52))],spacing:8) {
                ForEach(allChoices,id:\.self) { l in
                    Button(l) {
                        if recall.count < size && !recall.contains(l) { recall.append(l) }
                    }
                    .font(.system(size:20,weight:.bold,design:.monospaced))
                    .frame(width:52,height:52)
                    .background(recall.contains(l) ? Color.blue:Color.card3)
                    .foregroundColor(recall.contains(l) ? .white:.primary)
                    .clipShape(RoundedRectangle(cornerRadius:8))
                    .disabled(recall.contains(l))
                }
            }
            .frame(maxWidth:320)

            HStack(spacing:12) {
                Button("Clear") { recall=[] }.buttonStyle(SecondaryButtonStyle())
                Button("Submit →") { submitRecall() }.buttonStyle(PrimaryButtonStyle())
                    .disabled(recall.count < size)
            }
        }
        .padding()
        .frame(maxWidth:520)
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            let perfect=setScores.filter{$0.allCorrect}.count
            ScoreDisplay(value:"\(perfect) / \(setSizes.count)",label:"O-Span (perfect sets)")
            VStack(spacing:0) {
                HStack { Text("Set").bold();Spacer();Text("Letters");Spacer();Text("Math")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach(Array(setScores.enumerated()),id:\.offset) { _,s in
                    HStack {
                        Text("\(s.size) pairs");Spacer()
                        Text(s.letterDetail).foregroundColor(s.allCorrect ? .appSuccess:.appDanger);Spacer()
                        Text(s.mathDetail)
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    // MARK: Logic
    private func beginTest() { setIdx=0;setScores=[];nextSet() }

    private func nextSet() {
        let size=setSizes[setIdx]; pairIdx=0; recall=[]
        lettersToRemember=Array(letterPool.shuffled().prefix(size))
        runningTask?.cancel()
        runningTask=Task{ await runPairs(size:size) }
    }

    @MainActor private func runPairs(size:Int) async {
        for i in 0..<size {
            guard !Task.isCancelled else { return }
            // Math
            let (prob,isCorrect)=makeMath(); mathProblem=prob; mathIsCorrect=isCorrect; mathFeedback=nil
            phase = .math
            await waitForMathResponse()
            // Letter
            letterToRemember=lettersToRemember[i]; phase = .letter
            try? await Task.sleep(for:.milliseconds(900))
        }
        phase = .recall
    }

    private var mathResponseContinuation: CheckedContinuation<Bool,Never>? = nil

    @MainActor private func waitForMathResponse() async {
        await withCheckedContinuation { cont in
            mathResponseContinuation=cont
        }
    }

    private func respondMath(_ yes:Bool) {
        let correct=(yes==mathIsCorrect)
        mathFeedback=correct ? "✓ Correct" : "✗ The answer was \(mathIsCorrect ? "correct":"wrong")"
        let cont=mathResponseContinuation; mathResponseContinuation=nil
        DispatchQueue.main.asyncAfter(deadline:.now()+0.5){cont?.resume(returning:correct)}
    }

    private func submitRecall() {
        let size=setSizes[setIdx]
        let correct=recall.enumerated().allSatisfy{$0.element==lettersToRemember[$0.offset]}
        let wordCorrect=recall.enumerated().filter{$0.element==lettersToRemember[$0.offset]}.count
        setScores.append((
            size:size,
            letterDetail:"\(wordCorrect) / \(size)",
            allCorrect:correct,
            mathDetail:"–"
        ))
        setIdx+=1
        if setIdx<setSizes.count { nextSet() } else { phase = .results }
    }

    private func makeMath() -> (String,Bool) {
        let a=Int.random(in:2...12); let b=Int.random(in:2...10)
        let ops=["+","-","×"]; let op=ops.randomElement()!
        var answer:Int
        switch op {
        case "+": answer=a+b
        case "-": answer=a-b
        default:  answer=a*b
        }
        let showCorrect=Bool.random()
        let shown=showCorrect ? answer : answer+(Bool.random() ? 1:-1)*(Int.random(in:1...4))
        return ("(\(a) \(op) \(b)) = \(shown)", showCorrect)
    }
}

private extension Array {
    subscript(safe i:Int) -> Element? { indices.contains(i) ? self[i]:nil }
}
