import SwiftUI

struct BrownPetersonView: View {
    enum Phase { case instructions, letters, distractor, recall, results }

    @Environment(\.dismiss) var dismiss
    @State private var phase: Phase = .instructions
    @State private var currentLetters = ""
    @State private var trialIndex = 0
    @State private var mathQuestion = ""
    @State private var mathAnswer = 0
    @State private var mathInput = ""
    @State private var mathFeedback = ""
    @State private var recallInput = ""
    @State private var remaining = 0
    @State private var trialResults: [TrialResult] = []
    @State private var timer: Timer?
    @State private var letterTimer: Timer?

    let delays = [3, 6, 9, 12, 15, 18]
    let consonants = Array("BCDFGHJKLMNPQRSTVWXZ")

    struct TrialResult: Identifiable {
        let id = UUID()
        let delay: Int; let target: String; let response: String; let correct: Bool
    }

    var body: some View {
        ZStack { Color.appBg.ignoresSafeArea()
            switch phase {
            case .instructions: instructionsView
            case .letters:      lettersView
            case .distractor:   distractorView
            case .recall:       recallView
            case .results:      resultsView
            }
        }
        .navigationTitle("Brown–Peterson")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { timer?.invalidate(); letterTimer?.invalidate() }
    }

    private var instructionsView: some View {
        ScrollView { VStack(spacing:24) {
            InstructionCard(title:"Brown–Peterson Task", bullets:[
                "Three consonants appear briefly – memorise them.",
                "Then solve arithmetic problems as a distractor.",
                "After the delay (3–18 s) recall the three letters.",
                "Six trials at increasing delays show your forgetting curve."
            ]) { startTest() }
        }.padding() }
    }

    private var lettersView: some View {
        VStack(spacing:32) {
            Text("Memorise these letters:").font(.callout).foregroundColor(.textMuted)
            Text(currentLetters)
                .font(.system(size:80,weight:.black,design:.monospaced))
                .foregroundColor(.primary)
                .kerning(20)
            HStack(spacing:8) {
                ForEach(0..<remaining, id:\.self) { _ in
                    Circle().fill(Color.appWarning).frame(width:12,height:12)
                }
            }
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity)
        .padding()
    }

    private var distractorView: some View {
        VStack(spacing:24) {
            Text("Distractor – solve arithmetic:").font(.callout).foregroundColor(.textMuted)
            Text(mathQuestion)
                .font(.system(size:38,weight:.bold))
            TextField("Answer", text:$mathInput)
                .keyboardType(.numberPad)
                .font(.system(size:28,weight:.bold))
                .multilineTextAlignment(.center)
                .padding()
                .background(Color.card3)
                .clipShape(RoundedRectangle(cornerRadius:.rSm))
                .frame(maxWidth:200)
            Button("Submit") { submitMath() }.buttonStyle(PrimaryButtonStyle())
            Text(mathFeedback).font(.callout)
                .foregroundColor(mathFeedback.hasPrefix("✓") ? .appSuccess : .appDanger)
                .animation(.easeInOut, value: mathFeedback)

            HStack(spacing:6) {
                ForEach(0..<remaining, id:\.self) { _ in
                    RoundedRectangle(cornerRadius:2).fill(Color.appWarning)
                        .frame(width:20,height:8)
                }
                Spacer()
            }
            .padding(.horizontal)
            Text("\(remaining)s remaining").font(.caption).foregroundColor(.textMuted)
        }
        .frame(maxWidth:480)
        .padding()
    }

    private var recallView: some View {
        VStack(spacing:24) {
            Text("What were the three letters?").font(.title3).fontWeight(.semibold)
            TextField("e.g. XQR", text:$recallInput)
                .font(.system(size:40,weight:.bold,design:.monospaced))
                .multilineTextAlignment(.center)
                .autocorrectionDisabled().textInputAutocapitalization(.characters)
                .padding()
                .background(Color.card3)
                .clipShape(RoundedRectangle(cornerRadius:.rSm))
                .frame(maxWidth:240)
            Button("Submit Recall") { submitRecall() }.buttonStyle(PrimaryButtonStyle())
        }
        .frame(maxWidth:.infinity,maxHeight:.infinity).padding()
    }

