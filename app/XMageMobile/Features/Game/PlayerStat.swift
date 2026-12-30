import SwiftUI

nonisolated struct PlayerStat: Identifiable, Equatable {
    let id: String
    let symbol: String
    let text: String
    let fill: Color
    let label: String
}
