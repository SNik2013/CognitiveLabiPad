import SwiftUI
import Combine

struct PASATView: View {
    enum Speed: Double, CaseIterable, Identifiable {
        case slow=3.0, medium=2.0, fast=1.2
        var id: Double { rawValue }
        var label: String { switch self { case .slow:"3 s (Easy)"; case .medium:"2 s (Medium)"; case .fast:"1.2 s (Hard)" } }
    }
    enum Phase { case instructions, countdown, running, results }

    @Environment(\.dismiss) var dismiss
    @State private var speed: Speed = .slow
    @State private var phase: Phase = .instructions
    @State private var digits: [Int] = []
    @State private var trialIdx = 0
    @State private var prevDigit: Int? = nil
    @State private var currentDigit = 0
    @State private var answer = ""
    @State private var trialLog: [(prev:Int,cur:Int,exp:Int,given:Int?,correct:Bool,timeout:Bool)] = []
    @State private var awaitingInput = false
    @State private var timerProgress: Double = 1.0
    @State private var feedback: (String,Bool)? = nil
    @State private var countdownNum = 3
    @State private var publisher: AnyCancellable?
    @State private var barPublisher: AnyCancellable?
    @State private var barStart: Date = .now
    let total = 30

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .countdown:    countdownView
            case .running:      runningView
            case .results:      resultsView
            }
        }
        .navigationTitle("PASAT")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { publisher?.cancel(); barPublisher?.cancel() }
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            Picker("Speed",selection:$speed) {
                ForEach(Speed.allCases) { s in Text(s.label).tag(s) }
            }
            .pickerStyle(.segmented)
            InstructionCard(title:"PASAT", bullets:[
                "Single digits appear one at a time.",
                "For each new digit, enter the sum of it and the PREVIOUS digit.",
                "Answer before the next digit appears.",
                "Example: 3 appears… then 7 → enter 10 (3+7), then 2 → enter 9 (7+2).",
                "\(total) trials total."
            ]) { startCountdown() }
        }.padding() }
    }

    private var countdownView: some View {
        VStack {
            Text("Get ready…").font(.title2).foregroundColor(.textMuted)
            Text("\(countdownNum)")
                .font(.system(size:100,weight:.black,design:.rounded))
                .foregroundColor(.blue)
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
    }

    private var runningView: some View {
        VStack(spacing:24) {
            TrialInfoBar(items:[("Trial","\(trialIdx) / \(total)"),
                                ("Speed","\(Int(speed.rawValue))s"),
                                ("Score","\(trialLog.filter{$0.correct}.count)")])
            ProgressBar(value:timerProgress,color:timerProgress<0.2 ? .appDanger:(timerProgress<0.5 ? .appWarning:.blue))
                .frame(maxWidth:500)

            Text("\(currentDigit)")
                .font(.system(size:110,weight:.black,design:.rounded))
                .foregroundColor(.blue)
                .frame(minHeight:160)

            if let prev=prevDigit {
                Text("Previous: \(prev)").font(.callout).foregroundColor(.textMuted)
            } else {
                Text("First digit – no answer needed").font(.callout).foregroundColor(.textDim)
            }

            if awaitingInput {
                VStack(spacing:12) {
                    TextField("Sum of last two…", text:$answer).keyboardType(.numberPad)
                        .font(.system(size:32,weight:.bold)).multilineTextAlignment(.center)
                        .padding().background(Color.card3)
                        .clipShape(RoundedRectangle(cornerRadius:.rSm)).frame(maxWidth:240)
                    Button("Submit →") { submitAnswer() }.buttonStyle(PrimaryButtonStyle())
                }
            }

            if let (msg,ok) = feedback {
                Text(msg).font(.callout).fontWeight(.semibold)
                    .foregroundColor(ok ? .appSuccess:.appDanger)
                    .transition(.opacity)
            }
        }
        .padding()
        .frame(maxWidth:560)
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            let correct=trialLog.filter{$0.correct}.count
            ScoreDisplay(value:"\(correct) / \(trialLog.count)",label:"Correct Answers")
            Text("Accuracy: \(trialLog.isEmpty ? 0 : Int(Double(correct)/Double(trialLog.count)*100))%  |  ISI: \(String(format:"%.1f",speed.rawValue))s")
                .font(.callout).foregroundColor(.textMuted)

            VStack(spacing:0) {
                HStack { Text("#").bold();Spacer();Text("Prev");Spacer();Text("Cur");Spacer();Text("Exp");Spacer();Text("Given");Spacer();Text("✓") }
                    .font(.caption).foregroundColor(.textMuted).padding(8).background(Color.card3)
                ForEach(Array(trialLog.enumerated()),id:\.offset) { i,t in
                    HStack {
                        Text("\(i+1)").foregroundColor(.textDim);Spacer()
                        Text("\(t.prev)");Spacer()
                        Text("\(t.cur)");Spacer()
                        Text("\(t.exp)").foregroundColor(.blue);Spacer()
                        Text(t.timeout ? "⏱" : (t.given.map{"\($0)"} ?? "–"));Spacer()
                        Image(systemName:t.correct ? "checkmark":"xmark")
                            .foregroundColor(t.correct ? .appSuccess:.appDanger)
                    }
                    .font(.caption).padding(.horizontal,8).padding(.vertical,6)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    // MARK: Logic
    private func startCountdown() {
        digits = (0..<total).map{_ in Int.random(in:1...9)}
        trialIdx=0;prevDigit=nil;trialLog=[];awaitingInput=false;feedback=nil
        countdownNum=3;phase = .countdown
        Timer.scheduledTimer(withTimeInterval:1,repeats:true) { t in
            countdownNum -= 1
            if countdownNum <= 0 { t.invalidate();startRunning() }
        }
    }

    private func startRunning() {
        phase = .running; nextDigit()
    }

    private func nextDigit() {
        guard trialIdx < total else { endTest(); return }
        currentDigit = digits[trialIdx]
        awaitingInput = (prevDigit != nil)
        answer = ""; feedback = nil
        barStart = .now; timerProgress = 1.0
        startBarTimer()
        publisher?.cancel()
        publisher = Timer.publish(every:speed.rawValue,on:.main,in:.common).autoconnect()
            .first().sink { _ in
                if awaitingInput {
                    let exp = prevDigit! + currentDigit
                    trialLog.append((prev:prevDigit!,cur:currentDigit,exp:exp,given:nil,correct:false,timeout:true))
                    showFeedback("⏱ Too slow! Answer: \(exp)",false)
                }
                awaitingInput=false
                let consumed = currentDigit
                prevDigit = consumed
                trialIdx += 1
                DispatchQueue.main.asyncAfter(deadline:.now()+0.15){nextDigit()}
            }
    }

    private func startBarTimer() {
        barPublisher?.cancel()
        barPublisher = Timer.publish(every:0.05,on:.main,in:.common).autoconnect()
            .sink { _ in
                timerProgress = max(0,1.0-Date().timeIntervalSince(barStart)/speed.rawValue)
            }
    }

    private func submitAnswer() {
        guard awaitingInput, let v=Int(answer), let prev=prevDigit else { return }
        publisher?.cancel(); barPublisher?.cancel()
        awaitingInput=false
        let exp=prev+currentDigit; let correct=(v==exp)
        trialLog.append((prev:prev,cur:currentDigit,exp:exp,given:v,correct:correct,timeout:false))
        showFeedback(correct ? "✓" : "✗ Expected: \(exp)",correct)
        prevDigit=currentDigit; trialIdx+=1
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25){nextDigit()}
    }

    private func showFeedback(_ msg:String,_ ok:Bool) {
        feedback=(msg,ok)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.6){feedback=nil}
    }

    private func endTest() {
        publisher?.cancel(); barPublisher?.cancel(); phase = .results
    }
}
