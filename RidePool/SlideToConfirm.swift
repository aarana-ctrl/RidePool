// SlideToConfirm.swift – RidePool
// For the two things you can't take back: asking for a seat, spending credits.
// Drag it across, or tap it twice. VoiceOver gets a plain button.

import SwiftUI

struct SlideToConfirm: View {
    let label: String
    let done: String
    let spoken: String
    /// Returns whether it worked.
    let action: () async -> Bool
    /// Called once the check mark has been up long enough to read.
    var finished: () -> Void = {}

    private enum Stage { case idle, busy, done }
    @State private var stage = Stage.idle
    @State private var x: CGFloat = 0
    @State private var isArmed = false
    @State private var failures = 0
    @GestureState private var isDragging = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let height: CGFloat = 64

    var body: some View {
        GeometryReader { box in
            let end = max(box.size.width - height, 1)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.rpRaised)
                Text(isArmed ? "Tap again, or slide" : label)
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .padding(.horizontal, height + 10)
                    .frame(maxWidth: .infinity)
                    .opacity(stage == .idle ? max(1 - x / end * 1.5, 0) : 0)
                Capsule().fill(Color.rpRed).frame(width: height + max(x, 0))
                Text(done)
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .foregroundStyle(Color.rpOnRed)
                    .padding(.leading, 24).padding(.trailing, height)
                    .frame(maxWidth: .infinity)
                    .opacity(stage == .done ? 1 : 0)
                thumb.offset(x: x)
            }
            .fontWeight(.semibold)
            .clipShape(.capsule)
            .contentShape(.capsule)
            .gesture(drag(end))
            .onTapGesture { tap(end) }
            .onChange(of: isDragging) { _, dragging in
                // A cancelled drag (a call, the edge swipe) never reaches onEnded.
                if !dragging, stage == .idle, x > 0 { settle(0) }
            }
            .accessibilityElement()
            .accessibilityLabel(spoken)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { confirm(end) }
        }
        .frame(height: height)
        .shake(on: failures)
        .sensoryFeedback(.success, trigger: stage) { $1 == .done }
        .sensoryFeedback(.impact(weight: .light), trigger: isDragging) { $1 }
    }

    private var thumb: some View {
        ZStack {
            Image(systemName: "arrow.right").opacity(stage == .idle ? 1 : 0)
            if stage == .busy { ProgressView().tint(.rpOnRed) }
            Image(systemName: "checkmark").opacity(stage == .done ? 1 : 0).scaleEffect(stage == .done ? 1 : 0.7)
        }
        .font(.title3.weight(.semibold))
        .foregroundStyle(Color.rpOnRed)
        .frame(width: height, height: height)
        .animation(.snappy(duration: 0.22), value: stage)
    }

    private func drag(_ end: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 5)
            .updating($isDragging) { _, dragging, _ in dragging = true }
            .onChanged { drag in
                guard stage == .idle, drag.startLocation.x < height * 1.6 else { return }
                let moved = drag.translation.width
                // Past either end it still follows, but with resistance.
                x = moved < 0 ? moved / 6 : moved > end ? end + (moved - end) / 6 : moved
            }
            .onEnded { drag in
                guard stage == .idle else { return }
                // Past the middle a flick is enough. Before it, letting go always means no.
                if x > end * 0.5, max(x, drag.predictedEndTranslation.width) > end * 0.85 { confirm(end) } else { settle(0) }
            }
    }

    private func settle(_ to: CGFloat) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.42, bounce: 0.08)) { x = to }
    }

    private func tap(_ end: CGFloat) {
        guard stage == .idle else { return }
        if isArmed { return confirm(end) }
        isArmed = true
        settle(26)
        Task {
            try? await Task.sleep(for: .milliseconds(220))
            if stage == .idle { settle(0) }
            try? await Task.sleep(for: .seconds(3.5))
            isArmed = false
        }
    }

    private func confirm(_ end: CGFloat) {
        guard stage == .idle else { return }
        stage = .busy
        settle(end)
        Task {
            if await action() {
                stage = .done
                try? await Task.sleep(for: .seconds(1.1))
                finished()
            } else {
                stage = .idle
                isArmed = false
                settle(0)
                failures += 1
            }
        }
    }
}
