import SwiftUI
import UIKit

/// What iOS 16 lacks, the app's floor since the `feat/ios16-support` branch (`Scripts/steps.sh find ios16`).
/// Each helper calls the iOS 17 API itself where there is one, so iOS 17 and later run exactly what
/// they ran before, and does the nearest thing, or nothing, on iOS 16.

// MARK: onChange

extension View {
    /// `onChange(of:initial:_:)` (iOS 17) under iOS 16: the same two-value closure, the old value
    /// kept here, and `initial` run once as the view appears.
    func onChangeCompat<V: Equatable>(of value: V, initial: Bool = false,
                                      _ action: @escaping (_ old: V, _ new: V) -> Void) -> some View {
        modifier(OnChangeCompat(value: value, initial: initial, action: action))
    }
}

private struct OnChangeCompat<V: Equatable>: ViewModifier {
    let value: V
    let initial: Bool
    let action: (V, V) -> Void
    /// iOS 16 only: what `value` was before its last change.
    @State private var previous: V

    init(value: V, initial: Bool, action: @escaping (V, V) -> Void) {
        self.value = value
        self.initial = initial
        self.action = action
        _previous = State(initialValue: value)
    }

    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.onChange(of: value, initial: initial, action)
        } else {
            content
                .onChange(of: value) { new in
                    let old = previous
                    previous = new
                    action(old, new)
                }
                .onAppear { if initial { action(value, value) } }
        }
    }
}

// MARK: VoiceOver

/// VoiceOver's announcements and focus moves: `AccessibilityNotification` (iOS 17), else UIKit's.
enum AccessibilityPost {
    static func announce(_ words: String) {
        if #available(iOS 17.0, *) {
            AccessibilityNotification.Announcement(words).post()
        } else {
            UIAccessibility.post(notification: .announcement, argument: words)
        }
    }

    static func screenChanged() {
        if #available(iOS 17.0, *) {
            AccessibilityNotification.ScreenChanged().post()
        } else {
            UIAccessibility.post(notification: .screenChanged, argument: nil)
        }
    }

    static func layoutChanged() {
        if #available(iOS 17.0, *) {
            AccessibilityNotification.LayoutChanged().post()
        } else {
            UIAccessibility.post(notification: .layoutChanged, argument: nil)
        }
    }
}

// MARK: Haptics

/// The two haptics the app plays from a changing value (`sensoryFeedback`, iOS 17): the same two
/// feedbacks from UIKit's generators under iOS 16.
enum HapticKind {
    case warning, selection
}

extension View {
    func hapticCompat<T: Equatable>(_ kind: HapticKind, trigger: T) -> some View {
        modifier(HapticCompat(kind: kind, trigger: trigger))
    }
}

private struct HapticCompat<T: Equatable>: ViewModifier {
    let kind: HapticKind
    let trigger: T

    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            switch kind {
            case .warning: content.sensoryFeedback(.warning, trigger: trigger)
            case .selection: content.sensoryFeedback(.selection, trigger: trigger)
            }
        } else {
            content.onChange(of: trigger) { _ in
                switch kind {
                case .warning: UINotificationFeedbackGenerator().notificationOccurred(.warning)
                case .selection: UISelectionFeedbackGenerator().selectionChanged()
                }
            }
        }
    }
}

// MARK: Scroll views

extension View {
    /// `scrollIndicatorsFlash(onAppear:)` (iOS 17): none on iOS 16.
    @ViewBuilder func scrollIndicatorsFlashOnAppear() -> some View {
        if #available(iOS 17.0, *) { scrollIndicatorsFlash(onAppear: true) } else { self }
    }

    /// `scrollIndicatorsFlash(trigger:)` (iOS 17): none on iOS 16.
    @ViewBuilder func scrollIndicatorsFlashCompat<T: Equatable>(trigger: T) -> some View {
        if #available(iOS 17.0, *) { scrollIndicatorsFlash(trigger: trigger) } else { self }
    }

