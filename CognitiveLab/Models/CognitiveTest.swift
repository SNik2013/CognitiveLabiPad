import SwiftUI

struct CognitiveTest: Identifiable {
    let id = UUID()
    let name: String
    let category: String
    let description: String
    let icon: String
    let accentColor: Color
    let tags: [String]
    let route: TestRoute

    enum TestRoute {
        case digitSpan, corsiBlock, brownPeterson, sternberg,
             letterNumber, serialReversal, pasat, operationSpan,
             readingSpan, countingSpan, visuospatial, nBack, recognition
    }

    static let all: [CognitiveTest] = [
        .init(name: "Digit Span",
              category: "Working Memory",
              description: "Digits appear one at a time. Recall forward or backward. Measures verbal span.",
              icon: "number.square.fill", accentColor: .blue,
              tags: ["Forward", "Backward", "Adaptive"], route: .digitSpan),

        .init(name: "Corsi Block-Tapping",
              category: "Spatial Memory",
              description: "Blocks flash in sequence on a spatial board. Tap them back in order.",
              icon: "square.grid.3x3.fill", accentColor: .purple,
              tags: ["Spatial", "Sequential", "Adaptive"], route: .corsiBlock),

        .init(name: "Brown–Peterson Task",
              category: "Forgetting Curve",
              description: "Memorise 3 consonants, do arithmetic, then recall. Shows rapid forgetting.",
              icon: "chart.line.downtrend.xyaxis", accentColor: .pink,
              tags: ["Distractor", "Decay", "Short-term"], route: .brownPeterson),

        .init(name: "Sternberg Task",
              category: "Item Recognition",
              description: "Study a digit set, then judge whether each probe digit was in it. RT recorded.",
              icon: "bolt.fill", accentColor: .orange,
              tags: ["Reaction Time", "Accuracy", "Set Size"], route: .sternberg),

        .init(name: "Letter–Number Sequencing",
              category: "Sequencing",
              description: "Reorder a mixed alphanumeric sequence: numbers ascending, then letters alphabetical.",
              icon: "textformat.abc", accentColor: .green,
              tags: ["Reordering", "Adaptive"], route: .letterNumber),

        .init(name: "Serial Reversal Tasks",
              category: "Executive Function",
              description: "Spell words backward, recite days in reverse, count back by 3s and 7s.",
              icon: "arrow.triangle.2.circlepath", accentColor: .cyan,
              tags: ["Words", "Days", "Counting"], route: .serialReversal),

        .init(name: "PASAT",
              category: "Processing Speed",
              description: "Digits appear at fixed intervals. Enter the sum of the current and previous digit.",
              icon: "plus.circle.fill", accentColor: .red,
              tags: ["Arithmetic", "Paced", "Sustained"], route: .pasat),

        .init(name: "Operation Span",
              category: "Complex Span",
              description: "Answer math problems, remember letters, then recall the letters in order.",
              icon: "function", accentColor: Color(red:0.98,green:0.45,blue:0.09),
              tags: ["Dual Task", "Math", "Letters"], route: .operationSpan),

        .init(name: "Reading Span",
              category: "Complex Span",
              description: "Judge sentences for sense, remember each last word, recall them at set end.",
              icon: "book.fill", accentColor: Color(red:0.52,green:0.80,blue:0.09),
              tags: ["Sentences", "Dual Task", "Recall"], route: .readingSpan),

        .init(name: "Counting Span",
              category: "Complex Span",
              description: "Count blue dots per display, then recall the sequence of counts.",
              icon: "circle.grid.2x2.fill", accentColor: .indigo,
              tags: ["Visual", "Counting", "Sequence"], route: .countingSpan),

        .init(name: "Visuospatial Reordering",
              category: "Spatial Memory",
              description: "A 3×3 grid lights up sequentially. Reproduce the path by tapping the cells.",
              icon: "map.fill", accentColor: .teal,
              tags: ["Grid", "Path", "Adaptive"], route: .visuospatial),

        .init(name: "N-Back Task",
              category: "Updating",
              description: "A letter stream appears. Tap when the current letter matches N positions back.",
              icon: "repeat.circle.fill", accentColor: Color(red:0.66,green:0.33,blue:0.97),
              tags: ["1-Back", "2-Back", "3-Back"], route: .nBack),

        .init(name: "Recognition Memory",
              category: "Long-term Memory",
              description: "Study words, then identify old vs new. Accuracy and d′ (d-prime) are computed.",
              icon: "brain.head.profile", accentColor: Color(white: 0.5),
              tags: ["Study/Test", "Old/New", "d-prime"], route: .recognition),
    ]
}
