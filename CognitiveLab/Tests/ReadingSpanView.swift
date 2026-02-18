import SwiftUI

struct ReadingSpanView: View {
    enum Phase { case instructions, sentence, recall, results }

    @Environment(\.dismiss) var dismiss
    @State private var phase: Phase = .instructions
    @State private var setIdx = 0
    @State private var sentIdx = 0
    @State private var currentSet: [(text:String,lastWord:String,sensible:Bool)] = []
    @State private var targetWords: [String] = []
    @State private var recall: [String] = []
    @State private var sentJudgments: [Bool] = []
    @State private var sentFeedback: String? = nil
    @State private var setScores: [(size:Int,wordCorrect:Int,allCorrect:Bool,sentAcc:Int)] = []
    @State private var usedIndices: Set<Int> = []

    let setSizes = [2,3,4,5]
    let sentences: [(text:String,lastWord:String,sensible:Bool)] = [
        (text:"The doctor examined the patient carefully in his office.",lastWord:"office",sensible:true),
        (text:"The banana drove the car to the supermarket.",lastWord:"supermarket",sensible:false),
        (text:"She placed the book on the shelf by the window.",lastWord:"window",sensible:true),
        (text:"The mountain climbed the brave explorer yesterday.",lastWord:"yesterday",sensible:false),
        (text:"He poured a glass of water from the tap.",lastWord:"tap",sensible:true),
        (text:"The dog barked loudly at the passing bicycle.",lastWord:"bicycle",sensible:true),
        (text:"The invisible thunder ate several silver clouds.",lastWord:"clouds",sensible:false),
        (text:"They planted flowers in the garden every spring.",lastWord:"spring",sensible:true),
        (text:"The professor wrote the formula on the blackboard.",lastWord:"blackboard",sensible:true),
        (text:"The sleeping number counted three curious chairs.",lastWord:"chairs",sensible:false),
        (text:"She caught the bus just before it pulled away.",lastWord:"away",sensible:true),
        (text:"The river flowed quietly past the small village.",lastWord:"village",sensible:true),
        (text:"He borrowed the happiness from a broken Tuesday.",lastWord:"Tuesday",sensible:false),
        (text:"The chef prepared a delicious meal for the guests.",lastWord:"guests",sensible:true),
        (text:"The purple silence swam across the frozen ceiling.",lastWord:"ceiling",sensible:false),
        (text:"She finished her report before the deadline arrived.",lastWord:"arrived",sensible:true),
        (text:"The musician played a soothing melody on the piano.",lastWord:"piano",sensible:true),
        (text:"Cold laughter melted the green rectangle slowly.",lastWord:"slowly",sensible:false),
    ]

