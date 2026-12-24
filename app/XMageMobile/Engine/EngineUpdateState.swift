nonisolated enum EngineUpdateState: Equatable, Sendable {
    case idle
    case checking
    case downloading(Double)
    case ready(String)
    case upToDate
    case failed(String)
}
