import GameKit
import SwiftUI

@Observable
final class StoryAchievements {
    static let shared = StoryAchievements()
    private(set) var status = ""
    private var earned: Set<StoryFlag> = []
    private var signingIn = false
    var login: UIViewController?

    func connect() {
        let player = GKLocalPlayer.local
        guard !player.isAuthenticated else { sync(earned); return }
        guard !signingIn else { return }
        signingIn = true
        status = "Game Center に接続中…"
        player.authenticateHandler = { [weak self] controller, _ in
            Task { @MainActor in
                guard let self else { return }
                self.signingIn = false
                self.login = controller
                if controller == nil {
                    if GKLocalPlayer.local.isAuthenticated {
                        self.sync(self.earned)
                    } else {
                        self.status = "接続できませんでした。実績は端末に残ります。"
                    }
                }
            }
        }
    }

    func sync(_ flags: Set<StoryFlag>) {
        earned = flags
        guard GKLocalPlayer.local.isAuthenticated else { return }
        let awards = StoryEpisode.allCases.filter { flags.contains($0.cleared) }
        guard !awards.isEmpty else { status = "Game Center に接続しました"; return }
        status = "実績を同期中…"
        Task {
            do {
                let existing = try await GKAchievement.loadAchievements()
                let completed = Set(existing.filter(\.isCompleted).map(\.identifier))
                let pending = awards.filter { !completed.contains($0.achievementID) }.map { episode in
                    let item = GKAchievement(identifier: episode.achievementID)
                    item.percentComplete = 100
                    item.showsCompletionBanner = true
                    return item
                }
                if !pending.isEmpty { try await GKAchievement.report(pending) }
                status = "Game Center と同期しました"
            } catch {
                status = "同期できませんでした。実績は端末に残ります。"
            }
        }
    }
}

struct StoryGameCenterButton: View {
    let earned: Set<StoryFlag>
    private let service = StoryAchievements.shared
    var body: some View {
        StoryButton("Game Center と同期") {
            service.connect()
        }
        .onAppear { service.sync(earned) }
        .sheet(isPresented: Binding(get: { service.login != nil }, set: { if !$0 { service.login = nil } })) {
            if let controller = service.login { GameLogin(controller: controller) }
        }
        if !service.status.isEmpty { Text(service.status).font(.pixel(14)) }
    }
}

private struct GameLogin: UIViewControllerRepresentable {
    let controller: UIViewController
    func makeUIViewController(context: Context) -> UIViewController { controller }
    func updateUIViewController(_ view: UIViewController, context: Context) {}
}
