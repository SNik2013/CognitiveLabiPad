import SwiftUI

struct ContentView: View {
    let columns = [GridItem(.adaptive(minimum: 300, maximum: 400), spacing: 16)]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 0) {
                        heroSection
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(CognitiveTest.all) { test in
                                NavigationLink(destination: destination(for: test)) {
                                    TestCardView(test: test)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationTitle("CognitiveLab 🧠")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var heroSection: some View {
        VStack(spacing: 12) {
            Text("WORKING MEMORY RESEARCH BATTERY")
                .font(.caption).fontWeight(.semibold)
                .foregroundColor(.blue)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Color.blue.opacity(0.15))
                .clipShape(Capsule())
            Text("Cognitive Test Suite")
                .font(.largeTitle).fontWeight(.bold)
            Text("Select a test below to read instructions and begin. Results are shown at the end of each session.")
                .font(.callout).foregroundColor(.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.vertical, 40)
    }

    @ViewBuilder
    private func destination(for test: CognitiveTest) -> some View {
        switch test.route {
        case .digitSpan:       DigitSpanView()
        case .corsiBlock:      CorsiBlockView()
        case .brownPeterson:   BrownPetersonView()
        case .sternberg:       SternbergView()
        case .letterNumber:    LetterNumberSequencingView()
        case .serialReversal:  SerialReversalView()
        case .pasat:           PASATView()
        case .operationSpan:   OperationSpanView()
        case .readingSpan:     ReadingSpanView()
        case .countingSpan:    CountingSpanView()
        case .visuospatial:    VisuospatialReorderingView()
        case .nBack:           NBackView()
        case .recognition:     RecognitionMemoryView()
        }
    }
}

// MARK: - Test card
struct TestCardView: View {
    let test: CognitiveTest
    @State private var hovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: test.icon)
                    .font(.title2)
                    .foregroundColor(test.accentColor)
                    .frame(width: 46, height: 46)
                    .background(test.accentColor.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 3) {
                    Text(test.category.uppercased())
                        .font(.caption2).fontWeight(.semibold)
                        .foregroundColor(test.accentColor)
                        .kerning(0.6)
                    Text(test.name)
                        .font(.headline).foregroundColor(.primary)
                }
            }
            Text(test.description)
                .font(.subheadline).foregroundColor(.textMuted)
                .lineLimit(3)
            HStack(spacing: 6) {
                ForEach(test.tags, id: \.self) { tag in
                    Text(tag)
                        .font(.caption2).fontWeight(.medium)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color.card3)
                        .clipShape(Capsule())
                        .foregroundColor(.textMuted)
                }
                Spacer()
            }
            Text("Start Test →")
                .font(.subheadline).fontWeight(.semibold)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(test.accentColor)
                .clipShape(RoundedRectangle(cornerRadius: .rSm))
        }
        .padding(20)
        .background(Color.card)
        .clipShape(RoundedRectangle(cornerRadius: .rLg))
        .overlay(
            RoundedRectangle(cornerRadius: .rLg)
                .stroke(Color.appBorder, lineWidth: 1)
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(test.accentColor)
                .frame(height: 3)
                .clipShape(RoundedRectangle(cornerRadius: .rLg))
                .frame(maxWidth: .infinity, alignment: .top)
                .clipped()
        }
    }
}
