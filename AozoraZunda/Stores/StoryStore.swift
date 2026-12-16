import Foundation
import Observation

/// ストーリーの進み具合を表す目印。立った目印はアプリを閉じても残る
enum StoryFlag: String, Codable, CaseIterable {
    // 序章「字を見ると眠いのだ」
    /// 雨の夜に図書室に迷い込み、おフミさんと出会った
    case prologueMetFumi
    /// 迷子の子に「あおい えほん」を読んでほしいと頼まれた
    case prologueChildAsked
    /// 絵本を読んであげて、迷子の子が成仏した
    case prologueChildPassed
    /// 床に落ちていたしおりを拾った
    case prologueFoundBookmark
    /// しおりを隅の棚に挟んだ（終章への伏線）
    case prologueBookmarkShelved
    /// 序章を最後まで遊んだ
    case prologueCleared

    // 第1章「続きが気になるのだ」（走れメロス）
    /// タクと出会った
    case chapter1Started
    /// タクに、なくしたしおりを探すよう頼まれた
    case chapter1AskedBookmark
    /// タクのしおり（切符）を見つけた
    case chapter1FoundBookmark
    /// 本の中で濁流を泳ぎ切った
    case chapter1RiverCrossed
    /// 峠の山賊を切り抜けた
    case chapter1BanditsPassed
    /// 倒れたメロスが泉の水で立ち上がった
    case chapter1MelosRevived
    /// フィロストラトスに止められても走り続けた
    case chapter1PhilostratusPassed
    /// 刑場に間に合い、結末を見届けた
    case chapter1ReachedEnd
    /// 第1章を最後まで遊んだ
    case chapter1Cleared
    /// 部屋で本物の『走れメロス』を読むかたずねた
    case chapter1ReadOffered

    // 第2章「書き込みは、その人の足あとなのだ」（吾輩は猫である）
    /// 猫の幽霊タマと出会った
    case chapter2Started
    /// キヨさんの書き込みだらけの文庫本を受け取った
    case chapter2GotBook
    /// 書き込み①: 杉垣のそば（若いころ。おフミさんの字もある）
    case chapter2NoteHedge
    /// 書き込み②: 書斎で昼寝する主人（お嫁に来たころ）
    case chapter2NoteStudy
    /// 書き込み③: 台所の雑煮（タマが来たころ）
    case chapter2NoteKitchen
    /// 書き込み④: 三毛子（年をとってから）
    case chapter2NoteMikeko
    /// 書き込み⑤: 茶の間の火鉢（最後の書き込み）
    case chapter2NoteBrazier
    /// タマに読み聞かせをして、タマが成仏した
    case chapter2TamaPassed
    /// 第2章を最後まで遊んだ
    case chapter2Cleared
    /// 部屋で本物の『吾輩は猫である』を読むかたずねた
    case chapter2ReadOffered

    // 第3章「手紙は届くのだ」（銀河鉄道の夜）
    /// 手紙を持った少女の幽霊サチと出会った
    case chapter3Started
    /// サチの出せなかった手紙をあずかった
    case chapter3GotLetter
    /// 一両目: 車掌に切符（手紙）を見せた
    case chapter3TicketShown
    /// 二両目: 鳥捕りから雁のお菓子をもらった
    case chapter3CandyEaten
    /// 三両目: 燈台看守から苹果をもらった
    case chapter3AppleTaken
    /// 終点で作者に手紙を渡した
    case chapter3LetterDelivered
    /// サチが成仏した
    case chapter3SachiPassed
    /// 第3章を最後まで遊んだ
    case chapter3Cleared
    /// 部屋で本物の『銀河鉄道の夜』を読むかたずねた
    case chapter3ReadOffered

    // 第4章「声に出すと、もっと楽しいのだ」（注文の多い料理店）
    /// 食いしん坊の兄弟の幽霊と出会った
    case chapter4Started
    /// 注文の札がかかった扉の鍵をあずかった
    case chapter4GotKey
    /// 本の中で、山猫軒から逃げ出した（3人の読み合わせを最後までやった）
    case chapter4Escaped
    /// 兄弟がそろって成仏した
    case chapter4BrothersPassed
    /// 第4章を最後まで遊んだ
    case chapter4Cleared
    /// 部屋で本物の『注文の多い料理店』を読むかたずねた
    case chapter4ReadOffered

    // 第5章「消えた本」
    /// 誰もいない夜の図書室に来た
    case chapter5Started
    /// すみの棚の、一冊ぶんの隙間に気づいた
    case chapter5FoundGap
    /// 貸出カードを見つけた（最後の名前は、子どもの丸い字）
    case chapter5ReadCard
    /// おフミさんに聞いて「……さあね」とはぐらかされた
    case chapter5AskedFumi
    /// 本をかかえた小さな影を見た
    case chapter5SawShadow
    /// 第5章を最後まで遊んだ（「この本、ずんだもんが読みたいのだ」）
    case chapter5Cleared

