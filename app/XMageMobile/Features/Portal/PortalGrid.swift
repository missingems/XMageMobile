import Foundation

nonisolated struct PortalGrid: Equatable, Sendable {
    nonisolated struct Entry: Equatable, Sendable {
        let id: String
        let back: Bool
    }

    let pitch: CGFloat
    let card: CGFloat
    let mid: CGFloat
    let perRow: Int

    var edge: CGFloat { CGFloat(perRow - 1) / 2 }

    static func make(count: Int, isBusy: Bool) -> PortalGrid {
        let mid: CGFloat = isBusy ? -84 : 0
        if count <= 10 {
            return PortalGrid(pitch: isBusy ? 104 : 131, card: isBusy ? 95 : 119, mid: mid, perRow: 5)
        }
        if count <= 14 {
            return PortalGrid(pitch: isBusy ? 74 : 94, card: isBusy ? 67 : 86, mid: mid, perRow: 7)
        }
        let perRow = (count + 1) / 2
        let pitch = (isBusy ? 444 : 564) / CGFloat(perRow - 1)
        return PortalGrid(pitch: pitch, card: pitch * 0.915, mid: mid, perRow: perRow)
    }

    func centre(of slot: PortalSlot, mine: Bool) -> (x: CGFloat, up: CGFloat) {
        (mid + slot.col * pitch, mine ? (slot.back ? -205 : 0) : (slot.back ? 452 : 245))
    }

    func slot(x: CGFloat, up: CGFloat) -> PortalSlot {
        let halves = ((x - mid) / pitch * 2).rounded()
        return PortalSlot(col: min(max(halves / 2, -edge), edge), back: up < -102)
    }

    func arrange(_ entries: [Entry], saved: [String: PortalSlot], moving: (id: String, slot: PortalSlot)? = nil) -> [String: PortalSlot] {
        var rows: [[(id: String, col: CGFloat, rank: Int)]] = [[], []]
        func row(preferring back: Bool) -> Int {
            let first = back ? 1 : 0
            return rows[first].count < perRow ? first : 1 - first
        }
        if let moving {
            rows[moving.slot.back ? 1 : 0].append((moving.id, min(max(moving.slot.col, -edge), edge), 1))
        }
        var fresh: [Entry] = []
        for entry in entries where entry.id != moving?.id {
            guard let slot = saved[entry.id] else {
                fresh.append(entry)
                continue
            }
            let index = row(preferring: slot.back)
            rows[index].append((entry.id, min(max(slot.col, -edge), edge), 0))
        }
        for entry in fresh {
            let index = row(preferring: entry.back)
            let taken = rows[index].map(\.col)
            let col = stride(from: CGFloat(0), through: edge, by: 0.5)
                .lazy
                .flatMap { [$0, -$0] }
                .first { candidate in taken.allSatisfy { abs($0 - candidate) >= 1 } } ?? edge
            rows[index].append((entry.id, col, 0))
        }
        var slots: [String: PortalSlot] = [:]
        for (index, items) in rows.enumerated() {
            var sorted = items.sorted { ($0.col, $0.rank) < ($1.col, $1.rank) }
            for n in sorted.indices {
                sorted[n].col = max(sorted[n].col, n == 0 ? -edge : sorted[n - 1].col + 1)
            }
            for n in sorted.indices.reversed() {
                sorted[n].col = min(sorted[n].col, n == sorted.count - 1 ? edge : sorted[n + 1].col - 1)
            }
            for item in sorted {
                slots[item.id] = PortalSlot(col: item.col, back: index == 1)
            }
        }
        return slots
    }
}
