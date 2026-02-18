import SwiftUI

struct SternbergView: View {
    enum Phase { case instructions, study, probe, between, results }

    @Environment(\.dismiss) var dismiss
    @State private var phase: Phase = .instructions
    @State private var memSet: [Int] = []
    @State private var probeList: [(digit:Int,inSet:Bool)] = []
    @State private var probeIdx = 0
    @State private var probeStart: Date = .now
    @State private var probeFeedback: String? = nil
    @State private var studyTimer: Timer?
    @State private var studyRemaining = 2
    @State private var setIndex = 0
    @State private var setResults: [(size:Int,acc:String,avgRT:String)] = []
    @State private var trialLog: [(setSize:Int,correct:Bool,rt:Int)] = []
    @State private var runningTask: Task<Void,Never>?

    let setSizes = [2, 4, 6]

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .study:        studyView
            case .probe:        probeView
            case .between:      betweenView
            case .results:      resultsView
            }
        }
        .navigationTitle("Sternberg Task")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { runningTask?.cancel(); studyTimer?.invalidate() }
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            InstructionCard(title:"Sternberg Item-Recognition", bullets:[
                "A short list of digits (memory set) appears.",
                "Memorise them – they disappear after 2 seconds.",
                "Probe digits appear one at a time.",
                "Tap YES if the probe was in the list, NO if not.",
                "Respond as quickly and accurately as possible.",
                "Three set sizes (2, 4, 6) are tested."
            ]) { startTest() }
        }.padding() }
    }

    private var studyView: some View {
        VStack(spacing:28) {
            Text("Memorise these digits:").font(.callout).foregroundColor(.textMuted)
            HStack(spacing:16) {
                ForEach(memSet, id:\.self) { d in
                    Text("\(d)").font(.system(size:52,weight:.bold)).foregroundColor(.primary)
                }
            }
            .padding(24).background(Color.card3).clipShape(RoundedRectangle(cornerRadius:.r))
            Text("\(studyRemaining)s").font(.system(size:36,weight:.bold)).foregroundColor(.appWarning)
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity).padding()
    }

    private var probeView: some View {
        VStack(spacing:28) {
            Text("Set size \(setSizes[setIndex])  ·  Probe \(probeIdx+1) / \(probeList.count)")
                .font(.callout).foregroundColor(.textMuted)
            Text("\(probeList[safe:probeIdx]?.digit ?? 0)")
                .font(.system(size:96,weight:.black,design:.rounded)).foregroundColor(.primary)
            if let fb = probeFeedback {
                Text(fb)
                    .font(.callout).fontWeight(.semibold)
                    .foregroundColor(fb.hasPrefix("✓") ? .appSuccess : .appDanger)
                    .transition(.opacity)
            }
            YesNoButtons(onYes:{ respond(true) }, onNo:{ respond(false) })
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity).padding()
    }

    private var betweenView: some View {
        VStack(spacing:20) {
            Text("Set \(setIndex) complete.").font(.title3).fontWeight(.semibold)
            Text("Next: set size \(setSizes[safe:setIndex] ?? 0)").font(.callout).foregroundColor(.textMuted)
            Button("Continue →") { runSet() }.buttonStyle(PrimaryButtonStyle())
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            Text("Results").font(.title2).fontWeight(.bold)
            VStack(spacing:0) {
                HStack { Text("Set Size").bold();Spacer();Text("Accuracy");Spacer();Text("Avg RT")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach(Array(setResults.enumerated()),id:\.offset) { _,r in
                    HStack {
                        Text("\(r.size) items");Spacer()
                        Text(r.acc).foregroundColor(.appSuccess);Spacer()
                        Text(r.avgRT+" ms")
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()},onRetry:{resetTest()})
        }.padding() }
    }

    private func startTest() { setIndex=0;setResults=[];trialLog=[];runSet() }
    private func resetTest() { phase = .instructions }

    private func runSet() {
        let size = setSizes[setIndex]
        let pool = Array(1...9).shuffled()
        memSet = Array(pool.prefix(size))
        let foils = pool.dropFirst(size).prefix(4).map { ($0, false) }
        let targets = Array(memSet.shuffled().prefix(4)).map { ($0, true) }
        probeList = (targets + foils).map { (digit:$0.0,inSet:$0.1) }.shuffled()
        probeIdx = 0; studyRemaining = 2; phase = .study

        studyTimer = Timer.scheduledTimer(withTimeInterval:1,repeats:true) { t in
            studyRemaining -= 1
            if studyRemaining <= 0 {
                t.invalidate()
                DispatchQueue.main.asyncAfter(deadline:.now()+0.2) {
                    probeStart = .now; probeFeedback=nil; phase = .probe
                }
            }
        }
    }

    private func respond(_ yes: Bool) {
        guard probeIdx < probeList.count else { return }
        let rt = Int(Date().timeIntervalSince(probeStart)*1000)
        let item = probeList[probeIdx]
        let correct = yes == item.inSet
        trialLog.append((setSize:setSizes[setIndex],correct:correct,rt:rt))
        probeFeedback = correct ? "✓ \(rt) ms" : "✗ \(item.inSet ? "Was in set":"Not in set")"
        probeIdx += 1

        DispatchQueue.main.asyncAfter(deadline:.now()+0.55) {
            probeFeedback = nil
            if probeIdx < probeList.count {
                probeStart = .now
            } else {
                endSet()
            }
        }
    }

    private func endSet() {
        let size = setSizes[setIndex]
        let trials = trialLog.filter { $0.setSize == size }
        let acc = trials.isEmpty ? "–" : "\(Int(Double(trials.filter{$0.correct}.count)/Double(trials.count)*100))%"
        let avgRT = trials.isEmpty ? "–" : "\(trials.map{$0.rt}.reduce(0,+)/trials.count)"
        setResults.append((size:size,acc:acc,avgRT:avgRT))
        setIndex += 1
        if setIndex < setSizes.count { phase = .between } else { phase = .results }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
