**Sill for iPhone and iPad on iOS 16 (2026-12-07, branch `feat/ios16-support` from main at 16a7d442, on the
`kyoji2/sill` fork).** Kevin's goal: an iPad Pro (1st generation, iPad6,3, iOS 16.7.16) installs and runs the
iOS client. Nothing on the Mac side or the wire changes.
- **What**: `IPHONEOS_DEPLOYMENT_TARGET` 17.0 to 16.0 (both configurations), `Package.swift` `.iOS(.v17)` to
  `.iOS(.v16)`, and every API newer than iOS 16.0 behind `#available`, through the helpers in
  `iOSClient/OSCompat.swift` (pbxproj AE90/FE90). iOS 17 and later call the same API they called before; only
  iOS 16 takes the other branch.
- **Package.swift**: the Xcode project links the package's `StreamProtocol` product, and with the package at
  `.iOS(.v17)` the 16.0 build fails in ContentView.swift: "compiling for iOS 16.0, but module 'StreamProtocol' has a
  minimum deployment target of iOS 17.0" (measured). `StreamProtocol` and `SillHostCore` use nothing newer than
  iOS 16 (the whole app compiled at 16.0 with them), so `.v16` is the only change; the macOS floor stays 14.
- **What changed, by API** (each fallback in OSCompat.swift unless named):

  | iOS 17+ API | Sites | On iOS 16 |
  |---|---|---|
  | `onChange(of:initial:_:)` | 64 | `onChangeCompat`: the old value kept in a `@State`, `initial` run in `onAppear`; same behaviour |
  | `AccessibilityNotification.{Announcement,ScreenChanged,LayoutChanged}.post()` | 14 | `UIAccessibility.post(notification:argument:)`; same words, same focus moves |
  | `sensoryFeedback(.warning / .selection)` | 2 | `UINotificationFeedbackGenerator.warning`, `UISelectionFeedbackGenerator`; same haptics |
  | `scrollIndicatorsFlash(onAppear:)`, `(trigger:)` | 4 | none: the indicators do not flash |
  | `scrollBounceBehavior(.basedOnSize)` (16.4) | 3 | none before 16.4: a column that fits bounces |
  | `contentMargins(_:_:for:)` | 1 | padding on the scroll view's content (Settings panel); the indicator sits at the view's edge |
  | `defaultScrollAnchor(.bottom)` (HostSettingsPanel `StartAnchor`) | 1 | rows start at the top, as rows that fit already do |
  | `scrollTargetLayout` + `scrollTargetBehavior(.viewAligned)` (the phone key strip) | 1 | the strip scrolls freely and does not snap to a whole key |
  | `coordinateSpace(.named(_:))` | 2 | `coordinateSpace(name:)`; same space |
  | `safeAreaPadding` (the harness's fake screen) | 1 | `padding`; harness only |
  | `withAnimation(_:completionCriteria:_:completion:)` | 1 | `withAnimation`, then the completion after the animation's known length (`withAnimationCompat`) |
  | `symbolEffect(.bounce)`, `contentTransition(.symbolEffect)`, `symbolEffectsRemoved` (TourOverlay) | 3 | a plain symbol: no bounce or replace in the tour's rows |
  | `phaseAnimator` (TourOverlay ring pulse and the Next nudge) | 2 | none: the ring does not grow, and a tap on the dim does not nudge Next (no brighten under Reduce Motion either) |
  | `UIHoverGestureRecognizer.zOffset` (16.1), `altitudeAngle` (16.4) | 2 | `isPencilHover`: both from 16.4, `zOffset` alone from 16.1, none before (no Pencil hovers there) |
  | `UITextInlinePredictionType` (InputOverlay's `inlinePredictionType`) | 1 | the property exists from iOS 17 only (computed, like the iOS 18 ones beside it) |

- **Not touched**: TLS, HEVC decode, the display layer, Bonjour, GameController; `Sources/`, `Tests/`, `Packaging/`.
  `.spring(duration:bounce:)` and `onGeometryChange` compile at 16.0 against the 27.2 SDK (the SDK back-deploys
  them; checked with `swiftc -target arm64-apple-ios16.0-simulator`), so they are left as they are.
- **On an iPad Pro 9.7-inch (A9X)**: `DataScannerViewController.isSupported` is false (it needs an A12), which
  `CodeScanner` already checks, so the camera card is not offered and the code is typed.
- **Docs**: the iOS floor changed in README.md, site/index.html, site/download.html and docs/DEVELOPMENT.md; LAYOUT.md
  names OSCompat. COMPATIBILITY.md names no iOS floor (it is about the wire, which did not change), so it is as it was.
- **Verified** (Xcode 27.2 on the VM `utm-m1max`; the Mac where the code was edited has only the Command Line Tools):
  `xcodebuild … IPHONEOS_DEPLOYMENT_TARGET=16.0` on a clean DerivedData: 0 errors; the same without the override
  (the project's own 16.0): 0 errors, the built binary says `minos 16.0`; a Release build for the device SDK,
  unsigned: 0 errors, arm64, `minos 16.0`. The warnings are not availability ones (`weak self` in
  StreamClient.swift:4596, untouched). `Tests/checks/run-all.sh` on the VM: 85 passed, 0 failed.
- **The iOS 16 branches, run**: a scratch copy with every `#available(iOS 17.0, *)` and `(iOS 16.4, *)` made `false`
  (so each helper takes its iOS 16 branch), built and run in the iPad Pro 13-inch (M5) simulator on iOS 27.2
  with `-SillSettings 1` and `-SillTourState fresh`: the Settings panel and the tour card drew, and the tour at 18 s
  looked the same as the normal build's. That runs the fallback code, not iOS 16 itself.
- **Real device**: the iPad (iPad6,3, iOS 16.7.16) is visible over USB to the Mac (`idevice_id`, `ideviceinfo`), and
  the Mac has one development signing identity. It stops there: the project's `DEVELOPMENT_TEAM` and bundle
  identifier (`me.saffer.sill`) are upstream's, the Mac has no Xcode, `devicectl` or provisioning profile, and
  Developer Mode on the iPad is unread. Kevin has to pick his team and a bundle identifier of his own in Xcode,
  and turn Developer Mode on, before it installs.
- **Not verified**: iOS 16 itself (no iOS 16 runtime anywhere here), the iPad at all, the Pencil paths below 16.4,
  VoiceOver and haptics on iOS 16.
