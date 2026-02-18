import SwiftUI
import Combine

struct NBackView: View {
    enum Phase { case instructions, countdown, running, results }

    @Environment(\.dismiss) var dismiss
    @State private var n = 2
    @State private var phase: Phase = .instructions
    @State private var stimuli: [String] = []
    @State private var trialIdx = 0
    @State private var currentStim = "–"
    @State private var responded = false
    @State private var trialLog: [(isTarget:Bool,pressed:Bool,result:String)] = []
    @State private var timerProgress: Double = 1.0
    @State private var feedback: (String,Bool)? = nil
    @State private var stimFlash = false
    @State private var countdownNum = 3
    @State private var publisher: AnyCancellable?
    @State private var barPub: AnyCancellable?
    @State private var barStart: Date = .now
    @State private var historyChips: [(String,Bool)] = []

    let total = 30
    let isi: Double = 2.0
    let letters = ["A","B","C","D","E","F","G","H","K","L","M","N","P","R","S","T"]

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .countdown:    countdownView
            case .running:      runningView
            case .results:      resultsView
            }
        }
        .navigationTitle("N-Back Task")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { publisher?.cancel(); barPub?.cancel() }
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            HStack(spacing:12) {
                ForEach([1,2,3],id:\.self) { v in
                    Button("\(v)-Back") { n=v }
                        .font(.subheadline).fontWeight(.semibold)
                        .padding(.vertical,8).padding(.horizontal,20)
                        .background(n==v ? Color.blue:Color.card3)
                        .foregroundColor(n==v ? .white:.textMuted)
                        .clipShape(RoundedRectangle(cornerRadius:8))
                }
            }
            InstructionCard(title:"N-Back Task (\(n)-Back)", bullets:[
                "Letters appear one at a time every \(Int(isi)) seconds.",
                "Tap MATCH when the current letter equals the one \(n) position\(n>1 ? "s":"") back.",
                "Do nothing when there is no match.",
                "\(total) trials total.",
                "Responds are tracked: hits, misses, false alarms."
            ]) { startCountdown() }
        }.padding() }
    }

    private var countdownView: some View {
        VStack(spacing:20) {
            Text("Get ready…").font(.title2).foregroundColor(.textMuted)
            Text("\(countdownNum)")
                .font(.system(size:100,weight:.black,design:.rounded)).foregroundColor(.blue)
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
    }

    private var runningView: some View {
        VStack(spacing:24) {
            TrialInfoBar(items:[("N-Back","\(n)"),("Trial","\(trialIdx) / \(total)"),
                                ("Hits","\(trialLog.filter{$0.result=="hit"}.count)")])

            ProgressBar(value:timerProgress,color:timerProgress<0.2 ? .appDanger:(timerProgress<0.5 ? .appWarning:.blue))
                .frame(maxWidth:480)

            ZStack {
                RoundedRectangle(cornerRadius:20)
                    .fill(stimFlash ? Color.blue.opacity(0.2):Color.card3)
                    .overlay(RoundedRectangle(cornerRadius:20)
                        .stroke(stimFlash ? Color.blue:Color.appBorder,lineWidth:2))
                Text(currentStim)
                    .font(.system(size:96,weight:.black,design:.rounded))
                    .foregroundColor(stimFlash ? .blue:.primary)
            }
            .frame(width:200,height:200)
            .animation(.easeInOut(duration:0.12),value:stimFlash)

            // History trail
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:4) {
                    ForEach(Array(historyChips.enumerated()),id:\.offset) { _,chip in
                        Text(chip.0)
                            .font(.caption2).fontWeight(.bold)
                            .padding(.horizontal,8).padding(.vertical,4)
                            .background(chip.1 ? Color.blue.opacity(0.25):Color.card3)
                            .foregroundColor(chip.1 ? .blue:.textMuted)
                            .clipShape(RoundedRectangle(cornerRadius:4))
                    }
                }
                .padding(.horizontal)
            }
            .frame(height:32)

            if let (msg,ok)=feedback {
                Text(msg).font(.callout).fontWeight(.semibold)
                    .foregroundColor(ok ? .appSuccess:.appDanger)
                    .transition(.opacity)
            }

            Button {
                pressMatch()
            } label: {
                Label("MATCH  (tap or Space)", systemImage:"checkmark.circle.fill")
                    .font(.title3).fontWeight(.bold)
            }
            .buttonStyle(PrimaryButtonStyle(color:.blue))
            .frame(maxWidth:320)
            .disabled(responded || trialIdx < n)
        }
        .padding()
        .frame(maxWidth:560)
        .onKeyPress(.space) { pressMatch(); return .handled }
    }

    private var resultsView: some View {
        let hits  = trialLog.filter{$0.result=="hit"}.count
        let miss  = trialLog.filter{$0.result=="miss"}.count
        let fa    = trialLog.filter{$0.result=="fa"}.count
        let cr    = trialLog.filter{$0.result=="cr"}.count
        let total = trialLog.count
        let acc   = total>0 ? Int(Double(hits+cr)/Double(total)*100) : 0

        return ScrollView { VStack(spacing:24) {
            ScoreDisplay(value:"\(acc)%",label:"Overall Accuracy (\(n)-Back)")
            VStack(spacing:0) {
                ForEach([
                    ("Hits (target, responded)", hits, hits+miss>0 ? "\(Int(Double(hits)/Double(hits+miss)*100))%":"–"),
                    ("Misses (target, no response)", miss,""),
                    ("False Alarms (no target, responded)", fa, fa+cr>0 ? "\(Int(Double(fa)/Double(fa+cr)*100))%":"–"),
                    ("Correct Rejections", cr,""),
                    ("Overall Accuracy", hits+cr, "\(acc)%"),
                ],id:\.0) { row in
                    HStack {
                        Text(row.0).font(.subheadline).foregroundColor(.textMuted);Spacer()
                        Text("\(row.1)").fontWeight(.semibold)
                        if !row.2.isEmpty { Text(row.2).foregroundColor(.textDim).font(.caption) }
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()

            // Dot trail
            HStack(spacing:3) {
                ForEach(Array(trialLog.enumerated()),id:\.offset) { _,t in
                    Circle()
                        .fill(t.result=="hit" ? Color.appSuccess:
                              t.result=="miss" ? Color.appDanger:
                              t.result=="fa"  ? Color.appWarning:Color.card3)
                        .frame(width:10,height:10)
                }
            }
            .padding()
            HStack(spacing:16) {
                legendDot(.appSuccess,"Hit"); legendDot(.appDanger,"Miss")
                legendDot(.appWarning,"FA"); legendDot(.card3,"CR")
            }
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    @ViewBuilder private func legendDot(_ c:Color,_ l:String) -> some View {
        HStack(spacing:4) { Circle().fill(c).frame(width:10,height:10); Text(l).font(.caption).foregroundColor(.textMuted) }
    }

    // MARK: Logic
    private func startCountdown() {
        stimuli=generateStimuli(n:n,length:total); trialIdx=0
        trialLog=[];historyChips=[];responded=false;feedback=nil
        countdownNum=3;phase = .countdown
        Timer.scheduledTimer(withTimeInterval:1,repeats:true) { t in
            countdownNum-=1; if countdownNum<=0 { t.invalidate();startRunning() }
        }
    }

    private func startRunning() {
        phase = .running; showNextStimulus()
    }

    private func showNextStimulus() {
        guard trialIdx < total else { endTest(); return }
        let stim=stimuli[trialIdx]
        currentStim=stim; responded=false; feedback=nil
        stimFlash=true
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25){stimFlash=false}

        let isTarget = trialIdx>=n && stimuli[trialIdx-n]==stim
        historyChips.append((stim,isTarget))
        if historyChips.count>12 { historyChips.removeFirst() }

        barStart = .now; timerProgress = 1.0
        barPub?.cancel()
        barPub=Timer.publish(every:0.04,on:.main,in:.common).autoconnect()
            .sink{_ in timerProgress=max(0,1.0-Date().timeIntervalSince(barStart)/isi)}

        publisher?.cancel()
        publisher=Timer.publish(every:isi,on:.main,in:.common).autoconnect()
            .first().sink{_ in
                barPub?.cancel()
                if !responded {
                    let result=isTarget ? "miss":"cr"
                    trialLog.append((isTarget:isTarget,pressed:false,result:result))
                    if result=="miss" { showFeedback("✗ Missed target",false) }
                }
                responded=false; trialIdx+=1
                DispatchQueue.main.asyncAfter(deadline:.now()+0.1){showNextStimulus()}
            }
    }

    private func pressMatch() {
        guard !responded, trialIdx>=n else { return }
        responded=true
        publisher?.cancel(); barPub?.cancel()
        let stim=stimuli[trialIdx]
        let isTarget=trialIdx>=n && stimuli[trialIdx-n]==stim
        let result=isTarget ? "hit":"fa"
        trialLog.append((isTarget:isTarget,pressed:true,result:result))
        showFeedback(result=="hit" ? "✓ Hit!":"✗ False alarm",result=="hit")
        trialIdx+=1
        timerProgress=0
        DispatchQueue.main.asyncAfter(deadline:.now()+0.15){showNextStimulus()}
    }

    private func showFeedback(_ msg:String,_ ok:Bool) {
        feedback=(msg,ok); DispatchQueue.main.asyncAfter(deadline:.now()+0.5){feedback=nil}
    }

    private func endTest() {
        publisher?.cancel(); barPub?.cancel(); phase = .results
    }

    private func generateStimuli(n:Int,length:Int) -> [String] {
        var seq:[String]=[]
        for _ in 0..<n { seq.append(letters.randomElement()!) }
        while seq.count<length {
            if Double.random(in:0...1)<0.3 {
                seq.append(seq[seq.count-n])
            } else {
                var l:String; repeat { l=letters.randomElement()! } while l==seq[seq.count-n]
                seq.append(l)
            }
        }
        return seq
    }
}
