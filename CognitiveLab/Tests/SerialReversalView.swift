import SwiftUI

struct SerialReversalView: View {
    enum SubTask: Int, CaseIterable { case wordReversal=0, daysBackward, countMinus3, countMinus7 }
    enum Phase { case instructions, running, results }

    @Environment(\.dismiss) var dismiss
    @State private var phase: Phase = .instructions
    @State private var subTask: SubTask = .wordReversal

    // Word reversal
    @State private var words = ["WORLD","BRAIN","STUDY","LOGIC","CLOCK","WATER"]
    @State private var wordIdx = 0; @State private var wordInput = ""; @State private var wordScore = 0
    @State private var wordFB: String? = nil

    // Days
    let daysOrder = ["Saturday","Friday","Thursday","Wednesday","Tuesday","Monday","Sunday"]
    @State private var dayIdx = 0; @State private var dayInput = ""; @State private var dayScore = 0
    @State private var dayFB: String? = nil
    @State private var completedDays: [String] = []

    // Count -3
    @State private var c3Val = 30; @State private var c3Step = 0; @State private var c3Score = 0
    @State private var c3Input = ""; @State private var c3FB: String? = nil

    // Count -7
    @State private var c7Val = 100; @State private var c7Step = 0; @State private var c7Score = 0
    @State private var c7Input = ""; @State private var c7FB: String? = nil

