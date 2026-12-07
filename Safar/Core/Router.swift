import SwiftUI

/// Lets any screen (including the player sheet) ask the root to open a story or character.
@MainActor
final class Router: ObservableObject {
    static let shared = Router()
    @Published var pending: Route?
}
