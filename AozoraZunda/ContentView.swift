import SwiftUI

struct ContentView: View {
    @Environment(StoryStore.self) private var original
    @State private var replay: StoryStore?
    private var story: StoryStore { replay ?? original }

    private enum Place: Equatable {
        case room
        case town(entrance: TownScene.Entrance)
        case library
        case nightLibrary
        case afterword(StoryEpisode)
    }

    @State private var place = Place.room
    @State private var cameHomeFromOutside = false
    @State private var entered: StoryEpisode?
    @State private var shortcut = false
    @State private var journal = false
    @State private var offerNight = false

    var body: some View {
        ZStack {
            switch place {
            case .room:
                LibraryView(
                    startsAtDoor: cameHomeFromOutside,
                    goOutside: { go(to: .town(entrance: .home)) },
                    goToLibrary: { go(to: .library) },
                    goToNightLibrary: { startNight(story) },
                    showJournal: { journal = true },
                    followStory: followStory,
                    endReplay: finishReplay
                )
            case .town(let entrance):
                TownView(entrance: entrance,
                         goHome: { go(to: .room) },
                         goToLibrary: { go(to: .library) },
                         visit: shortcut ? StoryDayTask.current(story)?.person : nil,
                         startNight: { startNight(story) })
                    .id(entrance)
            case .library:
                CatalogView(goToRoom: { go(to: .town(entrance: .library)) }, findStoryBook: shortcut)
            case .nightLibrary:
                NightLibraryView(story: story, leave: leaveNight)
            case .afterword(let episode):
                StoryAfterword(episode: episode, replaying: replay != nil,
                               next: { startNight(story) }, home: finishReplay)
            }
        }
        .environment(story)
        .sheet(isPresented: $journal) {
            StoryJournal(story: original) { selection in
                journal = false
                if let selection {
                    let copy = StoryStore(replaying: selection, original: original)
                    replay = copy
                    startNight(copy)
                } else {
                    followStory()
                }
            }
        }
        .onChange(of: StoryDayTask.ready(story)) { before, after in
            if place == .library, before == nil, after != nil { offerNight = true }
        }
        .alert("本を借りたのだ", isPresented: $offerNight) {
            Button("夜まで待つ") { startNight(story) }
            Button("このまま図書館にいる", role: .cancel) {}
        } message: {
            Text(StoryDayTask.ready(story)?.borrowNote ?? "")
        }
        .onChange(of: original.earned, initial: true) { _, earned in
            StoryAchievements.shared.sync(earned)
        }
        .onChange(of: place, initial: true) { _, place in
            switch place {
            case .room: MusicPlayer.shared.play(.room)
            case .town: MusicPlayer.shared.play(.town)
            case .library: MusicPlayer.shared.play(nil)
            case .nightLibrary: break
            case .afterword: MusicPlayer.shared.play(.finalePiano)
            }
        }
    }

    private func followStory() {
        if let task = StoryDayTask.current(story) {
            go(to: task.person == nil ? .library : .town(entrance: .home), direct: true)
        } else {
            startNight(story)
        }
    }

    private func startNight(_ store: StoryStore) {
        entered = StoryEpisode.current(store)
        if let entered { store.begin(entered) }
        go(to: .nightLibrary)
    }

    private func leaveNight() {
        if let entered, story.has(entered.cleared) {
            go(to: .afterword(entered))
        } else {
            go(to: .room, fromLibrary: false)
        }
    }

    private func finishReplay() {
        replay = nil
        go(to: .room, fromLibrary: false)
    }

    private func go(to destination: Place, direct: Bool = false, fromLibrary: Bool = true) {
        withAnimation(.easeInOut(duration: 0.35)) {
            shortcut = direct
            cameHomeFromOutside = destination == .room && fromLibrary
            place = destination
        }
    }
}

#Preview {
    ContentView()
        .environment(CatalogStore())
        .environment(LibraryStore())
        .environment(StoryStore())
        .environment(ErrandStore())
}
