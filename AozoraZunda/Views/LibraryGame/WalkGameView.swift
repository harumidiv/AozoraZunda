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
            touchLayer
                .ignoresSafeArea()
                .allowsHitTesting(isInputEnabled)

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

    /// タップした場所へ歩く。指を置いたまま動かすと、指の位置を追いかける
    private var touchLayer: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        scene.touchPoint = value.location
                    }
                    .onEnded { _ in
                        scene.touchPoint = nil
                    }
            )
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
