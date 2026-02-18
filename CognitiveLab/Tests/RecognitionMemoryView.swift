import SwiftUI

struct RecognitionMemoryView: View {
    enum Phase { case instructions, study, distractor, test, results }

    @Environment(\.dismiss) var dismiss
    @State private var phase: Phase = .instructions
    @State private var studyWords: [String] = []
    @State private var foilWords: [String] = []
    @State private var testList: [(word:String,isOld:Bool)] = []
    @State private var studyIdx = 0
    @State private var studyRemaining = 2
    @State private var testIdx = 0
    @State private var testLog: [(word:String,isOld:Bool,pressed:Bool,correct:Bool)] = []
    @State private var testFeedback: String? = nil
    @State private var distRemaining = 15
    @State private var distMath = ""
    @State private var distAns = 0
    @State private var distInput = ""
    @State private var distFB: String? = nil
    @State private var studyTimer: Timer?
    @State private var distTimer: Timer?
    @State private var runningTask: Task<Void,Never>?

    let studyN = 15; let foilN = 15
    let wordPool = [
        "apple","mountain","freedom","candle","thunder","mirror","garden","silver",
        "journey","crystal","dragon","horizon","melody","ancient","whisper","ladder",
        "copper","shadow","forest","lantern","puzzle","violet","marble","falcon",
        "temple","glacier","harmony","feather","cobalt","prism","anchor","beacon",
        "clover","dagger","ember","gravel","hunter","island","jasper","kettle",
        "laurel","mosaic","nectar","oyster","parcel","quartz","riddle","sentry","tangle"
    ]

