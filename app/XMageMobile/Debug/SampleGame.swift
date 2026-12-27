#if DEBUG
import Foundation

enum SampleGame {
    static func start(_ store: GameStore) {
        let defaults = UserDefaults.standard
        guard let value = defaults.string(forKey: "sampleTable"), value != "NO" else { return }
        let table = SampleTable(rawValue: value) ?? .duel
        if defaults.bool(forKey: "sampleScript") {
            Task { await SampleScript.run(store) }
        } else {
            store.loadSample(table.state, prompt: table.prompt)
            if let talk = table.talk { store.loadSampleTalk(talk) }
        }
    }
}
#endif
