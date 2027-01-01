import SwiftUI

@main
struct SiennaStudioApp: App {
    @State private var studio = Studio()

    var body: some Scene {
        WindowGroup {
            StudioView().environment(studio)
        }
    }
}