    private var resultsView: some View {
        ScrollView { VStack(spacing:24) {
            Text("Forgetting Curve").font(.title2).fontWeight(.bold)
            HStack(spacing:8) {
                ForEach(trialResults) { r in
                    VStack(spacing:4) {
                        Text("\(r.delay)s").font(.caption2).foregroundColor(.textMuted)
                        Circle()
                            .fill(r.correct ? Color.appSuccess : Color.appDanger)
                            .frame(width:24,height:24)
                    }
                }
            }
            .padding()
            .background(Color.card3)
            .clipShape(RoundedRectangle(cornerRadius:.r))

            VStack(spacing:0) {
                HStack { Text("Delay").bold();Spacer();Text("Target");Spacer();Text("Given");Spacer();Text("✓/✗")}
                    .font(.caption).foregroundColor(.textMuted).padding(10).background(Color.card3)
                ForEach(trialResults) { r in
                    HStack {
                        Text("\(r.delay)s");Spacer()
                        Text(r.target).foregroundColor(.blue);Spacer()
                        Text(r.response.isEmpty ? "—":r.response);Spacer()
                        Image(systemName:r.correct ? "checkmark":"xmark")
                            .foregroundColor(r.correct ? .appSuccess:.appDanger)
                    }
                    .padding(.horizontal,10).padding(.vertical,8)
                    .overlay(Divider().opacity(0.3),alignment:.bottom)
                }
            }.cardStyle()

            let score = trialResults.filter{$0.correct}.count
            Text("Score: \(score) / \(trialResults.count)")
                .font(.title3).fontWeight(.semibold)
            ResultButtons(onHome:{dismiss()}, onRetry:{resetTest()})
        }.padding() }
    }

    // MARK: Logic
    private func startTest() { trialIndex=0;trialResults=[];showLetters() }
    private func resetTest() { phase = .instructions }

    private func showLetters() {
        currentLetters = randomConsonants()
        remaining = 2
        phase = .letters
        letterTimer = Timer.scheduledTimer(withTimeInterval:1,repeats:true) { t in
            remaining -= 1
            if remaining <= 0 { t.invalidate();startDistractor() }
        }
    }

    private func startDistractor() {
        mathInput=""; mathFeedback=""
        nextMath()
        remaining = delays[trialIndex]
        phase = .distractor
        timer = Timer.scheduledTimer(withTimeInterval:1,repeats:true) { t in
            remaining -= 1
            if remaining <= 0 { t.invalidate();phase = .recall;recallInput="" }
        }
    }

    private func nextMath() {
        let a=Int.random(in:3...15); let b=Int.random(in:2...10)
        let plus=Bool.random()
        mathQuestion = "\(a) \(plus ? "+":"-") \(b) = ?"
        mathAnswer = plus ? a+b : a-b
        mathInput = ""
    }

    private func submitMath() {
        guard let v=Int(mathInput) else { return }
        mathFeedback = v==mathAnswer ? "✓" : "✗ (\(mathAnswer))"
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) { nextMath() }
    }

    private func submitRecall() {
        timer?.invalidate()
        let resp = recallInput.trimmingCharacters(in:.whitespaces).uppercased()
        let correct = resp == currentLetters
        trialResults.append(TrialResult(delay:delays[trialIndex],target:currentLetters,response:resp,correct:correct))
        trialIndex += 1
        if trialIndex < delays.count { showLetters() } else { phase = .results }
    }

    private func randomConsonants() -> String {
        var pool = consonants.shuffled()
        return String([pool[0],pool[1],pool[2]])
    }
}
