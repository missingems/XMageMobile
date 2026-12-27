#if DEBUG
import Foundation

enum SampleScript {
    static func run(_ store: GameStore) async {
        let pause = UserDefaults.standard.double(forKey: "sampleScriptPace")
        let pace = pause > 0 ? pause : 1.3
        while !Task.isCancelled {
            for step in SampleScriptSteps.all {
                if let result = step.result {
                    store.loadSampleResult(result)
                } else {
                    store.result = nil
                    store.loadSample(step.state, prompt: step.prompt)
                }
                try? await Task.sleep(for: .seconds(pace * step.hold))
            }
        }
    }
}
#endif
