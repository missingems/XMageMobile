import Foundation

enum PortalLayout {
    static let previewId = "portal-preview"
    static let myCoin: (x: CGFloat, up: CGFloat) = (-416, -334)
    static let theirCoin: (x: CGFloat, up: CGFloat) = (-492, 590)
    static let myPlate: (x: CGFloat, up: CGFloat) = (-313, -325)
    static let theirPlate: (x: CGFloat, up: CGFloat) = (-359, 592)
    static let orb: (x: CGFloat, up: CGFloat) = (474, 145)
    static let myClock: (x: CGFloat, up: CGFloat) = (-302, -379)
    static let theirClock: (x: CGFloat, up: CGFloat) = (-359, 524)
    static let action: (x: CGFloat, up: CGFloat) = (474, 57)
    static let sides: [CGFloat] = [-23, -90, -157]
    static let flight: CGFloat = 26
    static let stackCentre: (x: CGFloat, y: CGFloat) = (216, 290)

    static func make(_ input: PortalLayoutInput) -> PortalContents {
        let state = input.state
        let frame = input.frame
        var contents = PortalContents()
        guard let me = state.me ?? state.players.first, let them = state.players.first(where: { $0.id != me.id }) else { return contents }
        let targets = Set(input.prompt?.kind == .target ? input.prompt?.targetIds ?? [] : [])
        let paying = input.prompt?.kind == .mana || input.prompt?.kind == .xmana
        let everything = state.players.flatMap(\.battlefield)
        let hosts = Set(everything.compactMap(\.attachedTo))
        let pooled = Set(everything.filter { isPermanent($0, hosts: everything) }.map(\.id))
        let attacking = state.attackerIds

        func outline(_ card: Card) -> PortalOutline? {
            PortalOutline.of(card, mode: input.mode, targets: targets, attacking: attacking.contains(card.id), hasPrompt: input.prompt != nil)
        }

        func landOutline(_ card: Card) -> PortalOutline? {
            if targets.contains(card.id) { return .target }
            if card.choosable { return .target }
            guard paying, card.playable, !card.isTapped else { return nil }
            return PortalMana.pays(PortalMana.kinds(of: card), cost: input.prompt?.message) ? .playable : nil
        }

        for player in [them, me] {
            let mine = player.id == me.id
            let permanents = player.battlefield.filter { pooled.contains($0.id) }
            var items = pieces(permanents, mine: mine, everything: everything, outline: outline, attacking: attacking, blocking: state.blockerIds)
            let count = items.count + (mine && input.preview != nil ? 1 : 0)
            let grid = PortalGrid.make(count: count, isBusy: !state.stack.isEmpty)
            let entries = items.map { item in
                let card = permanents.first { $0.id == item.id }
                return PortalGrid.Entry(id: item.id, back: card.map { !$0.isCreature } ?? false)
            }
            var moving = mine ? input.moving : nil
            var all = entries
            if mine, let preview = input.preview {
                moving = (previewId, preview)
                all.append(PortalGrid.Entry(id: previewId, back: preview.back))
            }
            let slots = grid.arrange(all, saved: input.saved, moving: moving)
            for index in items.indices {
                guard let slot = slots[items[index].id] else { continue }
                let at = grid.centre(of: slot, mine: mine)
                var centre = frame.seat(at.x, at.up)
                if items[index].forward { centre.y += (mine ? -26 : 26) * frame.k }
                items[index].centre = centre
                items[index].width = grid.card * frame.k
                if items[index].isFlying { items[index].lift = frame.lift(flight, at: centre) }
                let lift = items[index].lift.offset
                contents.spots[items[index].id] = frame.see(CGPoint(x: centre.x + lift.width, y: centre.y + lift.height))
                for attachment in items[index].attachments {
                    contents.spots[attachment.id] = frame.see(CGPoint(x: centre.x + grid.card * frame.k * 0.4, y: centre.y - grid.card * frame.k * 0.85))
                }
                if !items[index].id.isEmpty {
                    for id in stackedIds(of: items[index].id, in: permanents, everything: everything, outline: outline, attacking: attacking, blocking: state.blockerIds) {
                        contents.spots[id] = contents.spots[items[index].id]
                    }
                }
            }
            if mine {
                let id = input.preview != nil ? previewId : input.moving?.id
                if let id, let slot = slots[id] {
                    let at = grid.centre(of: slot, mine: true)
                    let centre = frame.seat(at.x, at.up)
                    let width = grid.card * frame.k
                    contents.marker = CGRect(x: centre.x - width / 2, y: centre.y - width * PortalStyle.cardRatio / 2,
                                             width: width, height: width * PortalStyle.cardRatio)
                }
            }
            for (id, slot) in slots where id != previewId {
                contents.slots[id] = slot
            }
            if mine { contents.mine = items } else { contents.theirs = items }

            var lands = PortalLands.items(player.battlefield.filter { $0.isLand && !pooled.contains($0.id) && $0.attachedTo == nil }, mine: mine,
                                          outline: landOutline, hosts: hosts)
            let column = PortalLands.column(count: lands.count, mine: mine)
            for index in lands.indices {
                let at = frame.seat(-448, column.ups[index])
                lands[index].centre = at
                lands[index].width = column.width * frame.k
                for id in lands[index].cardIds { contents.spots[id] = frame.see(at) }
            }
            if mine { contents.myLands = lands } else { contents.theirLands = lands }

            contents.piles += piles(of: player, mine: mine, state: state, frame: frame, targets: targets, hasPrompt: input.prompt != nil)
            let coin = mine ? myCoin : theirCoin
            contents.spots[player.id] = frame.spot(coin.x, coin.up)
            let commander = player.command.first
            var art: PortalArt?
            if state.isCommander, let commander {
                art = PortalArt(commander.asCard)
            }
            contents.seats.append(PortalSeatItem(
                id: player.id, name: player.name, mine: mine, life: player.life,
                colors: ManaIdentity.colors(of: player, in: state), art: art,
                isActive: state.activePlayerId == player.id,
                isLegal: player.choosable || targets.contains(player.id),
                handCount: player.handCount, clock: input.clocks[player.id],
                stats: PlayerStats.stats(for: player, in: state, showsHand: false)))
        }

        contents.hand = state.hand.map { card in
            PortalHandItem(id: card.id, art: PortalArt(card),
                           outline: input.prompt == nil ? nil : targets.contains(card.id) || card.choosable ? .target : card.playable ? .playable : nil,
                           isPermanent: !card.isLand && !card.types.contains("Instant") && !card.types.contains("Sorcery"),
                           label: label("In hand", card, attacking: false, blocking: false, count: 1))
        }

        contents.stack = state.stack.enumerated().compactMap { index, card in
            let ability = PortalAbility.of(card, in: state)
            let choosing = index == 0 && card.controllerId == me.id && input.prompt?.kind == .target
            let item = PortalStackItem(id: card.id, art: stackArt(card, in: state), mine: card.controllerId == me.id, depth: index,
                                       outline: targets.contains(card.id) || (card.choosable && input.prompt != nil) ? .target : choosing ? .playable : nil,
                                       label: ability.map { "On the stack, \($0.name) ability, \($0.rule)" }
                                           ?? label("On the stack", card, attacking: false, blocking: false, count: 1),
                                       ability: ability)
            return index < 5 || item.outline != nil ? item : nil
        }
        for item in contents.stack {
            let depth = CGFloat(min(item.depth, 5))
            contents.spots[item.id] = CGPoint(x: frame.w / 2 + (stackCentre.x - depth * 16) * frame.k - 73 * frame.k * (1 - depth * 0.1),
                                              y: (stackCentre.y - depth * 40) * frame.k)
        }

        contents.arrows = arrows(state: state, spots: contents.spots, me: me.id, stack: contents.stack)
        return contents
    }

