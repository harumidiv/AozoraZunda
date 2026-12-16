import Observation
import SwiftUI

enum PortraitMood: String {
    case normal, smile, quiet
}

/// 会話の話し手
enum StorySpeaker {
    case zunda
    case fumi
    /// 名乗る前のおフミさんなど、まだ名前の分からない相手
    case unknown
    case child
    case taku
    case melos
    case selinuntius
    case tama
    case mikeko
    case sachi
    case author
    case giovanni
    case campanella
    case conductor
    case birdCatcher
    case lighthouseKeeper
    /// 第4章の、食いしん坊の兄弟（兄・弟）
    case taichi
    case jiro
    /// 山猫軒の扉の向こうの声（山猫の子分）
    case wildcat
    /// 終章の少女の幽霊
    case haru
    case foxMother
    case foxChild
    case hatter
    /// エピローグの、つぎのお客さん
    case newcomer
    /// 昼の町の人
    case townsperson(Townsperson)
    /// 夜間図書室を歩き回っている幽霊
    case wanderer(NightWanderer)

    func portrait(_ mood: PortraitMood) -> String {
        let face: String = switch self {
        case .zunda: "zunda"
        case .fumi: "fumi"
        case .unknown: "unknown"
        case .child: "child"
        case .taku: "taku"
        case .melos: "melos"
        case .selinuntius: "selinuntius"
        case .tama: "tama"
        case .mikeko: "mikeko"
        case .sachi: "sachi"
        case .author: "author"
        case .giovanni: "giovanni"
        case .campanella: "campanella"
        case .conductor: "conductor"
        case .birdCatcher: "birdCatcher"
        case .lighthouseKeeper: "keeper"
        case .taichi: "taichi"
        case .jiro: "jiro"
        case .wildcat: "wildcat"
        case .haru: "haru"
        case .foxMother: "foxMother"
        case .foxChild: "foxChild"
        case .hatter: "hatter"
        case .newcomer: "newcomer"
        case .townsperson(let person): person.rawValue
        case .wanderer(let ghost): ghost.rawValue
        }
        let expression: PortraitMood = switch (self, mood) {
        case (.zunda, _), (.fumi, _), (.haru, _), (.child, _), (.taku, _), (.sachi, _), (.jiro, _): mood
        case (.melos, .quiet), (.tama, .smile), (.mikeko, .smile), (.taichi, .smile), (.newcomer, .smile): mood
        default: .normal
        }
        return "sprite_face_\(face)_\(expression.rawValue)"
    }

    var name: String {
        switch self {
        case .zunda: "ずんだもん"
        case .fumi: "おフミさん"
        case .unknown: "？？？"
        case .child: "まいごの子"
        case .taku: "タク"
        case .melos: "メロス"
        case .selinuntius: "セリヌンティウス"
        case .tama: "タマ"
        case .mikeko: "三毛子"
        case .sachi: "サチ"
        case .author: "作者"
        case .giovanni: "ジョバンニ"
        case .campanella: "カムパネルラ"
        case .conductor: "車掌"
        case .birdCatcher: "鳥捕り"
        case .lighthouseKeeper: "燈台看守"
        case .taichi: "タイチ"
        case .jiro: "ジロ"
        case .wildcat: "扉の向こうの声"
        case .haru: "はる"
        case .foxMother: "母さん狐"
        case .foxChild: "子狐"
        case .hatter: "帽子屋さん"
        case .newcomer: "あたらしいお客さん"
        case .townsperson(let person): person.name
        case .wanderer(let wanderer): wanderer.name
        }
    }

    /// 名札の文字色
    var color: Color {
        switch self {
        case .zunda: Color(red: 0.62, green: 0.88, blue: 0.45)
        case .fumi: Color(red: 0.78, green: 0.70, blue: 0.95)
        case .unknown: Color(white: 0.8)
        case .child: Color(red: 0.98, green: 0.84, blue: 0.45)
        case .taku: Color(red: 0.62, green: 0.80, blue: 1.0)
        case .melos: Color(red: 1.0, green: 0.62, blue: 0.50)
        case .selinuntius: Color(red: 0.85, green: 0.78, blue: 0.62)
        case .tama: Color(red: 0.98, green: 0.78, blue: 0.55)
        case .mikeko: Color(red: 1.0, green: 0.66, blue: 0.70)
        case .sachi: Color(red: 0.70, green: 0.78, blue: 1.0)
        case .author: Color(red: 0.80, green: 0.80, blue: 0.86)
        case .giovanni, .campanella: Color(red: 0.62, green: 0.86, blue: 0.95)
        case .conductor, .birdCatcher, .lighthouseKeeper: Color(red: 0.90, green: 0.80, blue: 0.55)
        case .taichi: Color(red: 0.70, green: 0.88, blue: 0.55)
        case .jiro: Color(red: 0.62, green: 0.78, blue: 1.0)
        case .wildcat: Color(red: 0.55, green: 0.80, blue: 1.0)
        case .haru: Color(red: 1.0, green: 0.72, blue: 0.78)
        case .foxMother, .foxChild: Color(red: 0.85, green: 0.88, blue: 0.95)
        case .hatter: Color(red: 0.90, green: 0.80, blue: 0.55)
        case .newcomer: Color(red: 0.98, green: 0.84, blue: 0.45)
        case .townsperson(.baker): Color(red: 1.0, green: 0.70, blue: 0.55)
        case .townsperson(.boy): Color(red: 0.98, green: 0.84, blue: 0.45)
        case .townsperson(.grandpa): Color(red: 0.85, green: 0.78, blue: 0.62)
        case .townsperson(.student): Color(red: 0.70, green: 0.78, blue: 1.0)
        case .wanderer: Color(red: 0.75, green: 0.88, blue: 1.0)
        }
    }
}

