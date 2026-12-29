import CoreGraphics
import Testing
@testable import XMage

struct PortalGridTests {
    private func entries(_ ids: [String], back: Bool = false) -> [PortalGrid.Entry] {
        ids.map { PortalGrid.Entry(id: $0, back: back) }
    }

    @Test func snapsToHalfColumnsAndRows() {
        let grid = PortalGrid.make(count: 4, isBusy: false)
        #expect(grid.perRow == 5)
        #expect(grid.slot(x: grid.pitch * 1.4, up: 10) == PortalSlot(col: 1.5, back: false))
        #expect(grid.slot(x: 4000, up: -200) == PortalSlot(col: 2, back: true))
        #expect(grid.slot(x: -4000, up: 0) == PortalSlot(col: -2, back: false))
    }

    @Test func fillsFromTheMiddleOutwards() {
        let grid = PortalGrid.make(count: 3, isBusy: false)
        let slots = grid.arrange(entries(["a", "b", "c"]), saved: [:])
        #expect(slots["a"]?.col == 0)
        #expect(slots["b"]?.col == 1)
        #expect(slots["c"]?.col == -1)
    }

    @Test func neighboursSlideOutOfTheWay() {
        let grid = PortalGrid.make(count: 2, isBusy: false)
        let saved = ["a": PortalSlot(col: 0, back: false), "b": PortalSlot(col: 1, back: false)]
        let slots = grid.arrange(entries(["a", "b"]), saved: saved, moving: (id: "b", slot: PortalSlot(col: 0.5, back: false)))
        let a = slots["a"]!.col
        let b = slots["b"]!.col
        #expect(abs(a - b) >= 1)
    }

    @Test(arguments: [1, 5, 10, 11, 14, 15, 23, 40], [false, true])
    func crowdsNeverOverlapOrLeaveThePool(count: Int, isBusy: Bool) {
        let grid = PortalGrid.make(count: count, isBusy: isBusy)
        let ids = (0..<count).map { "c\($0)" }
        let slots = grid.arrange(entries(ids), saved: [:])
        #expect(slots.count == count)
        #expect(grid.card < grid.pitch)
        for back in [false, true] {
            let cols = slots.values.filter { $0.back == back }.map(\.col).sorted()
            #expect(cols.count <= grid.perRow)
            #expect(cols.allSatisfy { abs($0) <= grid.edge })
            #expect(zip(cols, cols.dropFirst()).allSatisfy { $1 - $0 >= 1 })
        }
        #expect(grid.edge * grid.pitch <= (isBusy ? 222.001 : 282.001))
    }
}