    static func isPermanent(_ card: Card, hosts everything: [Card]) -> Bool {
        if card.isLand, !card.isCreature { return false }
        guard let host = card.attachedTo else { return true }
        return !everything.contains { $0.id == host && (!$0.isLand || $0.isCreature) && $0.attachedTo == nil }
    }

    private static func stackKey(_ card: Card, everything: [Card], outline: (Card) -> PortalOutline?,
                                 attacking: Set<String>, blocking: Set<String>) -> String {
        guard card.isToken, !card.isTapped, card.attachedTo == nil, !attacking.contains(card.id), !blocking.contains(card.id),
              !everything.contains(where: { $0.attachedTo == card.id }) else { return card.id }
        let counters = card.counters.map { "\($0.name)\($0.count)" }.joined()
        return "\(card.name)|\(card.power ?? "")|\(card.toughness ?? "")|\(card.damage ?? 0)|\(counters)|\(card.summoningSick ?? false)|\(outline(card).map { "\($0)" } ?? "-")"
    }

    private static func stackedIds(of id: String, in permanents: [Card], everything: [Card], outline: (Card) -> PortalOutline?,
                                   attacking: Set<String>, blocking: Set<String>) -> [String] {
        guard let first = permanents.first(where: { $0.id == id }), first.isToken else { return [] }
        let key = stackKey(first, everything: everything, outline: outline, attacking: attacking, blocking: blocking)
        return permanents.filter { stackKey($0, everything: everything, outline: outline, attacking: attacking, blocking: blocking) == key }.map(\.id)
    }