/// 本に残された書き込みの1行
struct HandwrittenNote {
    let text: String
    /// 別の人の字（おフミさんの字など）。インクの色を変えて見せる
    var isOtherHand = false
}

/// 絵本の1ページ
struct PictureBookPage {
    /// さし絵のアセット名（なければ文字だけのページ）
    var imageName: String?
    var text: String
}

struct PictureBook {
    let title: String
    let pages: [PictureBookPage]
}

/// イベント中に画面に出しているもの
struct StoryScreen: Identifiable {
    enum Kind {
        /// 話し手つきのセリフ
        case line(StorySpeaker, String, PortraitMood)
        /// セリフのあとに選択肢を出す
        case choice(StorySpeaker, String, [String])
        /// 黒い画面に出す地の文
        case narration(String)
        /// 章の始まり・終わりの見出し。キーアートのアセット名があれば、見出しと一緒にふわっと出す
        case chapterTitle(String, String, keyArt: String?)
        /// もちものを手に入れた
        case itemGet(StoryItem)
        /// 絵本を読み聞かせる
        case pictureBook(PictureBook)
        /// 本の一節を本のページの見た目で出す。選択肢があれば虫食いの言葉を選ぶ
        case passage(String, [String])
        /// 本の余白の書き込み
        case handwriting([HandwrittenNote])
    }

    let id = UUID()
    let kind: Kind
}

/// 会話や演出を順番に進める。イベントは async 関数として書き、
/// `await runner.say(...)` のようにプレイヤーがタップして読み進めるまで待つ
@Observable
final class StoryRunner {
    private(set) var screen: StoryScreen?
    private(set) var isRunning = false
    /// 画面全体を暗転させる
    private(set) var isBlackedOut = false
    /// 本の一節を見せるときに添える出典（「『走れメロス』太宰治」など）
    var passageSource = ""
    /// 物語の大事な場面で、マップの曲のかわりに流す曲（nil ならマップの曲）
    var music: StoryMusic?
    struct LogLine: Identifiable {
        let id = UUID()
        let speaker: String
        let text: String
    }

    private(set) var history: [LogLine] = []
    var fastForward = false
    var readingLog = false

    private func record(_ speaker: String, _ text: String) {
        history.append(LogLine(speaker: speaker, text: text))
        if history.count > 250 { history.removeFirst() }
    }

    private var continuation: CheckedContinuation<Int, Never>?

    /// イベントを始める。ほかのイベント中なら何もしない
    func run(_ script: @escaping () async -> Void) {
        guard !isRunning else { return }
        isRunning = true
        Task {
            await script()
            screen = nil
            fastForward = false
            isRunning = false
        }
    }

    func say(_ speaker: StorySpeaker, _ text: String, mood: PortraitMood = .normal) async {
        _ = await present(.line(speaker, text, mood))
    }

    /// 選択肢を出し、選ばれた番号を返す
    func choose(_ speaker: StorySpeaker, _ text: String, _ options: [String]) async -> Int {
        let index = await present(.choice(speaker, text, options))
        if options.indices.contains(index) { record("選択", options[index]) }
        return index
    }

    func narrate(_ text: String) async {
        _ = await present(.narration(text))
    }

    /// 章の見出しを出す。`keyArt` にアセット名を渡すと、その絵がアセットにあれば一緒に出す
    func chapterTitle(_ title: String, _ subtitle: String, keyArt: String? = nil) async {
        _ = await present(.chapterTitle(title, subtitle, keyArt: keyArt))
    }

    func showItemGet(_ item: StoryItem) async {
        _ = await present(.itemGet(item))
    }

    func readPictureBook(_ book: PictureBook) async {
        _ = await present(.pictureBook(book))
    }

    /// 本の一節を見せる
    func quote(_ text: String) async {
        _ = await present(.passage(text, []))
    }

    /// 本の余白の書き込みを見せる
    func showHandwriting(_ notes: [HandwrittenNote]) async {
        _ = await present(.handwriting(notes))
    }

    /// 虫食いの一節を見せ、選んだ言葉の番号を返す
    func fillInBlank(_ text: String, _ options: [String]) async -> Int {
        await present(.passage(text, options))
    }

    /// 画面を暗転させる・明るくする
    func blackOut(_ isOn: Bool, duration: TimeInterval = 0.6) async {
        screen = nil
        withAnimation(.easeInOut(duration: duration)) {
            isBlackedOut = isOn
        }
        await wait(duration)
    }

    /// 最初から暗転した状態にしておく（画面を開いた直後にイベントを始めるとき）
    func setBlackedOut(_ isOn: Bool) {
        isBlackedOut = isOn
    }

    func wait(_ seconds: TimeInterval) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    /// 画面に出しているものを閉じて、イベントの続きに進む
    func proceed(choosing index: Int = 0) {
        let continuation = continuation
        self.continuation = nil
        continuation?.resume(returning: index)
    }

    private func present(_ kind: StoryScreen.Kind) async -> Int {
        switch kind {
        case .line(let speaker, let text, _): record(speaker.name, text)
        case .narration(let text): record("", text)
        case .choice(let speaker, let text, _):
            fastForward = false
            record(speaker.name, text)
        case .passage(let text, _):
            fastForward = false
            record(passageSource, text)
        case .handwriting(let notes):
            fastForward = false
            for note in notes { record("手書きのメモ", note.text) }
        default: fastForward = false
        }
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            screen = StoryScreen(kind: kind)
        }
    }
}
