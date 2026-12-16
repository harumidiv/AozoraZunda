import Foundation

enum StoryEpisode: Int, Identifiable, CaseIterable {
    case prologue, melos, cat, train, restaurant, shadow, finale
    var id: Int { rawValue }

    var label: String {
        switch self {
        case .prologue: "序章"
        case .finale: "終章"
        default: "第\(rawValue)章"
        }
    }

    var title: String {
        switch self {
        case .prologue: "字を見ると眠いのだ"
        case .melos: "続きが気になるのだ"
        case .cat: "書き込みは、その人の足あとなのだ"
        case .train: "手紙は届くのだ"
        case .restaurant: "声に出すと、もっと楽しいのだ"
        case .shadow: "消えた本"
        case .finale: "最後まで読むのだ"
        }
    }

    var cleared: StoryFlag {
        switch self {
        case .prologue: .prologueCleared
        case .melos: .chapter1Cleared
        case .cat: .chapter2Cleared
        case .train: .chapter3Cleared
        case .restaurant: .chapter4Cleared
        case .shadow: .chapter5Cleared
        case .finale: .epilogueCleared
        }
    }

    var opening: String {
        switch self {
        case .prologue: "keyart_prologue"
        case .finale: "keyart_finale"
        default: "keyart_chapter\(rawValue)"
        }
    }
    var artwork: String { "sprite_memory_\(rawValue)" }
    var keepsake: String { "keepsake_\(rawValue)" }
    var achievementID: String { "harumidiv.AozoraZunda.story.\(cleared.rawValue)" }

    var reward: String {
        switch self {
        case .prologue: "ポロンの星"
        case .melos: "タクの切符"
        case .cat: "タマの鈴"
        case .train: "銀河鉄道の絵"
        case .restaurant: "山猫軒の看板"
        case .shadow: "押し花のしおり"
        case .finale: "丸眼鏡と司書の名札"
        }
    }

    var memory: String {
        switch self {
        case .prologue: "絵本を閉じたら、まいごの子は星になった。はじめての読み聞かせは、ちょっとだけ楽しかったのだ。"
        case .melos: "タクと走った夕暮れ。ちゃんと間に合ったのに、もう一度、最初から読みたくなったのだ。"
        case .cat: "余白に残ったキヨさんの笑い声。タマがいなくなっても、ひざはしばらくあったかかったのだ。"
        case .train: "会ったことのない人に、サチの手紙が届いた夜。ぼくも、おフミさんに一行だけ書いたのだ。"
        case .restaurant: "タイチとジロと、三人で読んだ山猫軒。こわいところほど、声を合わせるとおかしかったのだ。"
        case .shadow: "窓ぎわの白い花は、はるのためだった。あの子の読みかけの本を、今度はぼくが読みたいのだ。"
        case .finale: "本は返ってきた。約束の感想も。今夜はぼくが、カウンターの向こうで誰かを待つ番なのだ。"
        }
    }

    var teaser: String {
        switch self {
        case .prologue: "雨音にまじって、汽笛が鳴った。机の下に落ちていたのは、もう走っていない汽車の切符だった。"
        case .melos: "「そこ、笑うところよ」\n誰もいない閲覧机で、ちりん、と鈴が鳴った。"
        case .cat: "おフミさんは貸出カードの束をめくった。二月三日。返却日の欄に、今夜も日付を押せなかった。"
        case .train: "廊下で二人分の足音が止まった。\n「にいちゃん。ぼくの声、まだ聞こえる？」"
        case .restaurant: "閉館のあと、おフミさんは一冊ぶんの隙間に指を入れた。向こう側から、冷たい雪がひとつぶ。"
        case .shadow: "「返しにきたら、感想を聞かせてね」\nあの日の約束を覚えているのは、ひとりだけではなかった。"
        case .finale: "雨はやんだ。新しい司書の、最初の夜が始まる。"
        }
    }

    var next: Self? { Self(rawValue: rawValue + 1) }

    static func current(_ story: StoryStore) -> Self? {
        allCases.first { !story.has($0.cleared) }
    }

    func objective(_ story: StoryStore) -> String {
        if let task = StoryDayTask.current(story) { return task.townObjective }
        if let task = StoryDayTask.ready(story) { return task.readyObjective }
        return switch self {
        case .prologue: PrologueEvents.objective(story)
        case .melos: Chapter1Events.objective(story)
        case .cat: Chapter2Events.objective(story)
        case .train: Chapter3Events.objective(story)
        case .restaurant: Chapter4Events.objective(story)
        case .shadow: Chapter5Events.objective(story)
        case .finale: FinaleEvents.objective(story)
        }
    }
}
