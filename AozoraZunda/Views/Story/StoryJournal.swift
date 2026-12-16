import SwiftUI

struct StoryButton: View {
    let text: String
    let action: () -> Void

    init(_ text: String, action: @escaping () -> Void) {
        self.text = text
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(text).font(.pixel(15)).foregroundStyle(.white)
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(RetroWindowBackground())
        }.buttonStyle(.plain)
    }
}

private struct MemoryPrint: View {
    let episode: StoryEpisode
    var body: some View {
        Image(episode.artwork)
            .resizable().interpolation(.none).scaledToFit()
            .accessibilityLabel(episode.memory)
            .overlay(Rectangle().strokeBorder(.white.opacity(0.3), lineWidth: 1))
    }
}

struct StoryAfterword: View {
    let episode: StoryEpisode
    let replaying: Bool
    let next: () -> Void
    let home: () -> Void

    var body: some View {
        ZStack {
            Color(red: 0.055, green: 0.065, blue: 0.15).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    Text("✦  \(episode.label)の思い出  ✦").foregroundStyle(ShelfPalette.highlight)
                    MemoryPrint(episode: episode)
                    Label {
                        Text(episode.reward)
                    } icon: {
                        Image("sprite_" + episode.keepsake).resizable().interpolation(.none)
                            .scaledToFit().frame(width: 44, height: 36)
                    }
                    Text(episode.memory).lineSpacing(6)
                    if let following = episode.next, !replaying {
                        Divider().overlay(.white.opacity(0.25))
                        Text("次回　\(following.label)　\(following.title)")
                            .foregroundStyle(ShelfPalette.highlight)
                        Text(episode.teaser).lineSpacing(6)
                        StoryButton("次の章へ進む", action: next)
                    }
                    StoryButton(replaying ? "本編にもどる" : "部屋にもどる", action: home)
                }
                .multilineTextAlignment(.center)
                .font(.pixel(17)).foregroundStyle(.white)
                .frame(maxWidth: 560).padding(22).frame(maxWidth: .infinity)
            }
        }
    }
}

struct StoryJournal: View {
    let story: StoryStore
    let select: (StoryEpisode?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var tab = 0
    @State private var selected: StoryEpisode?
    private var current: StoryEpisode? { StoryEpisode.current(story) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("手帳", selection: $tab) {
                        Text("章を選ぶ").tag(0)
                        Text("アルバム").tag(1)
                        Text("実績").tag(2)
                    }.pickerStyle(.segmented)
                    switch tab {
                    case 1: album
                    case 2: achievements
                    default: chapters
                    }
                }.padding().frame(maxWidth: 620)
            }
            .background(Color(red: 0.06, green: 0.08, blue: 0.17))
            .navigationTitle("物語の手帳")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("とじる") { dismiss() } }
            .navigationDestination(item: $selected) { episode in
                ScrollView {
                    VStack(spacing: 20) {
                        MemoryPrint(episode: episode)
                        Text(episode.reward).foregroundStyle(ShelfPalette.highlight)
                        Text(episode.memory).lineSpacing(7)
                        StoryButton("この章を遊び直す") { select(episode) }
                        Text("読み返し中の進行は本編に保存されません。").font(.pixel(13))
                    }.padding()
                }.navigationTitle(episode.label)
            }
        }
        .font(.pixel(16)).tint(ShelfPalette.highlight).preferredColorScheme(.dark)
    }

    @ViewBuilder private var chapters: some View {
        let count = StoryEpisode.allCases.filter { story.has($0.cleared) }.count
        ProgressView(value: Double(count), total: 7) {
            Text("本編　\(count) / 7 章クリア")
        }
        if let current {
            Image(current.opening).resizable().scaledToFit().accessibilityHidden(true)
            Text("\(current.label)　\(current.title)").foregroundStyle(ShelfPalette.highlight)
            if let last = StoryEpisode(rawValue: current.id - 1) {
                Text("これまでのお話").font(.pixel(14)).foregroundStyle(.secondary)
                Text(last.memory).lineSpacing(5)
            }
            Text("次にすること").font(.pixel(14)).foregroundStyle(.secondary)
            Text(current.objective(story)).lineSpacing(5)
        }
        StoryButton(current == nil ? "夜の図書室を訪ねる" : "つづきから遊ぶ") { select(nil) }
        ForEach(StoryEpisode.allCases) { episode in
            let unlocked = story.earned.contains(episode.cleared)
            Button {
                if unlocked { selected = episode } else { select(nil) }
            } label: {
                HStack {
                    Text(episode.label).foregroundStyle(ShelfPalette.highlight)
                    Text(unlocked || episode == current ? episode.title : "？？？").multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: unlocked ? "arrow.counterclockwise" : episode == current ? "bookmark.fill" : "lock")
                }.frame(minHeight: 44)
            }.buttonStyle(.plain).disabled(!unlocked && episode != current)
        }
    }

    @ViewBuilder private var album: some View {
        Text("夜の思い出　\(story.earned.count) / 7")
        ForEach(StoryEpisode.allCases) { episode in
            if story.earned.contains(episode.cleared) {
                Button { selected = episode } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        MemoryPrint(episode: episode)
                        Text("\(episode.label)　\(episode.reward)　›")
                    }
                }.buttonStyle(.plain)
            } else {
                Label("\(episode.label)をクリアすると開きます", systemImage: "lock")
                    .font(.pixel(14)).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var achievements: some View {
        Text("部屋に飾った思い出").foregroundStyle(ShelfPalette.highlight)
        ForEach(StoryEpisode.allCases) { episode in
            let earned = story.earned.contains(episode.cleared)
            HStack(spacing: 14) {
                Image("sprite_" + episode.keepsake).resizable().interpolation(.none)
                    .scaledToFit().frame(width: 46, height: 42).opacity(earned ? 1 : 0.15)
                VStack(alignment: .leading, spacing: 4) {
                    Text(earned ? episode.reward : "\(episode.label)をクリア")
                    let key = episode.cleared.rawValue
                    Text("開始 \(story.starts[key, default: 0]) 回　完了 \(story.finishes[key, default: 0]) 回")
                        .font(.pixel(13)).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: earned ? "checkmark.seal.fill" : "lock")
                    .foregroundStyle(earned ? ShelfPalette.highlight : Color.gray)
            }
        }
        Text("回数はこの端末の本編で記録を始めてからのものです。読み返しは含みません。")
            .font(.pixel(13)).foregroundStyle(.secondary)
        StoryGameCenterButton(earned: story.earned)
    }
}
