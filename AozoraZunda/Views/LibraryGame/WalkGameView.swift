import SpriteKit
import SwiftUI

/// キャラクターを歩かせて、調べられるものの前で「しらべる」ボタンを押す画面。図書館と部屋で使う
struct WalkGameView<Interactable: WalkInteractable>: View {
    /// 画面を作り直しても歩いた位置が戻らないよう、シーンは呼び出し元が持っておく
    let scene: WalkScene<Interactable>
    /// 何も調べられない場所にいるときのメッセージ
    let idleMessage: String
    /// false の間は移動・調べる操作を受け付けない（会話ウインドウを開いているときなど）
    var isInputEnabled = true
    /// 画面の上端にバナー広告を出す（歩く操作や「しらべる」ボタンから離れた位置）
    var showsBanner = false
    let onInteract: (Interactable) -> Void

    @State private var focus: Interactable?
    @State private var pressedKeys: Set<KeyEquivalent> = []
    @FocusState private var hasKeyboardFocus: Bool

    var body: some View {
        ZStack {
            SpriteView(scene: scene, preferredFramesPerSecond: 60)
                .ignoresSafeArea()
                .background {
                    // マップの下端がホームインジケーターなどに隠れないよう、隠れる高さをシーンに伝える
                    GeometryReader { geometry in
                        Color.clear.onChange(of: geometry.safeAreaInsets.bottom, initial: true) { _, inset in
                            scene.bottomInset = inset
                        }
                    }
                }

            // SpriteView と同じ範囲に重ねて、タップ位置をそのままシーンのビュー座標として渡す
            WalkTouchLayer(scene: scene, isInputEnabled: isInputEnabled)
                .ignoresSafeArea()

            VStack {
                MessageWindow(text: focus?.prompt ?? idleMessage)
                    .opacity(isInputEnabled ? 1 : 0)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .allowsHitTesting(false)
                Spacer()
                HStack {
                    Spacer()
                    ActionButton(title: focus?.actionTitle ?? "しらべる", isEnabled: focus != nil) {
                        if let focus { interact(with: focus) }
                    }
                    .opacity(isInputEnabled ? 1 : 0)
                    .allowsHitTesting(isInputEnabled)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if showsBanner {
                BannerAdView()
                    .background(Color(red: 0.17, green: 0.12, blue: 0.10))
            }
        }
        .focusable()
        .focused($hasKeyboardFocus)
        .focusEffectDisabled()
        .onKeyPress(phases: [.down, .up]) { press in
            handleKey(press)
        }
        .onAppear {
            scene.onFocusChange = { newFocus in
                focus = newFocus
                // 出入口は入っただけで移動する
                if let newFocus, newFocus.triggersOnEnter {
                    interact(with: newFocus)
                }
            }
            scene.isPaused = false
        }
        .task {
            // 表示直後だとフォーカスが当たらないことがあるので少し待ってからキーボード入力を受け付ける
            try? await Task.sleep(for: .milliseconds(300))
            hasKeyboardFocus = true
        }
        .onDisappear {
            // 別画面に移ったときに歩き続けないよう入力をリセットする
            pressedKeys = []
            scene.moveInput = .zero
            scene.stopWalking()
            scene.isPaused = true
        }
        .onChange(of: isInputEnabled, initial: true) { _, isEnabled in
            if !isEnabled {
                pressedKeys = []
                scene.moveInput = .zero
                scene.stopWalking()
            }
            scene.hidesBubble = !isEnabled
        }
    }

    private func interact(with interactable: Interactable) {
        scene.moveInput = .zero
        scene.stopWalking()
        onInteract(interactable)
    }

    /// ハードウェアキーボード（iPad・Mac・シミュレータ）でも操作できるようにする
    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        guard isInputEnabled else {
            pressedKeys = []
            scene.moveInput = .zero
            return .ignored
        }
        let arrows: [KeyEquivalent] = [.upArrow, .downArrow, .leftArrow, .rightArrow]
        if arrows.contains(press.key) {
            if press.phase == .up {
                pressedKeys.remove(press.key)
            } else {
                pressedKeys.insert(press.key)
            }
            var vector = CGVector.zero
            if pressedKeys.contains(.upArrow) { vector.dy += 1 }
            if pressedKeys.contains(.downArrow) { vector.dy -= 1 }
            if pressedKeys.contains(.leftArrow) { vector.dx -= 1 }
            if pressedKeys.contains(.rightArrow) { vector.dx += 1 }
            scene.moveInput = vector
            return .handled
        }
        if press.phase == .down, press.key == .space || press.key == .return, let focus {
            interact(with: focus)
            return .handled
        }
        return .ignored
    }
}

/// 指での移動操作。タップするとその場所まで歩き、押したまま動かすと、
/// 触れた場所を中心にした仮想スティックになって、倒した方向へ歩き続ける（離すと止まる）。
/// 指を動かすたびに画面全体を作り直さないよう、独立したビューにしている
private struct WalkTouchLayer<Interactable: WalkInteractable>: View {
    let scene: WalkScene<Interactable>
    let isInputEnabled: Bool

