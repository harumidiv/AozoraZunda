import SwiftUI

extension Font {
    /// ひと昔前のゲーム風のドット文字（DotGothic16）
    static func pixel(_ size: CGFloat) -> Font {
        .custom("DotGothic16-Regular", size: size)
    }
}

struct DialogueHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// ストーリーのイベント中に、セリフ・選択肢・暗転などを画面に重ねて出す
struct StoryOverlay: View {
    let runner: StoryRunner

    var body: some View {
        ZStack {
            if runner.isBlackedOut {
                Color.black
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
            if let screen = runner.screen {
                content(for: screen)
                    .id(screen.id)
            }
        }
        .overlay(alignment: .topTrailing) {
            if let screen = runner.screen, !runner.history.isEmpty {
                switch screen.kind {
                case .line, .narration, .choice, .passage, .handwriting:
                    HStack(spacing: 12) {
                        Button { runner.fastForward = false; runner.readingLog = true } label: {
                            Label("履歴", systemImage: "text.justify")
                        }
                        if screen.canAdvance {
                            Button { runner.fastForward.toggle() } label: {
                                Label(runner.fastForward ? "停止" : "早送り", systemImage: runner.fastForward ? "pause.fill" : "forward.fill")
                            }
                        }
                    }
                    .font(.pixel(14))
                    .foregroundStyle(.white)
                    .padding(12)
                    .background(RetroWindowBackground())
                    .padding(.horizontal, 12)
                    .padding(.top, 6)
                default: EmptyView()
                }
            }
        }
        .environment(\.storyFastForward, runner.fastForward)
        .task(id: runner.fastForward ? runner.screen?.id : nil) {
            guard runner.fastForward, let current = runner.screen, current.canAdvance else { return }
            do { try await Task.sleep(for: .milliseconds(650)) } catch { return }
            if runner.screen?.id == current.id, runner.fastForward, !runner.readingLog { runner.proceed() }
        }
        .sheet(isPresented: Bindable(runner).readingLog) {
            NavigationStack {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        ForEach(runner.history) { line in
                            VStack(alignment: .leading, spacing: 5) {
                                if !line.speaker.isEmpty { Text(line.speaker).font(.pixel(14)).foregroundStyle(ShelfPalette.highlight) }
                                Text(line.text).font(.pixel(16)).lineSpacing(4)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }.padding()
                }
                .defaultScrollAnchor(.bottom)
                .navigationTitle("会話の履歴")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("もどる") { runner.readingLog = false } }
            }.preferredColorScheme(.dark)
        }
        .allowsHitTesting(runner.isRunning)
    }

    @ViewBuilder
    private func content(for screen: StoryScreen) -> some View {
        switch screen.kind {
        case .line(let speaker, let text, let mood):
            MessageBox(speaker: speaker, text: text, choices: [], mood: mood) { runner.proceed(choosing: $0) }
        case .choice(let speaker, let text, let choices):
            MessageBox(speaker: speaker, text: text, choices: choices) { runner.proceed(choosing: $0) }
        case .narration(let text):
            NarrationView(text: text) { runner.proceed() }
        case .chapterTitle(let title, let subtitle, let keyArt):
            ChapterTitleView(title: title, subtitle: subtitle, keyArt: keyArt) { runner.proceed() }
        case .itemGet(let item):
            ItemGetView(item: item) { runner.proceed() }
        case .pictureBook(let book):
            PictureBookView(book: book) { runner.proceed() }
        case .passage(let text, let options):
            PassageView(source: runner.passageSource, text: text, options: options) { runner.proceed(choosing: $0) }
        case .handwriting(let notes):
            HandwritingView(notes: notes) { runner.proceed() }
        }
    }
}

/// 1文字ずつ文字を出す。タップで全文を出し、もう一度タップで次へ進む
private struct FastForwardKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    var storyFastForward: Bool {
        get { self[FastForwardKey.self] }
        set { self[FastForwardKey.self] = newValue }
    }
}

private extension StoryScreen {
    var canAdvance: Bool {
        switch kind {
        case .line, .narration: true
        default: false
        }
    }
}