    /// `scrollBounceBehavior(.basedOnSize)` (iOS 16.4): a short column bounces on iOS 16.0 to 16.3.
    @ViewBuilder func scrollBounceBasedOnSize() -> some View {
        if #available(iOS 16.4, *) { scrollBounceBehavior(.basedOnSize) } else { self }
    }

    /// `contentMargins(_:_:for: .scrollContent)` (iOS 17) goes on the scroll view; on iOS 16 the same
    /// room goes inside it, as padding on the content (`paddingBeforeScrollMargins`), and the
    /// indicators sit at the view's edge, not inside the margin.
    @ViewBuilder func scrollContentMargins(_ edges: Edge.Set, _ insets: EdgeInsets) -> some View {
        if #available(iOS 17.0, *) { contentMargins(edges, insets, for: .scrollContent) } else { self }
    }

    /// The iOS 16 half of `scrollContentMargins`: put on the scroll view's content.
    @ViewBuilder func paddingBeforeScrollMargins(_ edges: Edge.Set, _ insets: EdgeInsets) -> some View {
        if #available(iOS 17.0, *) {
            self
        } else {
            padding(.top, edges.contains(.top) ? insets.top : 0)
                .padding(.leading, edges.contains(.leading) ? insets.leading : 0)
                .padding(.bottom, edges.contains(.bottom) ? insets.bottom : 0)
                .padding(.trailing, edges.contains(.trailing) ? insets.trailing : 0)
        }
    }

    /// `coordinateSpace(.named(_:))` (iOS 17) under its iOS 13 spelling on iOS 16.
    @ViewBuilder func coordinateSpaceCompat(named name: String) -> some View {
        if #available(iOS 17.0, *) { coordinateSpace(.named(name)) } else { coordinateSpace(name: name) }
    }
}

extension View {
    /// `safeAreaPadding(_:)` (iOS 17): plain padding on iOS 16, which the one place that asks, the
    /// harness's fake screen, draws the same.
    @ViewBuilder func safeAreaPaddingCompat(_ insets: EdgeInsets) -> some View {
        if #available(iOS 17.0, *) { safeAreaPadding(insets) } else { padding(insets) }
    }

    /// `scrollTargetLayout()` and `scrollTargetBehavior(.viewAligned)` (iOS 17), the two halves of a
    /// scroll view that settles on a whole item: on iOS 16 it settles wherever it is let go.
    @ViewBuilder func scrollTargetLayoutCompat() -> some View {
        if #available(iOS 17.0, *) { scrollTargetLayout() } else { self }
    }

    @ViewBuilder func scrollViewAlignedCompat() -> some View {
        if #available(iOS 17.0, *) { scrollTargetBehavior(.viewAligned) } else { self }
    }
}

// MARK: Animation

/// `withAnimation(_:completionCriteria:_:completion:)` (iOS 17) runs `completion` when the animation
/// is logically complete; on iOS 16 there is no such callback, so it runs after `seconds`, the
/// animation's own length as the caller knows it.
func withAnimationCompat(_ animation: Animation, seconds: TimeInterval, _ body: () -> Void,
                         completion: @escaping () -> Void) {
    if #available(iOS 17.0, *) {
        withAnimation(animation, body, completion: completion)
    } else {
        withAnimation(animation, body)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: completion)
    }
}

// MARK: Pencil

extension UIHoverGestureRecognizer {
    /// Whether this hover is a Pencil's: only a Pencil reports a height or a tilt (a pointer reads 0
    /// for both). `zOffset` came in iOS 16.1 and `altitudeAngle` in 16.4; before 16.1 no Pencil hovers.
    var isPencilHover: Bool {
        if #available(iOS 16.4, *) { return zOffset > 0 || altitudeAngle > 0 }
        if #available(iOS 16.1, *) { return zOffset > 0 }
        return false
    }
}