    // 終章「最後まで読むのだ」
    /// おフミさんから、はるとの約束の話を聞いた
    case finaleStarted
    /// 狐の母さんから白銅貨をもらった
    case finaleGotCoins
    /// 帽子屋で毛糸の手袋を買った
    case finaleGotMittens
    /// 本の中で、はるを見つけた
    case finaleFoundHaru
    /// ずんだもんが『手袋を買いに』を最後まで読んだ
    case finaleReadToEnd
    /// おフミさんとはるが、一緒に成仏した
    case finaleFumiPassed
    /// 終章を最後まで遊んだ
    case finaleCleared
    /// エピローグを見た（幽霊図鑑に、ずんだもんの読書感想メモが追加される）
    case epilogueCleared
    /// 部屋で本物の『手袋を買いに』を読むかたずねた
    case finaleReadOffered

    // MARK: 朝の町でのおつかい（夜に頼まれ、朝の現実世界で用意して、つぎの夜に持っていく）

    /// 第1章: やぶれた本では入れないので、昼の図書館で『走れメロス』を借りてくることになった
    case chapter1AskedForBook
    /// 第1章: 昼の図書館で『走れメロス』を借りた
    case chapter1BorrowedBook
    /// 第1章: 借りてきた本にタクの切符をはさんだ（本の中に入れるようになった）
    case chapter1BookReady
    /// 第2章: タマがなくした鈴を、昼の公園でさがすことになった
    case chapter2AskedForBell
    /// 第2章: ゲンさんから鈴をもらった
    case chapter2GotBell
    /// 第3章: サチの手紙に貼る切手を、昼の町でさがすことになった
    case chapter3AskedForStamp
    /// 第3章: ユイさんから切手をもらった
    case chapter3GotStamp
    /// 第4章: 腹ぺこの兄弟に、昼のパン屋でおそなえものを用意することになった
    case chapter4AskedForFood
    /// 第4章: ミツさんからあんパンをもらった
    case chapter4GotFood
    /// 第5章: ゲンさんから、むかしの「はる」のことを聞いた
    case chapter5HeardOfHaru
    /// 終章: 昼の図書館で『手袋を買いに』を借りてくることになった
    case finaleAskedForBook
    /// 終章: 昼の図書館で『手袋を買いに』を借りた
    case finaleBorrowedBook
    /// 終章: 借りてきた本を、すみの棚の隙間に入れた
    case finaleShelvedBook
}

/// ストーリーで手に入るもちもの
enum StoryItem: String, Codable, CaseIterable, Identifiable {
    case pictureBook
    case bookmark
    case tatteredBook
    case ticketBookmark
    case annotatedBook
    case unsentLetter
    case apple
    case orderKey
    case lendingCard
    case coins
    case mittens
    case tebukuroBook
    case melosBook
    case tamaBell
    case stamp
    case anpan

    var id: String { rawValue }

    var name: String {
        switch self {
        case .pictureBook: "あおい えほん"
        case .bookmark: "おしばなの しおり"
        case .tatteredBook: "ボロボロの文庫本"
        case .ticketBookmark: "タクの しおり"
        case .annotatedBook: "書き込みだらけの文庫本"
        case .unsentLetter: "出せなかった手紙"
        case .apple: "苹果"
        case .orderKey: "注文の札がかかった鍵"
        case .lendingCard: "古い貸出カード"
        case .coins: "二つの白銅貨"
        case .mittens: "毛糸の手袋"
        case .tebukuroBook: "『手袋を買いに』"
        case .melosBook: "『走れメロス』"
        case .tamaBell: "ちいさな鈴"
        case .stamp: "銀河の切手"
        case .anpan: "あんパン ふたつ"
        }
    }

    var detail: String {
        switch self {
        case .pictureBook: "『ほしのこ ポロン』。表紙に小さなお星さまが描いてある絵本"
        case .bookmark: "押し花の入った古いしおり。どの本のものかは分からない"
        case .tatteredBook: "タクの『走れメロス』。川のところから先のページが破れている"
        case .ticketBookmark: "電車の切符。タクがしおりにしていた"
        case .annotatedBook: "キヨさんの『吾輩は猫である』。ページのあちこちに鉛筆の書き込みがある"
        case .unsentLetter: "サチが『銀河鉄道の夜』の作者に書いた手紙。星空と汽車の切手が、まっすぐ貼ってある"
        case .apple: "燈台看守にもらった、黄金と紅の大きな苹果"
        case .orderKey: "兄弟の『注文の多い料理店』にはさまっていた鍵。「どなたもどうかお入りください」と書いた札がついている"
        case .lendingCard: "『手袋を買いに』の貸出カード。返却日の欄は空っぽで、最後の名前は子どもの丸い字で「はる」"
        case .coins: "狐の母さんにもらった白銅貨。カチ合せると、チンチンとよい音がする"
        case .mittens: "帽子屋さんで買った、子供用の毛糸の手袋。赤くて、あったかい"
        case .tebukuroBook: "昼の町の図書館で借りた『手袋を買いに』。すみの棚の、一冊ぶんの隙間に入る本"
        case .melosBook: "昼の町の図書館で借りた『走れメロス』。川のところから先のページも、ちゃんとある"
        case .tamaBell: "公園のベンチの下に落ちていた、古い猫の鈴。振ると、ちりんとやさしい音がする"
        case .stamp: "ユイさんにもらった、星空と汽車の絵の記念切手"
        case .anpan: "ミツさんのパン屋のあんパン。焼きたてで、まだあったかい"
        }
    }

