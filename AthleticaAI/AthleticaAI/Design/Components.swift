import SwiftUI

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var action: String? = nil
    var onAction: (() -> Void)? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(AppFont.section()).foregroundColor(.appText)
                if let subtitle { Text(subtitle).font(AppFont.caption()).foregroundColor(.appTextSecondary) }
            }
            Spacer()
            if let action, let onAction {
                Button(action: onAction) {
                    Text(action).font(AppFont.caption()).foregroundColor(.appAccent)
                }
            }
        }
    }
}

struct StatPill: View {
    let icon: String
    let value: String
    let label: String
    var tint: Color = .appAccent
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundColor(tint)
                Text(label).font(AppFont.small()).foregroundColor(.appTextSecondary)
            }
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded)).foregroundColor(.appText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard(padding: 14)
    }
}

struct ProgressRing: View {
    let progress: Double
    var size: CGFloat = 64
    var line: CGFloat = 7
    var color: Color = .appAccent
    var label: String? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        ZStack {
            Circle().stroke(Color.appBorder, lineWidth: line)
            Circle()
                .trim(from: 0, to: min(1, max(0, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? .none : .spring(response: 0.7, dampingFraction: 0.8), value: progress)
            if let label {
                Text(label).font(.system(size: size * 0.24, weight: .bold, design: .rounded)).foregroundColor(.appText)
            }
        }
        .frame(width: size, height: size)
    }
}

struct TagLabel: View {
    let text: String
    var color: Color = .appAccent
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}

struct EmptyStateCard: View {
    let icon: String
    let title: String
    let message: String
    var buttonTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 34))
                .foregroundColor(.appAccent)
                .padding(.bottom, 4)
            Text(title).font(AppFont.section()).foregroundColor(.appText).multilineTextAlignment(.center)
            Text(message).font(AppFont.body()).foregroundColor(.appTextSecondary).multilineTextAlignment(.center)
            if let buttonTitle, let action {
                Button(buttonTitle, action: action)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity)
        .appCard(padding: 24)
    }
}

struct LoadingOverlay: View {
    let message: String
    var body: some View {
        VStack(spacing: 14) {
            ProgressView().tint(.appAccent).scaleEffect(1.2)
            Text(message).font(AppFont.caption()).foregroundColor(.appTextSecondary)
        }
        .padding(28)
        .background(Color.appCard)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.appBorder, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.4), radius: 20, y: 8)
    }
}

struct WorkoutExerciseRowCard: View {
    let exercise: PlannedExercise
    var isActive: Bool = false
    var isDone: Bool = false
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(isDone ? Color.appAccent.opacity(0.2) : Color.appSurface)
                    .frame(width: 44, height: 44)
                Image(systemName: isDone ? "checkmark.circle.fill" : "dumbbell.fill")
                    .foregroundColor(isDone ? .appAccent : .appTextSecondary)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name).font(AppFont.bodyBold()).foregroundColor(.appText).lineLimit(2)
                Text("\(exercise.muscleGroup) • \(exercise.sets) x \(exercise.repsLabel) • RIR \(exercise.rir)")
                    .font(AppFont.small()).foregroundColor(.appTextSecondary)
                Text("Descanso \(exercise.restLabel)\(exercise.suggestedLoadKg.map { " • \(formatDecimal($0, digits: 1)) kg" } ?? "")")
                    .font(.system(size: 11)).foregroundColor(.appTextSecondary.opacity(0.9))
            }
            Spacer()
            if let load = exercise.suggestedLoadKg, load > 0 {
                Text("\(formatDecimal(load, digits: 1)) kg")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.appAccent)
            }
        }
        .padding(14)
        .background(Color.appCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isActive ? Color.appAccent : (isDone ? Color.appAccent.opacity(0.4) : Color.appBorder), lineWidth: isActive ? 1.5 : 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
