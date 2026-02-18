import SwiftUI

struct CountingSpanView: View {
    enum Phase { case instructions, counting, recall, results }

    @Environment(\.dismiss) var dismiss
    @State private var phase: Phase = .instructions
    @State private var setIdx = 0
    @State private var displayIdx = 0
    @State private var counts: [(entered:Int,expected:Int,correct:Bool)] = []
    @State private var recall: [Int] = []
    @State private var expectedCounts: [Int] = []
    @State private var setScores: [(size:Int,expected:[Int],recall:[Int],correct:Bool)] = []
    @State private var dots: [DotItem] = []
    @State private var countInput = ""
    @State private var countFeedback: String? = nil

    let setSizes = [2,3,4,5]

    struct DotItem: Identifiable {
        let id=UUID(); let x:CGFloat; let y:CGFloat; let isTarget:Bool
    }

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .counting:     countingView
            case .recall:       recallView
            case .results:      resultsView
            }
        }
        .navigationTitle("Counting Span")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            InstructionCard(title:"Counting Span Task", bullets:[
                "An array of coloured dots appears.",
                "Count only the BLUE dots (ignore red).",
                "Enter the count, then the next display appears.",
                "After several displays, recall the sequence of counts.",
                "Set sizes grow from 2 to 5."
            ]) { beginTest() }
        }.padding() }
    }

    private var countingView: some View {
        VStack(spacing:20) {
            TrialInfoBar(items:[("Display","\(displayIdx+1) / \(setSizes[setIdx])"),
                                ("Set","\(setIdx+1) / \(setSizes.count)")])
            Text("Count the ") + Text("blue").foregroundColor(.blue).fontWeight(.bold) + Text(" dots:")

            // Dot canvas
            Canvas { ctx, size in
                for dot in dots {
                    let rect=CGRect(x:dot.x*size.width-13,y:dot.y*size.height-13,width:26,height:26)
                    ctx.fill(Path(ellipseIn:rect),with:.color(dot.isTarget ? .blue:.red))
                }
            }
            .frame(width:360,height:260)
            .background(Color.card3)
            .clipShape(RoundedRectangle(cornerRadius:.r))

            if let fb=countFeedback {
                Text(fb).font(.callout).fontWeight(.semibold)
                    .foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger)
            }

            // Number pad
            VStack(spacing:12) {
                Text("Enter count:").font(.caption).foregroundColor(.textMuted)
                LazyVGrid(columns:Array(repeating:.init(.flexible()),count:5),spacing:8) {
                    ForEach(2...12, id:\.self) { n in
                        Button("\(n)") { submitCount(n) }
                            .font(.title3).fontWeight(.bold)
                            .frame(height:52)
                            .frame(maxWidth:.infinity)
                            .background(Color.card3)
                            .clipShape(RoundedRectangle(cornerRadius:8))
                            .foregroundColor(.primary)
                    }
                }
                .frame(maxWidth:340)
            }
        }
        .padding()
        .frame(maxWidth:500)
    }

    private var recallView: some View {
        VStack(spacing:20) {
            Text("Recall the counts in order:").font(.callout).foregroundColor(.textMuted)
            // Slots
            HStack(spacing:10) {
                ForEach(0..<setSizes[setIdx],id:\.self) { i in
                    Text(i < recall.count ? "\(recall[i])":"–")
                        .font(.system(size:24,weight:.bold,design:.rounded))
                        .frame(width:52,height:52)
                        .background(i<recall.count ? Color.blue.opacity(0.2):Color.card3)
                        .clipShape(RoundedRectangle(cornerRadius:8))
                        .overlay(RoundedRectangle(cornerRadius:8).stroke(i<recall.count ? Color.blue:Color.appBorder,lineWidth:1.5))
                }
            }
            Text("Tap numbers in the order you counted them:")
                .font(.caption).foregroundColor(.textMuted)
            LazyVGrid(columns:Array(repeating:.init(.flexible()),count:5),spacing:8) {
                ForEach(2...12,id:\.self) { n in
                    Button("\(n)") { if recall.count < setSizes[setIdx] { recall.append(n) } }
                        .font(.title3).fontWeight(.bold)
                        .frame(height:52).frame(maxWidth:.infinity)
                        .background(Color.card3).clipShape(RoundedRectangle(cornerRadius:8))
                        .foregroundColor(.primary)
                }
            }
            .frame(maxWidth:340)
            HStack(spacing:12) {
                Button("Clear") { recall=[] }.buttonStyle(SecondaryButtonStyle())
                Button("Submit →") { submitRecall() }.buttonStyle(PrimaryButtonStyle())
                    .disabled(recall.count < setSizes[setIdx])
            }
        }
        .padding()
        .frame(maxWidth:500)
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            let perfect=setScores.filter{$0.correct}.count
            ScoreDisplay(value:"\(perfect) / \(setSizes.count)",label:"Counting Span")
            VStack(spacing:0) {
                HStack { Text("Size").bold();Spacer();Text("Counts");Spacer();Text("Recall");Spacer();Text("✓/✗")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach(Array(setScores.enumerated()),id:\.offset) { _,s in
                    HStack {
                        Text("\(s.size)");Spacer()
                        Text(s.expected.map{"\($0)"}.joined(separator:",")).font(.caption);Spacer()
                        Text(s.recall.map{"\($0)"}.joined(separator:",")).font(.caption);Spacer()
                        Image(systemName:s.correct ? "checkmark":"xmark")
                            .foregroundColor(s.correct ? .appSuccess:.appDanger)
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    // MARK: Logic
    private func beginTest() { setIdx=0;setScores=[];counts=[];expectedCounts=[];displayIdx=0;nextDisplay() }

    private func nextDisplay() {
        let nBlue=Int.random(in:3...9); let nRed=Int.random(in:2...6)
        dots=generateDots(blue:nBlue,red:nRed)
        expectedCounts.append(nBlue)
        countFeedback=nil; countInput=""
        phase = .counting
    }

    private func submitCount(_ n:Int) {
        let expected=expectedCounts[displayIdx]
        let correct=(n==expected)
        counts.append((entered:n,expected:expected,correct:correct))
        countFeedback=correct ? "✓ \(n) blue dots" : "✗ There were \(expected) blue dots"
        displayIdx+=1
        let size=setSizes[setIdx]
        DispatchQueue.main.asyncAfter(deadline:.now()+0.7) {
            countFeedback=nil
            if displayIdx<size { nextDisplay() }
            else { recall=[];phase = .recall }
        }
    }

    private func submitRecall() {
        let correct=recall.enumerated().allSatisfy{$0.element==expectedCounts[$0.offset]}
        setScores.append((size:setSizes[setIdx],expected:expectedCounts,recall:recall,correct:correct))
        setIdx+=1; counts=[];expectedCounts=[];displayIdx=0
        if setIdx<setSizes.count { nextDisplay() } else { phase = .results }
    }

    private func generateDots(blue:Int,red:Int) -> [DotItem] {
        var items:[DotItem]=[]
        let total=blue+red; var positions:[(CGFloat,CGFloat)]=[]
        while positions.count<total {
            let x=CGFloat.random(in:0.08...0.92); let y=CGFloat.random(in:0.08...0.92)
            if positions.allSatisfy({pow($0.0-x,2)+pow($0.1-y,2)>0.008}) {
                positions.append((x,y))
            }
        }
        positions.prefix(blue).forEach{items.append(DotItem(x:$0.0,y:$0.1,isTarget:true))}
        positions.dropFirst(blue).forEach{items.append(DotItem(x:$0.0,y:$0.1,isTarget:false))}
        return items.shuffled()
    }
}