    var currentTestItem: (word:String,isOld:Bool)? {
        guard testIdx < testList.count else { return nil }
        return testList[testIdx]
    }

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .study:        studyView
            case .distractor:   distractorView
            case .test:         testView
            case .results:      resultsView
            }
        }
        .navigationTitle("Recognition Memory")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { studyTimer?.invalidate(); distTimer?.invalidate(); runningTask?.cancel() }
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            InstructionCard(title:"Recognition Memory Task", bullets:[
                "Study phase: \(studyN) words appear one at a time – memorise them.",
                "A short distractor period follows to prevent rehearsal.",
                "Test phase: \(studyN+foilN) words appear (half old, half new).",
                "Tap OLD if you saw it during study, NEW if not.",
                "Accuracy and sensitivity (d′) are computed."
            ]) { beginTest() }
        }.padding() }
    }

    private var studyView: some View {
        VStack(spacing:24) {
            Text("📚 Study Phase").font(.caption).fontWeight(.semibold).foregroundColor(.blue)
                .padding(.horizontal,14).padding(.vertical,6).background(Color.blue.opacity(0.15)).clipShape(Capsule())
            ProgressBar(value:Double(studyIdx+1)/Double(studyN))
                .frame(maxWidth:480)
            Text("Word \(studyIdx+1) of \(studyN)").font(.caption).foregroundColor(.textMuted)
            Text(studyWords[safe:studyIdx]?.uppercased() ?? "")
                .font(.system(size:64,weight:.black,design:.rounded))
                .foregroundColor(.primary)
            Text("\(studyRemaining)s").font(.system(size:28,weight:.bold)).foregroundColor(.appWarning)
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity).padding()
    }

    private var distractorView: some View {
        VStack(spacing:24) {
            Text("🧮 Distractor Phase").font(.caption).fontWeight(.semibold).foregroundColor(.purple)
                .padding(.horizontal,14).padding(.vertical,6).background(Color.purple.opacity(0.15)).clipShape(Capsule())
            Text("Solve arithmetic to prevent rehearsal:").font(.callout).foregroundColor(.textMuted)
            Text(distMath).font(.system(size:32,weight:.bold))
            TextField("Answer", text:$distInput).keyboardType(.numberPad)
                .font(.system(size:28,weight:.bold)).multilineTextAlignment(.center)
                .padding().background(Color.card3).clipShape(RoundedRectangle(cornerRadius:.rSm)).frame(maxWidth:200)
            if let fb=distFB { Text(fb).font(.callout).foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger) }
            Button("Submit") { submitDist() }.buttonStyle(PrimaryButtonStyle())
            Text("\(distRemaining)s remaining").font(.callout).foregroundColor(.appWarning).fontWeight(.semibold)
        }
        .frame(maxWidth:480).padding()
    }

    private var testView: some View {
        VStack(spacing:24) {
            Text("🔍 Test Phase").font(.caption).fontWeight(.semibold).foregroundColor(.orange)
                .padding(.horizontal,14).padding(.vertical,6).background(Color.orange.opacity(0.15)).clipShape(Capsule())
            ProgressBar(value:Double(testIdx)/Double(testList.count),color:.orange)
                .frame(maxWidth:480)
            Text("\(testIdx+1) / \(testList.count)").font(.caption).foregroundColor(.textMuted)

            if let item=currentTestItem {
                Text(item.word.uppercased())
                    .font(.system(size:56,weight:.black,design:.rounded))
                    .foregroundColor(.primary)
                    .padding(24).background(Color.card3).clipShape(RoundedRectangle(cornerRadius:.r))
            }

            if let fb=testFeedback {
                Text(fb).font(.callout).fontWeight(.semibold)
                    .foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger)
                    .transition(.opacity)
            }

            OldNewButtons(onOld:{respondTest(true)},onNew:{respondTest(false)})
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity).padding()
    }

    private var resultsView: some View {
        let hits  = testLog.filter{ $0.isOld &&  $0.pressed}.count
        let miss  = testLog.filter{ $0.isOld && !$0.pressed}.count
        let fa    = testLog.filter{!$0.isOld &&  $0.pressed}.count
        let cr    = testLog.filter{!$0.isOld && !$0.pressed}.count
        let total = testLog.count
        let hitRate = (hits+miss)>0 ? Double(hits)/Double(hits+miss) : 0
        let faRate  = (fa+cr)>0    ? Double(fa)/Double(fa+cr)        : 0
        let dp = String(format:"%.2f", dPrime(hr:hitRate,fr:faRate))
        let acc = total>0 ? Int(Double(hits+cr)/Double(total)*100):0

        return ScrollView { VStack(spacing:24) {
            ScoreDisplay(value:dp,label:"Sensitivity (d′)")
            VStack(spacing:0) {
                ForEach([
                    ("Hits (old → OLD)",          "\(hits) / \(hits+miss)", "\(Int(hitRate*100))%"),
                    ("Misses (old → NEW)",         "\(miss)",""),
                    ("False Alarms (new → OLD)",   "\(fa) / \(fa+cr)", "\(Int(faRate*100))%"),
                    ("Correct Rejections",          "\(cr)",""),
                    ("Overall Accuracy",            "\(hits+cr) / \(total)","\(acc)%"),
                ],id:\.0) { row in
                    HStack {
                        Text(row.0).font(.subheadline).foregroundColor(.textMuted);Spacer()
                        Text(row.1).fontWeight(.semibold)
                        if !row.2.isEmpty { Text("  \(row.2)").font(.caption).foregroundColor(.textDim) }
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            Text("d′ > 2 = excellent  ·  1–2 = good  ·  0–1 = moderate  ·  < 0 = chance")
                .font(.caption).foregroundColor(.textDim).multilineTextAlignment(.center)
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    // MARK: Logic
    private func beginTest() {
        let pool=wordPool.shuffled()
        studyWords=Array(pool.prefix(studyN)); foilWords=Array(pool.dropFirst(studyN).prefix(foilN))
        studyIdx=0;testIdx=0;testLog=[];phase = .study
        startStudyTimer()
    }

    private func startStudyTimer() {
        studyRemaining=2
        studyTimer=Timer.scheduledTimer(withTimeInterval:1,repeats:true) { t in
            studyRemaining-=1
            if studyRemaining<=0 { t.invalidate();advanceStudy() }
        }
    }

    private func advanceStudy() {
        studyIdx+=1
        if studyIdx<studyN { startStudyTimer() }
        else { startDistractor() }
    }

    private func startDistractor() {
        distRemaining=15; distInput=""; distFB=nil; nextDistMath(); phase = .distractor
        distTimer=Timer.scheduledTimer(withTimeInterval:1,repeats:true) { t in
            distRemaining-=1
            if distRemaining<=0 { t.invalidate();startTestPhase() }
        }
    }

    private func nextDistMath() {
        let a=Int.random(in:3...18); let b=Int.random(in:2...12)
        let plus=Bool.random()
        distMath="\(a) \(plus ? "+":"-") \(b) = ?"
        distAns=plus ? a+b:a-b; distInput=""
    }

    private func submitDist() {
        guard let v=Int(distInput) else { return }
        distFB=v==distAns ? "✓":"✗ \(distAns)"
        DispatchQueue.main.asyncAfter(deadline:.now()+0.3){nextDistMath()}
    }

    private func startTestPhase() {
        testList=(studyWords.map{(word:$0,isOld:true)}+foilWords.map{(word:$0,isOld:false)}).shuffled()
        testIdx=0; phase = .test
    }

    private func respondTest(_ sayOld:Bool) {
        guard let item=currentTestItem else { return }
        let correct=(sayOld==item.isOld)
        testLog.append((word:item.word,isOld:item.isOld,pressed:sayOld,correct:correct))
        testFeedback=correct ? "✓" : (item.isOld ? "✗ This was in the study list":"✗ This was a new word")
        testIdx+=1
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
            testFeedback=nil
            if testIdx>=testList.count { phase = .results }
        }
    }

    private func dPrime(hr:Double,fr:Double) -> Double {
        let hrC=max(0.01,min(0.99,hr)); let frC=max(0.01,min(0.99,fr))
        return normInv(hrC)-normInv(frC)
    }

    private func normInv(_ p:Double) -> Double {
        // Rational approximation (Peter Acklam)
        let a=[-3.969683028665376e+01,2.209460984245205e+02,-2.759285104469687e+02,
                1.383577518672690e+02,-3.066479806614716e+01,2.506628277459239e+00]
        let b=[-5.447609879822406e+01,1.615858368580409e+02,-1.556989798598866e+02,
                6.680131188771972e+01,-1.328068155288572e+01]
        let c=[-7.784894002430293e-03,-3.223964580411365e-01,-2.400758277161838e+00,
               -2.549732539343734e+00,4.374664141464968e+00,2.938163982698783e+00]
        let d=[7.784695709041462e-03,3.224671290700398e-01,2.445134137142996e+00,3.754408661907416e+00]
        let plo=0.02425,phi=1.0-plo
        if p<plo {
            let q=sqrt(-2*log(p))
            return(((((c[0]*q+c[1])*q+c[2])*q+c[3])*q+c[4])*q+c[5])/((((d[0]*q+d[1])*q+d[2])*q+d[3])*q+1)
        }
        if p<=phi {
            let q=p-0.5;let r=q*q
            return(((((a[0]*r+a[1])*r+a[2])*r+a[3])*r+a[4])*r+a[5])*q/(((((b[0]*r+b[1])*r+b[2])*r+b[3])*r+b[4])*r+1)
        }
        let q=sqrt(-2*log(1-p))
        return-(((((c[0]*q+c[1])*q+c[2])*q+c[3])*q+c[4])*q+c[5])/((((d[0]*q+d[1])*q+d[2])*q+d[3])*q+1)
    }
}

private extension Array {
    subscript(safe i:Int) -> Element? { indices.contains(i) ? self[i]:nil }
}
