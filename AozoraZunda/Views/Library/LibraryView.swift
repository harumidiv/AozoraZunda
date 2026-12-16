import SwiftUI

/// ずんだもんの部屋。歩いて本棚や机を調べ、ドアから図書館へ出かける
struct LibraryView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(CatalogStore.self) private var catalog
    @Environment(StoryStore.self) private var story
    /// ドアから町へ出かける
    let goOutside: () -> Void
    /// 図書館へ直接行く（本棚がからっぽのときの案内から）
    let goToLibrary: () -> Void
    /// 夜まで待って、ストーリーの舞台の夜間図書室へ行く
    let goToNightLibrary: () -> Void
    let showJournal: () -> Void
    let followStory: () -> Void
    let endReplay: () -> Void

    @State private var path = NavigationPath()
    @State private var scene: RoomScene
    @State private var dialog: RoomDialog?
    @State private var tvAd = TVAdController()
    /// はじめて起動したときの、ずんだもんの説明に使う
    @State private var runner = StoryRunner()
    @AppStorage("room.hasSeenIntro") private var hasSeenIntro = false
    /// 町から帰ってきたか（夜間図書室から帰ってきた朝は false）
    private let startsAtDoor: Bool

    private static let bedLines = [
        "ふかふかのお布団なのだ。…でも、もう1ページだけ読むのだ",
        "ここで本を読んでいると、いつのまにか朝になっているのだ",
        "今日はたくさん歩いたのだ。おやすみなのだ…zzz",
        "まくらの下に読みかけの本をかくしているのは、ないしょなのだ",
    ]

    /// startsAtDoor: 町から帰ってきたときはドアの前から始める
    init(startsAtDoor: Bool = false, goOutside: @escaping () -> Void, goToLibrary: @escaping () -> Void, goToNightLibrary: @escaping () -> Void,
         showJournal: @escaping () -> Void, followStory: @escaping () -> Void, endReplay: @escaping () -> Void) {
        self.showJournal = showJournal
        self.followStory = followStory
        self.endReplay = endReplay
        self.goOutside = goOutside
        self.goToLibrary = goToLibrary
        self.goToNightLibrary = goToNightLibrary
        self.startsAtDoor = startsAtDoor
        _scene = State(initialValue: RoomScene(startsAtDoor: startsAtDoor))
    }

    /// 夜に頼まれたことがあれば、それを「いまやること」にする
    private var idleMessage: String {
        if let task = StoryDayTask.current(story) {
            return "\(task.townObjective)（下のドアから町へ）"
        } else if let task = StoryDayTask.ready(story) {
            return task.readyObjective
        }
        return "ずんだもんの部屋なのだ。行きたい場所をタップするか、押したまま指を動かすと歩くのだ。下のドアから町へ出かけられるのだ"
    }

    var body: some View {
        NavigationStack(path: $path) {
            WalkGameView(
                scene: scene,
                idleMessage: idleMessage,
                isInputEnabled: dialog == nil && !runner.isRunning,
                showsBanner: true
            ) { interactable in
                interact(with: interactable)
            }
            .overlay(alignment: .bottomLeading) {
                if dialog == nil && !runner.isRunning {
                    VStack(alignment: .leading, spacing: 8) {
                        if story.replay != nil {
                            StoryButton("本編にもどる", action: endReplay)
                        } else {
                            StoryButton("物語の手帳", action: showJournal)
                        }
                        if StoryDayTask.current(story) != nil {
                            StoryButton("おつかい先へ", action: followStory)
                        } else if StoryDayTask.ready(story) != nil {
                            StoryButton("夜まで待つ", action: goToNightLibrary)
                        }
                    }.padding(.leading, 18).padding(.bottom, 16)
                }
            }
            .overlay {
                if let dialog {
                    DialogOverlay(dialog: dialog) { self.dialog = nil }
                        .transition(.opacity)
                }
            }
            .overlay {
                StoryOverlay(runner: runner)
            }
            .animation(.easeOut(duration: 0.15), value: dialog == nil)
            .onAppear {
                // テレビの広告は先に読み込んでおく。見終わったらずんだもんがひとこと
                tvAd.onDismiss = {
                    dialog = RoomDialog(text: "ふむふむ…なかなかおもしろかったのだ", choices: [close])
                }
                tvAd.load()
                scene.isStoryTarget = { [story] interactable in
                    if StoryDayTask.current(story) != nil { return interactable == .door }
                    if StoryDayTask.ready(story) != nil { return interactable == .bed }
                    return false
                }
                scene.showKeepsakes(story.earned)
                if !hasSeenIntro {
                    hasSeenIntro = true
                    playIntro()
                } else if !startsAtDoor, let task = StoryDayTask.current(story) {
                    // 夜に頼まれたことを思い出して目をさます
                    dialog = RoomDialog(text: task.wakeUpLine, choices: [
                        GameChoice("おつかい先へ") { dialog = nil; followStory() }, close
                    ])
                } else {
                    offerStoryBookIfNeeded()
                }
            }
            .task(id: library.sortedBooks.map(\.id)) {
                // 調べる前から冊数が分かるよう、部屋の本棚に持っている本を並べる
                scene.showBooks(library.sortedBooks.map(\.book))
            }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationTitle("へや")
            .navigationDestination(for: MyShelfRoute.self) { _ in
                MyShelfView(goToLibrary: goToLibrary)
            }
            .navigationDestination(for: CatalogBook.self) { book in
                BookDetailView(book: book)
            }
            .navigationDestination(for: ReaderRoute.self) { route in
                ReaderView(book: route.book)
            }
        }
    }

    private func interact(with interactable: RoomInteractable) {
        switch interactable {
        case .shelf:
            path.append(MyShelfRoute())
        case .desk:
            dialog = deskDialog()
        case .bed:
            let readyLine = StoryDayTask.ready(story).map { _ in "用意はできたのだ。……夜になったら、図書室に持っていくのだ" }
            dialog = RoomDialog(
                text: readyLine ?? Self.bedLines.randomElement() ?? "",
                choices: [
                    GameChoice("夜まで まつ（ストーリー）") {
                        dialog = nil
                        goToNightLibrary()
                    },
                    close,
                ]
            )
        case .tv:
            dialog = tvDialog()
        case .door:
            goOutside()
        }
    }

    /// 章を終えた朝に、その章の本物の本を読んでみるかたずねる（章ごとに一度だけ）
    private static let storyBooks: [(cleared: StoryFlag, offered: StoryFlag, bookID: String, text: String)] = [
        (.chapter1Cleared, .chapter1ReadOffered, "001567", "……メロスの続きが気になって、あんまり眠れなかったのだ。本物の『走れメロス』、読んでみるのだ？"),
        (.chapter2Cleared, .chapter2ReadOffered, "000789", "……タマと読んだ『吾輩は猫である』、ほんとうはもっと長いのだ。本物、読んでみるのだ？"),
        (.chapter3Cleared, .chapter3ReadOffered, "000456", "……ジョバンニとカムパネルラ、あのあとどうなったのだ……。本物の『銀河鉄道の夜』、読んでみるのだ？"),
        (.chapter4Cleared, .chapter4ReadOffered, "043754", "……「わん、わん、ぐゎあ」。思い出し笑いが止まらないのだ。本物の『注文の多い料理店』、声に出して読んでみるのだ？"),
        (.epilogueCleared, .finaleReadOffered, "000637", "……今日はどれから読むのだ。まずは、はるに読んだ『手袋を買いに』を、もう一回読むのだ？"),
    ]

    private func offerStoryBookIfNeeded() {
        guard story.replay == nil, let offer = Self.storyBooks.first(where: { story.has($0.cleared) && !story.has($0.offered) }) else { return }
        story.set(offer.offered)
        dialog = RoomDialog(
            text: offer.text,
            choices: [
                GameChoice("よむ") {
                    dialog = nil
                    Task { await openStoryBook(id: offer.bookID) }
                },
                GameChoice("あとにする") { dialog = nil },
            ]
        )
    }

    private func openStoryBook(id: String) async {
        await catalog.loadIfNeeded()
        if let book = catalog.books.first(where: { $0.id == id }) {
            path.append(book)
        } else {
            dialog = RoomDialog(text: "本が見つからなかったのだ……。図書館の司書さんに聞いてみるのだ", choices: [close])
        }
    }

    /// はじめて起動したときに、このアプリでできることを、ずんだもんが話す。
    /// ポストに届いた図書カードを読む形で、町の図書館・部屋・町の人・夜の図書室のことを伝える
    private func playIntro() {
        runner.run { [runner, goToNightLibrary, goToLibrary] in
            await runner.say(.zunda, "ぽつ、ぽつ……。雨なのだ。あれ？　図書館の窓に、灯りがついてるのだ")
            await runner.say(.zunda, "こんな夜ふけに、だれが本を読んでいるのだ？", mood: .quiet)
            let choice = await runner.choose(.zunda, "どうするのだ？", [
                "夜の図書室へ行く（物語）", "昼の図書館で本を探す", "部屋を見てまわる"
            ])
            switch choice {
            case 0: goToNightLibrary()
            case 1: goToLibrary()
            default:
                await runner.say(.zunda, "行きたい場所をタップするか、押したまま指を動かすと歩くのだ。読んだ本は本棚、つづきは机。下のドアから町に出られるのだ")
                await runner.say(.zunda, "「物語の手帳」を開くと、いつでもあの夜に戻れるのだ")
            }
        }
    }

    /// 最後に開いた読みかけの本のつづきをすすめる。あそびかたも、ここでもう一度聞ける
    private func deskDialog() -> RoomDialog {
        let intro = GameChoice("あそびかたを聞く") {
            dialog = nil
            playIntro()
        }
        let reading = library.books
            .filter { $0.lastOpenedAt != nil && !MyShelfView.isFinished($0) }
            .max { ($0.lastOpenedAt ?? .distantPast) < ($1.lastOpenedAt ?? .distantPast) }
        guard let reading else {
            return RoomDialog(text: "読みかけの本はないのだ。本棚から読みたい本をえらぶのだ", choices: [intro, close])
        }
        let percent = Int((reading.progress * 100).rounded())
        return RoomDialog(
            text: "『\(reading.book.displayTitle)』を\(percent)%まで読んでいたのだ。つづきを読むのだ？",
            choices: [
                GameChoice("よむ") {
                    dialog = nil
                    path.append(ReaderRoute(book: reading.book))
                },
                intro,
                GameChoice("あとにする") { dialog = nil },
            ]
        )
    }

    /// テレビで流れている広告を見るか聞く。まだ読み込めていなければ何も映っていない
    private func tvDialog() -> RoomDialog {
        guard tvAd.isReady else {
            tvAd.load()
            return RoomDialog(text: "今は何も映っていないのだ…。あとでまた見てみるのだ", choices: [close])
        }
        return RoomDialog(
            text: "テレビで広告が流れているのだ。内容を見てみるのだ？",
            choices: [
                GameChoice("みる") {
                    dialog = nil
                    if !tvAd.present() {
                        dialog = RoomDialog(text: "あれ、映らなくなっちゃったのだ…", choices: [close])
                    }
                },
                GameChoice("やめておく") { dialog = nil },
            ]
        )
    }

    private var close: GameChoice {
        GameChoice("とじる") { dialog = nil }
    }
}

private struct MyShelfRoute: Hashable {}

/// 部屋で机やベッドを調べたときの、ずんだもんのひとこと
private struct RoomDialog {
    let text: String
    let choices: [GameChoice]
}

private struct DialogOverlay: View {
    let dialog: RoomDialog
    let close: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
                .onTapGesture(perform: close)
            VStack(alignment: .leading, spacing: 10) {
                Text(dialog.text)
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(dialog.choices.enumerated()), id: \.offset) { _, choice in
                        GameChoiceView(choice: choice)
                    }
                }
            }
            .gameWindowStyle()
            .speakerName("ずんだもん")
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }
}

/// 読書画面への遷移
struct ReaderRoute: Hashable {
    let book: CatalogBook
}
