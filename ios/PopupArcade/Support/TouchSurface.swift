import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

enum TouchPhase {
    case began
    case moved
    case ended
    case cancelled
}

struct TouchSurface: UIViewRepresentable {
    let onTouch: (TouchPhase, CGPoint) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isAccessibilityElement = false
        let recognizer = TouchRecognizer(target: nil, action: nil)
        recognizer.onTouch = onTouch
        view.addGestureRecognizer(recognizer)
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        for case let recognizer as TouchRecognizer in view.gestureRecognizers ?? [] {
            recognizer.onTouch = onTouch
        }
    }
}

final class TouchRecognizer: UIGestureRecognizer {
    var onTouch: ((TouchPhase, CGPoint) -> Void)?
    private var active: UITouch?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        for touch in touches {
            if active == nil {
                active = touch
                state = .began
                onTouch?(.began, touch.location(in: view))
            } else {
                ignore(touch, for: event)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let active, touches.contains(active) else { return }
        state = .changed
        onTouch?(.moved, active.location(in: view))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let touch = active, touches.contains(touch) else { return }
        active = nil
        onTouch?(.ended, touch.location(in: view))
        state = .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let touch = active, touches.contains(touch) else { return }
        active = nil
        onTouch?(.cancelled, touch.location(in: view))
        state = .cancelled
    }

    override func reset() {
        super.reset()
        active = nil
    }
}