private struct TypewriterText: View {
    @Environment(\.storyFastForward) private var fastForward
    let text: String
    @Binding var shown: Int
    /// 文字が流れるときに鳴らす音（話し手ごとに高さが違う）
    var voice: TextBlipPlayer.Voice?

    var body: some View {
        // 出ていない部分も透明で描いておき、ウインドウの大きさが途中で変わらないようにする
        let characters = Array(text)
        let visible = String(characters.prefix(shown))
        let hidden = String(characters.dropFirst(shown))
        Text("\(Text(visible))\(Text(hidden).foregroundStyle(.clear))")
            .onChange(of: fastForward) { _, on in
                if on { shown = characters.count }
            }
            .task(id: text) {
                if fastForward { shown = characters.count; return }
                shown = 0
                while shown < characters.count {
                    try? await Task.sleep(for: .milliseconds(38))
                    if Task.isCancelled || shown >= characters.count { return }
                    shown += 1
                    // 1文字おきに鳴らす。句読点や空白では鳴らさず、間ができるようにする
                    if let voice, shown % 2 == 1, Self.makesSound(characters[shown - 1]) {
                        TextBlipPlayer.shared.play(voice)
                    }
                }
            }
    }

    private static func makesSound(_ character: Character) -> Bool {
        !character.isWhitespace && !"、。…！？「」『』（）・ー〜!?,.".contains(character)
    }
}

/// 名札つきのメッセージウインドウ。選択肢があれば文字を出し終えてから並べる
private struct MessageBox: View {
    let speaker: StorySpeaker
    let text: String
    let choices: [String]
    var mood: PortraitMood = .normal
    let proceed: (Int) -> Void

    @State private var shown = 0
    /// 文字送りの連打で選択肢まで押してしまうのを防ぐ。
    @State private var choicesReady = false
    private var isFinished: Bool { shown >= text.count }

    var body: some View {
        ZStack(alignment: .bottom) {
            // ウインドウの外をタップしても読み進められるようにする
            Color.black.opacity(0.001)
                .ignoresSafeArea()
                .onTapGesture(perform: tap)

            VStack(alignment: .leading, spacing: 12) {
                TypewriterText(text: text, shown: $shown, voice: speaker.blipVoice)
                    .frame(maxWidth: .infinity, minHeight: 66, alignment: .topLeading)
                if !choices.isEmpty && isFinished {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(choices.enumerated()), id: \.offset) { index, title in
                            Button {
                                proceed(index)
                            } label: {
                                HStack(spacing: 6) {
                                    // ドット文字のフォントには ▶ がないので記号の画像を使う
                                    Image(systemName: "arrowtriangle.right.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(ShelfPalette.highlight)
                                    Text(title)
                                }
                                .padding(.vertical, 4)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(!choicesReady)
                        }
                    }
                    .task {
                        try? await Task.sleep(for: .milliseconds(450))
                        choicesReady = true
                    }
                }
            }
            .font(.pixel(17))
            .lineSpacing(6)
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 14)
            .background(RetroWindowBackground())
            .overlay(alignment: .bottomTrailing) {
                if isFinished && choices.isEmpty {
                    BlinkingCursor()
                        .padding(10)
                }
            }
            .overlay(alignment: .topTrailing) {
                Image(speaker.portrait(mood))
                    .resizable()
                    .interpolation(.none)
                    .frame(width: 96, height: 96)
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 2)
                    .offset(x: -12, y: -95)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .overlay(alignment: .topLeading) {
                Text(speaker.name)
                    .font(.pixel(13))
                    .foregroundStyle(speaker.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(RetroWindowBackground(cornerRadius: 3))
                    .offset(x: 10, y: -14)
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: tap)
            .padding(.horizontal, 12)
            .padding(.bottom, 20)
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(key: DialogueHeightKey.self, value: proxy.size.height + 96)
                }
            }
        }
    }

    private func tap() {
        if !isFinished {
            shown = text.count
        } else if choices.isEmpty {
            proceed(0)
        }
    }
}

