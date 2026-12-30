import Foundation

actor CardFactsStore {
    static let shared = CardFactsStore()

    private var facts: [String: CardFacts] = [:]
    private var unknown: Set<String> = []
    private var waiting: [String] = []
    private var batch: Task<Void, Never>?
    private let file = URL.cachesDirectory.appending(path: "card-facts.json")

    init() {
        if let data = try? Data(contentsOf: file), let stored = try? JSONDecoder().decode([String: CardFacts].self, from: data) {
            facts = stored
        }
    }

    func facts(for names: [String]) async -> [String: CardFacts] {
        let missing = names.filter { facts[$0.lowercased()]?.isFresh != true && !unknown.contains($0.lowercased()) }
        if !missing.isEmpty {
            let queued = Set(waiting)
            waiting += Set(missing).subtracting(queued).sorted()
            while !Set(missing).isDisjoint(with: waiting) { await finishBatch() }
        }
        var result: [String: CardFacts] = [:]
        for name in names {
            result[name] = facts[name.lowercased()]
        }
        return result
    }

    private func finishBatch() async {
        if let batch { return await batch.value }
        let task = Task {
            await self.fetchBatch()
            self.batch = nil
        }
        batch = task
        await task.value
    }

    private func fetchBatch() async {
        try? await Task.sleep(for: .milliseconds(80))
        let names = Array(waiting.prefix(75))
        guard !names.isEmpty else { return }
        defer { waiting.removeAll(where: Set(names).contains) }
        guard let url = URL(string: "https://api.scryfall.com/cards/collection") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 8
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("XMageMobile/0.1", forHTTPHeaderField: "User-Agent")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["identifiers": names.map { ["name": $0] }])
        await CardImageLoader.shared.waitForSlot(spacing: .milliseconds(500))
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let reply = try? JSONDecoder().decode(CollectionReply.self, from: data) else {
            unknown.formUnion(names.map { $0.lowercased() })
            Task {
                try? await Task.sleep(for: .seconds(20))
                self.forgetUnknown()
            }
            return
        }
        for entry in reply.data {
            let item = entry.facts
            facts[item.name.lowercased()] = item
            if let front = item.name.components(separatedBy: " // ").first {
                facts[front.lowercased()] = item
            }
        }
        unknown.formUnion(names.map { $0.lowercased() }.filter { facts[$0] == nil })
        try? JSONEncoder().encode(facts).write(to: file, options: .atomic)
    }

    private func forgetUnknown() {
        unknown = []
    }
}
