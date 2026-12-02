import SwiftUI
import SpriteKit

@main
struct StreetBoutApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .ignoresSafeArea()
                .statusBarHidden(true)
        }
    }
}

struct ContentView: View {
    @State private var scene: GameScene = GameScene.make()

    var body: some View {
        SpriteView(scene: scene)
            .background(Color.black)
    }
}