/// 紺地に白の二重枠の、昔の RPG のようなウインドウ
struct RetroWindowBackground: View {
    var cornerRadius: CGFloat = 4

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(Color(red: 0.08, green: 0.10, blue: 0.26).opacity(0.94))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).inset(by: 1.5).stroke(.white, lineWidth: 3))
            .overlay(RoundedRectangle(cornerRadius: max(0, cornerRadius - 2)).inset(by: 4.5).stroke(Color(white: 0.55), lineWidth: 1))
    }
}

/// 読み進められることを示す ▼
private struct BlinkingCursor: View {
    @State private var isVisible = true

    var body: some View {
        Text("▼")
            .font(.pixel(12))
            .foregroundStyle(.white)
            .opacity(isVisible ? 1 : 0)
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(450))
                    isVisible.toggle()
                }
            }
    }
}

/// 黒い画面の真ん中に出す地の文
private struct NarrationView: View {
    let text: String
    let proceed: () -> Void
    @State private var shown = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TypewriterText(text: text, shown: $shown, voice: .narration)
                .font(.pixel(18))
                .lineSpacing(10)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(32)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if shown < text.count {
                shown = text.count
            } else {
                proceed()
            }
        }
    }
}

/// 「序章 字を見ると眠いのだ」のような章の見出し
private struct ChapterTitleView: View {
    let title: String
    let subtitle: String
    let keyArt: String?
    let proceed: () -> Void
    @State private var isShown = false
    @State private var isArtShown = false

    /// アセットにある場合だけキーアートを出す（まだ絵がない章は文字だけ）
    private var artImage: UIImage? {
        keyArt.flatMap { UIImage(named: $0) }
    }

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 28) {
                if let artImage {
                    // 横長の絵を、画面の幅（縦は画面の半分ほど）に収まる大きさで切らずに見せる
                    Image(uiImage: artImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: geometry.size.width - 24, maxHeight: geometry.size.height * 0.55)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .shadow(color: .black.opacity(0.6), radius: 16)
                        .scaleEffect(isArtShown ? 1 : 1.06)
                        .opacity(isArtShown ? 1 : 0)
                }
                VStack(spacing: 18) {
                    Text(title)
                        .font(.pixel(16))
                        .foregroundStyle(Color(white: 0.7))
                    Text(subtitle)
                        .font(.pixel(24))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 24)
                .opacity(isShown ? 1 : 0)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .background {
            ZStack {
                Color.black
                if let artImage {
                    // 余白には、ぼかした同じ絵を敷く。大きさは画面に合わせて切り取る
                    Color.clear
                        .overlay {
                            Image(uiImage: artImage)
                                .resizable()
                                .scaledToFill()
                                .blur(radius: 24)
                                .overlay(Color.black.opacity(0.55))
                        }
                        .clipped()
                        .opacity(isArtShown ? 1 : 0)
                }
            }
            .ignoresSafeArea()
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: proceed)
        .task {
            if artImage != nil {
                // 絵がふわっと浮かんでから、見出しが出る
                withAnimation(.easeOut(duration: 2.4)) { isArtShown = true }
                try? await Task.sleep(for: .seconds(1.0))
            }
            withAnimation(.easeIn(duration: 1.0)) { isShown = true }
        }
    }
}

/// 本の一節を、本のページの見た目で見せる。選択肢があれば【　】に入る言葉を選ぶ
private struct PassageView: View {
    let source: String
    let text: String
    let options: [String]
    let proceed: (Int) -> Void