    private struct Stick {
        /// スティックの中心
        var base: CGPoint
        /// 中心からつまみまでのずれ（画面座標。y は下が正）
        var offset: CGSize = .zero
    }

    @State private var stick: Stick?
    /// 会話などで移動を止められたあと、指を離すまで操作を無視する
    @State private var isCancelled = false
    /// 指が触れているか。着信などでジェスチャーが中断されたときも false に戻る
    @GestureState private var isTouching = false

    /// これより大きく動かしたら、タップではなくスティック操作とみなす
    private let dragThreshold: CGFloat = 12
    /// つまみを倒せる幅
    private let radius: CGFloat = 44

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isTouching) { _, isTouching, _ in isTouching = true }
                    .onChanged(drag)
                    .onEnded { value in
                        // スティックにしなかった（ほとんど動かさなかった）ときだけタップとして扱う
                        if isInputEnabled, !isCancelled, stick == nil {
                            scene.walk(toViewPoint: value.location)
                        }
                        endTouch()
                    }
            )
            .overlay {
                if let stick {
                    stickImage(stick)
                }
            }
            .allowsHitTesting(isInputEnabled)
            .onChange(of: isTouching) { _, isTouching in
                if !isTouching { endTouch() }
            }
            .onChange(of: isInputEnabled) { _, isEnabled in
                if !isEnabled { cancelTouch() }
            }
    }

    private func drag(_ value: DragGesture.Value) {
        guard isInputEnabled, !isCancelled else { return }
        var current: Stick
        if let stick {
            // 出入口や会話でシーン側が移動を止めたら、指を離すまで歩き出さない
            guard scene.stickInput != nil else {
                cancelTouch()
                return
            }
            current = stick
        } else {
            guard hypot(value.translation.width, value.translation.height) > dragThreshold else { return }
            current = Stick(base: value.startLocation)
        }

        var offset = CGSize(width: value.location.x - current.base.x, height: value.location.y - current.base.y)
        let distance = hypot(offset.width, offset.height)
        if distance > radius {
            // 指が離れすぎたら中心を引き寄せて、反対向きにもすぐ切り替えられるようにする
            offset = CGSize(width: offset.width / distance * radius, height: offset.height / distance * radius)
            current.base = CGPoint(x: value.location.x - offset.width, y: value.location.y - offset.height)
        }
        current.offset = offset
        stick = current
        scene.moveStick(CGVector(dx: offset.width / radius, dy: -offset.height / radius))
    }

    private func endTouch() {
        stick = nil
        isCancelled = false
        scene.releaseStick()
    }

    private func cancelTouch() {
        stick = nil
        isCancelled = isTouching
        scene.releaseStick()
    }

    private func stickImage(_ stick: Stick) -> some View {
        ZStack {
            Circle()
                .fill(.black.opacity(0.2))
                .stroke(.white.opacity(0.5), lineWidth: 2)
                .frame(width: radius * 2, height: radius * 2)
            Circle()
                .fill(.white.opacity(0.6))
                .frame(width: 40, height: 40)
                .offset(stick.offset)
        }
        .position(stick.base)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// RPG 風のメッセージウインドウ
private struct MessageWindow: View {
    let text: String

    var body: some View {
        Text(text)
            .gameWindowStyle()
            .animation(.easeOut(duration: 0.15), value: text)
    }
}

/// 調べる・話すボタン
private struct ActionButton: View {
    let title: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(.headline, design: .rounded, weight: .bold))
                .foregroundStyle(Color(red: 0.24, green: 0.15, blue: 0.10))
                .frame(width: 96, height: 96)
                .background(Circle().fill(Color(red: 0.96, green: 0.92, blue: 0.81)))
                .overlay(Circle().inset(by: 2).stroke(Color(red: 0.35, green: 0.23, blue: 0.15), lineWidth: 4))
                .shadow(color: .black.opacity(0.3), radius: 0, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
        .scaleEffect(isEnabled ? 1 : 0.9)
        .animation(.spring(duration: 0.2), value: isEnabled)
        .accessibilityHint(isEnabled ? "" : "本棚か司書さんの前に立つと押せます")
    }
}
