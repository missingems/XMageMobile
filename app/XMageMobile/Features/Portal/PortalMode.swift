import Foundation

nonisolated extension Prompt {
    func selectMode(in state: GameState?) -> Prompt.Mode? {
        guard kind == .select else { return nil }
        if let mode { return mode }
        if isPriority { return .priority }
        switch state?.step.flatMap(GameStep.init(rawValue:)) {
        case .DECLARE_ATTACKERS where state?.isMyTurn == true: return .attack
        case .DECLARE_BLOCKERS where state?.isMyTurn == false: return .block
        default: return .other
        }
    }
}
