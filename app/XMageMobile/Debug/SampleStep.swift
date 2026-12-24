#if DEBUG
struct SampleStep {
    var state: GameState
    var prompt: Prompt?
    var hold = 1.0
    var result: GameResult?
}
#endif