    private static func pieces(_ permanents: [Card], mine: Bool, everything: [Card], outline: (Card) -> PortalOutline?,
                               attacking: Set<String>, blocking: Set<String>) -> [PortalPieceItem] {
        var items: [PortalPieceItem] = []
        var seen: [String: Int] = [:]
        for card in permanents {
            let key = stackKey(card, everything: everything, outline: outline, attacking: attacking, blocking: blocking)
            if let index = seen[key] {
                items[index].count += 1
                items[index].label = label(mine ? "Your" : "Their", card, attacking: false, blocking: false, count: items[index].count)
                continue
            }
            seen[key] = items.count
            var item = PortalPieceItem(id: card.id, art: PortalArt(card), mine: mine, label: "")
            item.stat = PortalStat.of(card)
            item.tokens = PortalToken.tokens(for: card)
            item.isFlying = PortalToken.isFlying(card)
            item.isAssigned = attacking.contains(card.id) || blocking.contains(card.id)
            item.tapped = card.isTapped
            item.forward = attacking.contains(card.id)
            item.outline = outline(card)
            item.label = label(mine ? "Your" : "Their", card, attacking: attacking.contains(card.id), blocking: blocking.contains(card.id), count: 1)
            item.attachments = everything.filter { $0.attachedTo == card.id }.map {
                PortalAttachmentItem(id: $0.id, art: PortalArt($0), outline: outline($0))
            }
            items.append(item)
        }
        return items
    }

    nonisolated static func stat(_ card: Card) -> String? {
        if card.showsPowerToughness, let power = card.power, let toughness = card.toughness {
            if let damage = card.damage, damage > 0, let value = Int(toughness) { return "\(power)/\(value - damage)" }
            return "\(power)/\(toughness)"
        }
        if let loyalty = card.loyalty, !loyalty.isEmpty { return loyalty }
        if let defense = card.defense, !defense.isEmpty { return defense }
        return nil
    }

    static func label(_ whose: String, _ card: Card, attacking: Bool, blocking: Bool, count: Int) -> String {
        var parts = [whose, card.faceDown ? "face-down card" : card.name]
        if !card.faceDown, let stat = stat(card) { parts.append(stat.replacing("/", with: " ")) }
        if card.isTapped { parts.append("tapped") }
        if attacking { parts.append("attacking") }
        if blocking { parts.append("blocking") }
        if count > 1 { parts.append("stack of \(count)") }
        if card.summoningSick == true, card.isCreature { parts.append("summoning sick") }
        if !card.faceDown, card.showsPowerToughness { parts += Keyword.parse(card.rules).map { $0.title.lowercased() } }
        parts += card.counters.filter { $0.count > 0 }.map { "\($0.count) \($0.name) counters" }
        if card.playable { parts.append("playable") }
        if card.choosable { parts.append("can be chosen") }
        return parts.joined(separator: ", ")
    }

