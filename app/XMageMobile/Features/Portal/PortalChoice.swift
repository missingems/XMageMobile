import SwiftUI

struct PortalChoice: View {
    let entry: PortalFanEntry
    let unit: CGFloat

    var body: some View {
        PortalPictures.table("choice-\(entry.isNow ? entry.mine ? "mine" : "theirs" : "off")")
            .resizable()
            .frame(width: 150 * unit, height: 58 * unit)
            .overlay {
                PortalLegend(title: entry.title, isMine: entry.isBlue, size: 15 * unit)
                    .frame(width: 108 * unit)
            }
            .opacity(entry.isPast ? 0.45 : 1)
    }
}