    @State private var isShown = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    if !source.isEmpty {
                        Text(source)
                            .font(.pixel(12))
                            .foregroundStyle(Color(red: 0.55, green: 0.42, blue: 0.30))
                    }
                    highlightedText
                        .font(.pixel(17))
                        .lineSpacing(8)
                        .foregroundStyle(Color(red: 0.24, green: 0.15, blue: 0.10))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(red: 0.97, green: 0.93, blue: 0.82))
                        .overlay(RoundedRectangle(cornerRadius: 4).inset(by: 2).stroke(Color(red: 0.35, green: 0.23, blue: 0.15), lineWidth: 4))
                )
                .overlay(alignment: .bottomTrailing) {
                    if options.isEmpty {
                        Text("▼")
                            .font(.pixel(12))
                            .foregroundStyle(Color(red: 0.35, green: 0.23, blue: 0.15))
                            .padding(10)
                    }
                }

                if !options.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("【　】に入る言葉は？")
                            .font(.pixel(13))
                            .foregroundStyle(Color(white: 0.8))
                        ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                            Button {
                                proceed(index)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "arrowtriangle.right.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(ShelfPalette.highlight)
                                    Text(option)
                                        .font(.pixel(17))
                                        .foregroundStyle(.white)
                                }
                                .padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .background(RetroWindowBackground())
                }
            }
            .padding(.horizontal, 20)
            .opacity(isShown ? 1 : 0)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if options.isEmpty { proceed(0) }
        }
        .task {
            withAnimation(.easeOut(duration: 0.35)) { isShown = true }
        }
    }

    /// 虫食いの【　】だけ色を変えて目立たせる
    private var highlightedText: Text {
        var result = Text("")
        var rest = Substring(text)
        while let open = rest.firstIndex(of: "【"), let close = rest[open...].firstIndex(of: "】") {
            result = Text("\(result)\(Text(String(rest[..<open])))\(Text(String(rest[open...close])).foregroundStyle(Color(red: 0.75, green: 0.25, blue: 0.20)))")
            rest = rest[rest.index(after: close)...]
        }
        return Text("\(result)\(Text(String(rest)))")
    }
}

/// 本の余白に残された鉛筆の書き込み。罫線の入った紙に、少し傾けて書いたように見せる
private struct HandwritingView: View {
    let notes: [HandwrittenNote]
    let proceed: () -> Void
    @State private var shownCount = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                Text("── 余白の書き込み ──")
                    .font(.pixel(12))
                    .foregroundStyle(Color(red: 0.55, green: 0.42, blue: 0.30))
                    .frame(maxWidth: .infinity)
                ForEach(Array(notes.enumerated()), id: \.offset) { index, note in
                    Text(note.text)
                        .font(.pixel(16))
                        .lineSpacing(8)
                        .foregroundStyle(note.isOtherHand ? Color(red: 0.16, green: 0.24, blue: 0.52) : Color(red: 0.38, green: 0.38, blue: 0.44))
                        .rotationEffect(.degrees(note.isOtherHand ? 1.2 : -1.5))
                        .frame(maxWidth: .infinity, alignment: note.isOtherHand ? .trailing : .leading)
                        .opacity(index < shownCount ? 1 : 0)
                }
            }
            .padding(20)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 3).fill(Color(red: 0.98, green: 0.95, blue: 0.86))
                    // 罫線
                    VStack(spacing: 22) {
                        ForEach(0..<8, id: \.self) { _ in
                            Rectangle().fill(Color(red: 0.85, green: 0.80, blue: 0.68)).frame(height: 1)
                        }
                    }
                    .padding(.horizontal, 12)
                    .clipped()
                }
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .overlay(RoundedRectangle(cornerRadius: 3).inset(by: 2).stroke(Color(red: 0.35, green: 0.23, blue: 0.15), lineWidth: 3))
            )
            .padding(.horizontal, 24)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if shownCount < notes.count {
                shownCount = notes.count
            } else {
                proceed()
            }
        }
        .task {
            // 1行ずつ、浮かび上がるように見せる
            for index in notes.indices {
                try? await Task.sleep(for: .milliseconds(index == 0 ? 200 : 900))
                if Task.isCancelled { return }
                withAnimation(.easeIn(duration: 0.6)) { shownCount = index + 1 }
            }
        }
    }
}

/// 「◯◯を てにいれた！」
private struct ItemGetView: View {
    let item: StoryItem
    let proceed: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                Image(item.imageName)
                    .interpolation(.none)
                    .resizable()
                    .frame(width: 64, height: 64)
                Text("\(item.name) を てにいれた！")
                    .font(.pixel(18))
                    .foregroundStyle(ShelfPalette.highlight)
                Text(item.detail)
                    .font(.pixel(14))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
            }
            .padding(22)
            .frame(maxWidth: .infinity)
            .background(RetroWindowBackground())
            .padding(.horizontal, 28)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: proceed)
    }
}