    /// アセットの画像名
    var imageName: String {
        switch self {
        case .pictureBook: "sprite_item_picture_book"
        case .bookmark: "sprite_item_bookmark"
        case .tatteredBook: "sprite_item_tattered_book"
        case .ticketBookmark: "sprite_item_ticket_bookmark"
        case .annotatedBook: "sprite_item_annotated_book"
        case .unsentLetter: "sprite_item_letter"
        case .apple: "sprite_item_apple"
        case .orderKey: "sprite_item_order_key"
        case .lendingCard: "sprite_item_lending_card"
        case .coins: "sprite_item_coins"
        case .mittens: "sprite_item_mittens"
        case .tebukuroBook: "sprite_item_tebukuro_book"
        case .melosBook: "sprite_item_melos_book"
        case .tamaBell: "sprite_item_tama_bell"
        case .stamp: "sprite_item_stamp"
        case .anpan: "sprite_item_anpan"
        }
    }
}

/// ストーリーの進み具合ともちものを保存する
@Observable
final class StoryStore {
    private(set) var flags: Set<StoryFlag> = []
    private(set) var items: [StoryItem] = []
    /// ずんだもんが本に書いた書き込み（章の名前ごと）。クリア後の読書メモにも使う
    private(set) var memos: [String: String] = [:]

    // 読み返し用の進行はメモリだけに保持し、本編や読書記録には書き込まない。
    let replay: StoryEpisode?
    private(set) var earned: Set<StoryFlag> = []
    private(set) var starts: [String: Int] = [:]
    private(set) var finishes: [String: Int] = [:]
    private var started: Set<StoryFlag> = []
    private let defaults: UserDefaults
    private static let key = "story.progress"

    private struct Progress: Codable {
        var flags: Set<StoryFlag>
        var items: [StoryItem]
        /// あとから足したので、古い保存データにはない
        var memos: [String: String]?
        var earned: Set<StoryFlag>?
        var starts: [String: Int]?
        var finishes: [String: Int]?
        var started: Set<StoryFlag>?
    }

    init(defaults: UserDefaults = .standard) {
        replay = nil
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key),
           let progress = try? JSONDecoder().decode(Progress.self, from: data) {
            flags = progress.flags
            items = progress.items
            memos = progress.memos ?? [:]
            earned = progress.earned ?? Set(StoryEpisode.allCases.map(\.cleared)).intersection(flags)
            starts = progress.starts ?? [:]
            finishes = progress.finishes ?? [:]
            started = progress.started ?? []
        }
    }

    init(replaying episode: StoryEpisode, original: StoryStore) {
        defaults = original.defaults
        replay = episode
        earned = original.earned
        for earlier in StoryEpisode.allCases.prefix(episode.rawValue) {
            flags.insert(earlier.cleared)
        }
        if episode.rawValue > 0 {
            flags.formUnion([.prologueMetFumi, .prologueChildPassed, .prologueFoundBookmark, .prologueBookmarkShelved])
        }
        if episode.rawValue > 2 { flags.insert(.chapter2TamaPassed) }
        if episode.rawValue > 3 { flags.insert(.chapter3SachiPassed) }
        if episode.rawValue > 4 { flags.insert(.chapter4BrothersPassed) }
        if episode == .finale {
            flags.formUnion([.chapter5FoundGap, .chapter5ReadCard, .chapter5SawShadow, .chapter5HeardOfHaru])
            items = [.bookmark, .lendingCard]
            memos = original.memos
        }
    }

    func begin(_ episode: StoryEpisode) {
        guard replay == nil, started.insert(episode.cleared).inserted else { return }
        starts[episode.cleared.rawValue, default: 0] += 1
        save()
    }

    func has(_ flag: StoryFlag) -> Bool {
        flags.contains(flag)
    }

    func set(_ flag: StoryFlag) {
        guard flags.insert(flag).inserted else { return }
        if replay == nil, StoryEpisode.allCases.contains(where: { $0.cleared == flag }) {
            earned.insert(flag)
            finishes[flag.rawValue, default: 0] += 1
        }
        save()
    }

    func has(_ item: StoryItem) -> Bool {
        items.contains(item)
    }

    func give(_ item: StoryItem) {
        guard !items.contains(item) else { return }
        items.append(item)
        save()
    }

    func take(_ item: StoryItem) {
        items.removeAll { $0 == item }
        save()
    }

    func setMemo(_ memo: String, for chapter: String) {
        memos[chapter] = memo
        save()
    }

    /// 最初から遊び直す
    func reset() {
        started = []
        flags = []
        items = []
        memos = [:]
        save()
    }

    private func save() {
        guard replay == nil else { return }
        let progress = Progress(flags: flags, items: items, memos: memos, earned: earned,
                                starts: starts, finishes: finishes, started: started)
        if let data = try? JSONEncoder().encode(progress) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