    private static func stackArt(_ card: Card, in state: GameState) -> PortalArt {
        guard let ability = PortalAbility.of(card, in: state) else { return PortalArt(card) }
        if let source = card.sourceId, let origin = state.card(withId: source) { return PortalArt(origin) }
        var art = PortalArt(card)
        art.name = ability.name
        return art
    }

    private static func piles(of player: Player, mine: Bool, state: GameState, frame: PortalFrame, targets: Set<String>,
                              hasPrompt: Bool) -> [PortalPileItem] {
        let whose = mine ? "Your" : "Their"
        func outline(_ cards: [Card]) -> PortalOutline? {
            if cards.contains(where: { targets.contains($0.id) || (hasPrompt && $0.choosable) }) { return .target }
            return hasPrompt && cards.contains(where: \.playable) ? .playable : nil
        }
        var piles = [PortalPileItem(kind: .library, playerId: player.id, art: nil, count: player.libraryCount,
                                    centre: frame.seat(mine ? 348 : 376, mine ? -329 : 584), width: (mine ? 62 : 74) * frame.k,
                                    label: "\(whose) library, \(player.libraryCount) cards")]
        piles[0].rise = frame.lift(2.6, at: piles[0].centre).offset
        if let top = player.graveyard.last {
            piles.append(PortalPileItem(kind: .graveyard, playerId: player.id, art: PortalArt(top), count: player.graveyard.count,
                                        outline: outline(player.graveyard), centre: frame.seat(mine ? 422 : 474, mine ? -329 : 584), width: (mine ? 62 : 78) * frame.k,
                                        label: "\(whose) graveyard, \(player.graveyard.count) cards"))
        }
        let exiled = player.exile + player.companion
        if let top = player.exile.last ?? player.companion.last {
            piles.append(PortalPileItem(kind: .exile, playerId: player.id, art: PortalArt(top), count: exiled.count,
                                        outline: outline(exiled), centre: frame.seat(mine ? 450 : 474, mine ? -188 : 442), width: (mine ? 66 : 74) * frame.k,
                                        label: "\(whose) exile, \(exiled.count) cards"))
        }
        if let object = player.command.first(where: { $0.playable || $0.choosable }) ?? player.command.first {
            let card = object.asCard
            piles.append(PortalPileItem(kind: .command, playerId: player.id, art: PortalArt(card), count: player.command.count,
                                        outline: hasPrompt && object.choosable ? .target : hasPrompt && object.playable ? .playable : nil,
                                        centre: frame.seat(mine ? -236 : -264, mine ? -326 : 604), width: 40 * frame.k,
                                        label: "\(whose) command zone, \(card.name)"))
        }
        return piles
    }

    private static func arrows(state: GameState, spots: [String: CGPoint], me: String, stack: [PortalStackItem]) -> [PortalArrowItem] {
        var arrows: [PortalArrowItem] = []
        let players = Set(state.players.map(\.id))
        let attacks = state.combat
        for group in attacks {
            for blocker in group.blockerIds {
                guard let from = spots[blocker], let attacker = group.attackerIds.first, let to = spots[attacker] else { continue }
                arrows.append(PortalArrowItem(id: "block|\(blocker)", from: from, to: to, danger: false))
            }
            if let defender = group.defenderId, !players.contains(defender), group.blockerIds.isEmpty, let to = spots[defender] {
                for attacker in group.attackerIds {
                    guard let from = spots[attacker] else { continue }
                    arrows.append(PortalArrowItem(id: "attack|\(attacker)", from: from, to: to, danger: true))
                }
            }
        }
        if let top = state.stack.first, let from = stack.first.flatMap({ spots[$0.id] }) {
            for target in top.targetIds ?? [] {
                guard let to = spots[target] else { continue }
                arrows.append(PortalArrowItem(id: "spell|\(top.id)|\(target)", from: from, to: to, danger: top.controllerId != me))
            }
        }
        return arrows
    }
}
