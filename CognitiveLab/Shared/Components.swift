import SwiftUI

// MARK: - Feedback banner
struct FeedbackBanner: View {
    let correct: Bool
    let message: String
    var body: some View {
        Text(message)
            .font(.headline)
            .foregroundColor(correct ? .appSuccess : .appDanger)
            .padding(.vertical, 10)
            .padding(.horizontal, 20)
            .background((correct ? Color.appSuccess : Color.appDanger).opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: .rSm))
            .overlay(RoundedRectangle(cornerRadius: .rSm)
                .stroke((correct ? Color.appSuccess : Color.appDanger).opacity(0.4), lineWidth: 1))
    }
}

// MARK: - Large stimulus display
struct StimulusLabel: View {
    let text: String
    var size: CGFloat = 80
    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .bold, design: .rounded))
            .foregroundColor(.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
    }
}

// MARK: - Trial info bar
struct TrialInfoBar: View {
    let items: [(String, String)]
    var body: some View {
        HStack {
            ForEach(Array(items.enumerated()), id: \.offset) { _, pair in
                HStack(spacing: 4) {
                    Text(pair.0).foregroundColor(.textMuted).font(.caption)
                    Text(pair.1).foregroundColor(.primary).font(.caption).fontWeight(.semibold)
                }
                if pair.0 != items.last!.0 { Spacer() }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.card3)
        .clipShape(RoundedRectangle(cornerRadius: .rSm))
    }
}

// MARK: - YES / NO buttons
struct YesNoButtons: View {
    let onYes: () -> Void
    let onNo:  () -> Void
    var body: some View {
        HStack(spacing: 20) {
            Button("YES", action: onYes)
                .buttonStyle(PrimaryButtonStyle(color: .appSuccess))
                .frame(minWidth: 140)
            Button("NO", action: onNo)
                .buttonStyle(PrimaryButtonStyle(color: .appDanger))
                .frame(minWidth: 140)
        }
    }
}

// MARK: - OLD / NEW buttons
struct OldNewButtons: View {
    let onOld: () -> Void
    let onNew: () -> Void
    var body: some View {
        HStack(spacing: 20) {
            Button("OLD", action: onOld)
                .buttonStyle(PrimaryButtonStyle(color: .blue))
                .frame(minWidth: 140)
            Button("NEW", action: onNew)
                .buttonStyle(PrimaryButtonStyle(color: .card3))
                .frame(minWidth: 140)
        }
    }
}

// MARK: - Progress bar
struct ProgressBar: View {
    let value: Double // 0–1
    var color: Color = .blue
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3).fill(Color.card3)
                RoundedRectangle(cornerRadius: 3).fill(color)
                    .frame(width: geo.size.width * max(0, min(1, value)))
            }
        }
        .frame(height: 6)
    }
}

// MARK: - Stats table row
struct StatRow: View {
    let label: String
    let value: String
    var valueColor: Color = .primary
    var body: some View {
        HStack {
            Text(label).foregroundColor(.textMuted).font(.subheadline)
            Spacer()
            Text(value).fontWeight(.semibold).foregroundColor(valueColor)
        }
        .padding(.vertical, 6)
        .overlay(Divider().opacity(0.3), alignment: .bottom)
    }
}

// MARK: - Score display
struct ScoreDisplay: View {
    let value: String
    let label: String
    var color: Color = .blue
    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 72, weight: .black, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.callout)
                .foregroundColor(.textMuted)
        }
        .padding(.vertical, 12)
    }
}

// MARK: - Mode picker
struct ModePicker<T: Hashable>: View {
    let options: [(label: String, value: T)]
    @Binding var selection: T
    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value.hashValue) { opt in
                Button(opt.label) { selection = opt.value }
                    .font(.subheadline).fontWeight(.semibold)
                    .padding(.vertical, 8).padding(.horizontal, 16)
                    .background(selection == opt.value ? Color.card : Color.clear)
                    .foregroundColor(selection == opt.value ? .primary : .textMuted)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
        }
        .padding(4)
        .background(Color.card3)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Instruction card
struct InstructionCard: View {
    let title: String
    let bullets: [String]
    let onStart: () -> Void
    var extraContent: AnyView? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(title)
                .font(.title).fontWeight(.bold)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(bullets, id: \.self) { b in
                    HStack(alignment: .top, spacing: 10) {
                        Text("•").foregroundColor(.blue)
                        Text(b).font(.callout).foregroundColor(.textMuted)
                    }
                }
            }
            if let extra = extraContent { extra }
            Button("Begin Test", action: onStart)
                .buttonStyle(PrimaryButtonStyle())
                .frame(maxWidth: .infinity)
        }
        .padding(28)
        .cardStyle()
        .frame(maxWidth: 600)
    }
}

// MARK: - Result buttons row
struct ResultButtons: View {
    let onHome: () -> Void
    let onRetry: () -> Void
    var body: some View {
        HStack(spacing: 16) {
            Button("← Home", action: onHome).buttonStyle(SecondaryButtonStyle())
            Button("Try Again", action: onRetry).buttonStyle(PrimaryButtonStyle())
        }
    }
}