    @State private var scores: [SubTask:String] = [:]

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .running: runningView
            case .results: resultsView
            }
        }
        .navigationTitle("Serial Reversal Tasks")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            InstructionCard(title:"Serial Reversal Tasks", bullets:[
                "Word Reversal: Type each word spelled backwards.",
                "Days Backward: Type days of the week in reverse order.",
                "Count –3: From 30, type each value counting back by 3.",
                "Count –7: From 100, count back by 7 for 12 steps."
            ]) { beginTest() }
        }.padding() }
    }

    @ViewBuilder private var runningView: some View {
        VStack(spacing:0) {
            // Tab bar
            HStack(spacing:4) {
                ForEach(SubTask.allCases, id:\.rawValue) { st in
                    Button(tabLabel(st)) { subTask = st }
                        .font(.caption).fontWeight(.semibold)
                        .padding(.vertical,8).padding(.horizontal,12)
                        .background(subTask==st ? Color.blue : Color.card3)
                        .foregroundColor(subTask==st ? .white : .textMuted)
                        .clipShape(RoundedRectangle(cornerRadius:8))
                }
                Spacer()
            }
            .padding()

            ScrollView {
                switch subTask {
                case .wordReversal: wordView
                case .daysBackward: daysView
                case .countMinus3:  count3View
                case .countMinus7:  count7View
                }
            }
        }
    }

    private func tabLabel(_ st: SubTask) -> String {
        switch st {
        case .wordReversal: return "Words"
        case .daysBackward: return "Days"
        case .countMinus3:  return "–3"
        case .countMinus7:  return "–7"
        }
    }

    // MARK: Word reversal
    private var wordView: some View {
        VStack(spacing:20) {
            TrialInfoBar(items:[("Word","\(wordIdx+1) / \(words.count)"),("Score","\(wordScore)")])
            if wordIdx < words.count {
                Text(words[wordIdx])
                    .font(.system(size:48,weight:.black,design:.monospaced))
                    .padding(20).background(Color.card3).clipShape(RoundedRectangle(cornerRadius:.r))
                TextField("Spell it backwards…", text:$wordInput)
                    .font(.system(size:26,weight:.bold,design:.monospaced))
                    .autocorrectionDisabled().textInputAutocapitalization(.characters)
                    .multilineTextAlignment(.center).padding()
                    .background(Color.card3).clipShape(RoundedRectangle(cornerRadius:.rSm))
                if let fb=wordFB { Text(fb).font(.callout).foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger) }
                HStack(spacing:12) {
                    Button("Skip") { nextWord() }.buttonStyle(SecondaryButtonStyle())
                    Button("Submit →") { submitWord() }.buttonStyle(PrimaryButtonStyle())
                }
            } else {
                VStack(spacing:12) {
                    Image(systemName:"checkmark.circle.fill").font(.system(size:60)).foregroundColor(.appSuccess)
                    Text("Words complete! Score: \(wordScore) / \(words.count)").font(.title3).fontWeight(.semibold)
                }
                .padding()
            }
        }.padding()
    }

    private func submitWord() {
        let expected = String(words[wordIdx].reversed())
        let correct = wordInput.uppercased().trimmingCharacters(in:.whitespaces) == expected
        if correct { wordScore += 1 }
        wordFB = correct ? "✓ Correct!" : "✗ Expected: \(expected)"
        DispatchQueue.main.asyncAfter(deadline:.now()+0.8) { nextWord() }
    }

    private func nextWord() {
        wordFB = nil; wordInput = ""
        wordIdx += 1
        if wordIdx >= words.count {
            scores[.wordReversal] = "\(wordScore) / \(words.count)"
            subTask = .daysBackward
        }
    }

    // MARK: Days
    private var daysView: some View {
        VStack(spacing:20) {
            TrialInfoBar(items:[("Day","\(dayIdx+1) / 7"),("Score","\(dayScore)")])
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:6) {
                    Text("Saturday →").foregroundColor(.textMuted).font(.caption)
                    ForEach(completedDays,id:\.self) { d in
                        Text(d).font(.caption).padding(.horizontal,8).padding(.vertical,4)
                            .background(Color.appSuccess.opacity(0.2))
                            .foregroundColor(.appSuccess).clipShape(Capsule())
                    }
                }
            }
            if dayIdx < daysOrder.count {
                TextField("Next day…", text:$dayInput)
                    .font(.system(size:26,weight:.bold))
                    .autocorrectionDisabled()
                    .multilineTextAlignment(.center).padding()
                    .background(Color.card3).clipShape(RoundedRectangle(cornerRadius:.rSm))
                if let fb=dayFB { Text(fb).font(.callout).foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger) }
                Button("Submit →") { submitDay() }.buttonStyle(PrimaryButtonStyle())
            } else {
                successBadge("Days complete! \(dayScore) / 7")
            }
        }.padding()
    }

    private func submitDay() {
        let expected = daysOrder[dayIdx]
        let correct  = dayInput.trimmingCharacters(in:.whitespaces).lowercased() == expected.lowercased()
        if correct { dayScore += 1 }
        completedDays.append(correct ? expected : "[\(expected)]")
        dayFB = correct ? "✓" : "✗ \(expected)"
        dayInput = ""
        DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
            dayFB = nil; dayIdx += 1
            if dayIdx >= daysOrder.count { scores[.daysBackward]="\(dayScore) / 7"; subTask = .countMinus3 }
        }
    }

    // MARK: Count -3
    private var count3View: some View {
        VStack(spacing:20) {
            TrialInfoBar(items:[("Step","\(c3Step) / 10"),("Score","\(c3Score)")])
            Text("\(c3Val)")
                .font(.system(size:64,weight:.black,design:.rounded)).foregroundColor(.blue)
            Text("→ enter the next value (–3)").font(.caption).foregroundColor(.textMuted)
            TextField("Next…", text:$c3Input).keyboardType(.numberPad)
                .font(.system(size:28,weight:.bold)).multilineTextAlignment(.center)
                .padding().background(Color.card3).clipShape(RoundedRectangle(cornerRadius:.rSm))
            if let fb=c3FB { Text(fb).font(.callout).foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger) }
            if c3Step<10 { Button("Submit →") { submitC3() }.buttonStyle(PrimaryButtonStyle()) }
            else { successBadge("Count –3 done! \(c3Score) / 10") }
        }.padding()
    }

    private func submitC3() {
        guard let v=Int(c3Input) else { return }
        let expected = c3Val-3; let correct=(v==expected)
        if correct { c3Score+=1 }
        c3Val=expected; c3Step+=1; c3FB = correct ? "✓" : "✗ \(expected)"
        c3Input=""
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) { c3FB=nil }
        if c3Step>=10 { scores[.countMinus3]="\(c3Score) / 10"; DispatchQueue.main.asyncAfter(deadline:.now()+0.6){ subTask = .countMinus7 } }
    }

    // MARK: Count -7
    private var count7View: some View {
        VStack(spacing:20) {
            TrialInfoBar(items:[("Step","\(c7Step) / 12"),("Score","\(c7Score)")])
            Text("\(c7Val)")
                .font(.system(size:64,weight:.black,design:.rounded)).foregroundColor(.purple)
            Text("→ enter the next value (–7)").font(.caption).foregroundColor(.textMuted)
            TextField("Next…", text:$c7Input).keyboardType(.numberPad)
                .font(.system(size:28,weight:.bold)).multilineTextAlignment(.center)
                .padding().background(Color.card3).clipShape(RoundedRectangle(cornerRadius:.rSm))
            if let fb=c7FB { Text(fb).font(.callout).foregroundColor(fb.hasPrefix("✓") ? .appSuccess:.appDanger) }
            if c7Step<12 { Button("Submit →") { submitC7() }.buttonStyle(PrimaryButtonStyle()) }
            else { successBadge("Count –7 done! \(c7Score) / 12") }
        }.padding()
    }

    private func submitC7() {
        guard let v=Int(c7Input) else { return }
        let expected = c7Val-7; let correct=(v==expected)
        if correct { c7Score+=1 }
        c7Val=expected; c7Step+=1; c7FB = correct ? "✓" : "✗ \(expected)"
        c7Input=""
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) { c7FB=nil }
        if c7Step>=12 {
            scores[.countMinus7]="\(c7Score) / 12"
            DispatchQueue.main.asyncAfter(deadline:.now()+0.6){ phase = .results }
        }
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            Text("Results").font(.title2).fontWeight(.bold)
            VStack(spacing:0) {
                HStack { Text("Task").bold();Spacer();Text("Score")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach([
                    ("Word Reversal", scores[.wordReversal] ?? "–"),
                    ("Days Backward", scores[.daysBackward] ?? "–"),
                    ("Count –3 (from 30)", scores[.countMinus3] ?? "–"),
                    ("Count –7 (from 100)", scores[.countMinus7] ?? "–"),
                ], id:\.0) { row in
                    HStack { Text(row.0);Spacer();Text(row.1).fontWeight(.semibold) }
                        .padding(.horizontal,10).padding(.vertical,8)
                        .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()
            ResultButtons(onHome:{dismiss()},onRetry:{phase = .instructions})
        }.padding() }
    }

    @ViewBuilder private func successBadge(_ msg:String) -> some View {
        HStack(spacing:10) {
            Image(systemName:"checkmark.circle.fill").foregroundColor(.appSuccess)
            Text(msg).fontWeight(.semibold)
        }
        .padding().background(Color.appSuccess.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius:.rSm))
    }

    private func beginTest() {
        words = ["WORLD","BRAIN","STUDY","LOGIC","CLOCK","WATER","FLAME","STONE"].shuffled().prefix(6).map{$0}
        wordIdx=0;wordScore=0;dayIdx=0;dayScore=0;completedDays=[]
        c3Val=30;c3Step=0;c3Score=0;c7Val=100;c7Step=0;c7Score=0
        scores=[:];subTask = .wordReversal; phase = .running
    }
}