    var currentSentence: (text:String,lastWord:String,sensible:Bool)? {
        guard sentIdx < currentSet.count else { return nil }
        return currentSet[sentIdx]
    }

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .sentence:     sentenceView
            case .recall:       recallView
            case .results:      resultsView
            }
        }
        .navigationTitle("Reading Span")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            InstructionCard(title:"Reading Span Task", bullets:[
                "A sentence appears – judge if it makes sense (YES / NO).",
                "The last word of each sentence is highlighted – remember it.",
                "After a set of sentences, tap the last words in order.",
                "Set sizes grow from 2 to 5."
            ]) { beginTest() }
        }.padding() }
    }

    private var sentenceView: some View {
        VStack(spacing:28) {
            TrialInfoBar(items:[("Sentence","\(sentIdx+1) / \(currentSet.count)"),("Set","\(setIdx+1) / \(setSizes.count)")])

            if let s = currentSentence {
                let words = s.text.components(separatedBy:" ")
                let mainText = words.dropLast().joined(separator:" ") + " "
                VStack(spacing:16) {
                    (Text(mainText).foregroundColor(.primary) + Text(s.lastWord).foregroundColor(.blue).fontWeight(.bold))
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .padding(24).background(Color.card3)
                        .clipShape(RoundedRectangle(cornerRadius:.r))

                    Text("Remember: ") + Text(s.lastWord).foregroundColor(.blue).fontWeight(.bold)
                    Text("Does this sentence make sense?").font(.callout).foregroundColor(.textMuted)
                }

                if let fb=sentFeedback {
                    Text(fb).font(.callout).fontWeight(.semibold)
                        .foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger)
                }
                YesNoButtons(onYes:{judgeSentence(true)},onNo:{judgeSentence(false)})
            }
        }
        .frame(maxWidth:580).padding()
    }

    private var recallView: some View {
        let allChoices = (targetWords + sentences.filter{!targetWords.contains($0.lastWord)}.map{$0.lastWord}.shuffled().prefix(4)).shuffled()
        return VStack(spacing:20) {
            Text("Tap the last words in the order the sentences appeared:")
                .font(.callout).foregroundColor(.textMuted).multilineTextAlignment(.center)
            // Slots
            HStack(spacing:10) {
                ForEach(0..<targetWords.count,id:\.self) { i in
                    Text(recall[safe:i] ?? "–")
                        .font(.subheadline).fontWeight(.semibold)
                        .padding(.horizontal,12).padding(.vertical,10)
                        .background(i<recall.count ? Color.blue.opacity(0.2):Color.card3)
                        .clipShape(RoundedRectangle(cornerRadius:8))
                        .overlay(RoundedRectangle(cornerRadius:8).stroke(i<recall.count ? Color.blue:Color.appBorder,lineWidth:1.5))
                }
            }
            // Word buttons
            LazyVGrid(columns:[GridItem(.adaptive(minimum:100))],spacing:8) {
                ForEach(allChoices,id:\.self) { w in
                    Button(w) { if recall.count<targetWords.count && !recall.contains(w){ recall.append(w) } }
                        .font(.subheadline).fontWeight(.semibold)
                        .padding(.vertical,10).padding(.horizontal,16)
                        .background(recall.contains(w) ? Color.blue:Color.card3)
                        .foregroundColor(recall.contains(w) ? .white:.primary)
                        .clipShape(RoundedRectangle(cornerRadius:8))
                        .disabled(recall.contains(w))
                }
            }
            .frame(maxWidth:500)
            HStack(spacing:12) {
                Button("Clear") { recall=[] }.buttonStyle(SecondaryButtonStyle())
                Button("Submit →") { submitRecall() }.buttonStyle(PrimaryButtonStyle())
                    .disabled(recall.count < targetWords.count)
            }
        }
        .padding()
        .frame(maxWidth:560)
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            let perfect=setScores.filter{$0.allCorrect}.count
            ScoreDisplay(value:"\(perfect) / \(setSizes.count)",label:"Reading Span (perfect sets)")
            VStack(spacing:0) {
                HStack { Text("Size").bold();Spacer();Text("Words");Spacer();Text("Sentences")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach(Array(setScores.enumerated()),id:\.offset) { _,s in
                    HStack {
                        Text("\(s.size)");Spacer()
                        Text("\(s.wordCorrect)/\(s.size)").foregroundColor(s.allCorrect ? .appSuccess:.appDanger);Spacer()
                        Text("\(s.sentAcc)/\(s.size)")
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    // MARK: Logic
    private func beginTest() { setIdx=0;setScores=[];usedIndices=[];runSet() }

    private func runSet() {
        let size=setSizes[setIdx]
        var picked:[Int]=[]
        var pool=Array(0..<sentences.count).filter{!usedIndices.contains($0)}.shuffled()
        if pool.count < size { usedIndices.removeAll(); pool=Array(0..<sentences.count).shuffled() }
        picked=Array(pool.prefix(size)); picked.forEach{usedIndices.insert($0)}
        currentSet=picked.map{sentences[$0]}
        targetWords=currentSet.map{$0.lastWord}
        sentIdx=0;sentJudgments=[];recall=[]; sentFeedback=nil
        phase = .sentence
    }

    private func judgeSentence(_ yes:Bool) {
        guard let s=currentSentence else { return }
        let correct=(yes==s.sensible)
        sentJudgments.append(correct)
        sentFeedback=correct ? "✓ Correct!" : "✗ It does\(s.sensible ? "":" not") make sense."
        DispatchQueue.main.asyncAfter(deadline:.now()+0.6) {
            sentFeedback=nil; sentIdx+=1
            if sentIdx >= currentSet.count { phase = .recall }
        }
    }

    private func submitRecall() {
        let correct=recall.enumerated().allSatisfy{$0.element==targetWords[$0.offset]}
        let wordCorrect=recall.enumerated().filter{$0.element==targetWords[$0.offset]}.count
        setScores.append((size:setSizes[setIdx],wordCorrect:wordCorrect,allCorrect:correct,sentAcc:sentJudgments.filter{$0}.count))
        setIdx+=1
        if setIdx<setSizes.count { runSet() } else { phase = .results }
    }
}

private extension Array {
    subscript(safe i:Int) -> Element? { indices.contains(i) ? self[i]:nil }
}
