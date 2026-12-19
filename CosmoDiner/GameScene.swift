import SpriteKit
import UIKit

// MARK: - Client extraterrestre

final class CustomerNode: SKNode {
    enum Phase { case walking, waiting, eating, leaving }

    var phase: Phase = .walking
    let dishIndex: Int
    let slotIndex: Int
    let cookTotal: Double
    var cookRemaining: Double
    var eatRemaining: Double

    private let body = SKLabelNode()
    private let bubble = SKShapeNode(rectOf: CGSize(width: 40, height: 32), cornerRadius: 10)
    private let bubbleIcon = SKLabelNode()
    private let barBack = SKSpriteNode(color: UIColor(white: 0, alpha: 0.5), size: CGSize(width: 40, height: 6))
    private let barFill = SKSpriteNode(color: UIColor.systemGreen, size: CGSize(width: 40, height: 6))

    init(alien: String, dishIndex: Int, slotIndex: Int, cookTime: Double, eatTime: Double) {
        self.dishIndex = dishIndex
        self.slotIndex = slotIndex
        self.cookTotal = cookTime
        self.cookRemaining = cookTime
        self.eatRemaining = eatTime
        super.init()

        body.text = alien
        body.fontSize = 34
        body.verticalAlignmentMode = .center
        body.horizontalAlignmentMode = .center
        addChild(body)
        let bob = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 4, duration: 0.15),
            SKAction.moveBy(x: 0, y: -4, duration: 0.15),
        ])
        body.run(SKAction.repeatForever(bob), withKey: "walk")

        bubble.fillColor = .white
        bubble.strokeColor = UIColor(white: 0.8, alpha: 1)
        bubble.position = CGPoint(x: 36, y: 8)
        bubble.isHidden = true
        addChild(bubble)

        bubbleIcon.text = Catalog.dishes[dishIndex].emoji
        bubbleIcon.fontSize = 20
        bubbleIcon.verticalAlignmentMode = .center
        bubbleIcon.horizontalAlignmentMode = .center
        bubble.addChild(bubbleIcon)

        barBack.position = CGPoint(x: 36, y: -14)
        barBack.isHidden = true
        addChild(barBack)
        barFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        barFill.position = CGPoint(x: -20, y: 0)
        barFill.xScale = 0
        barBack.addChild(barFill)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) non utilisé")
    }

    func sitDown() {
        phase = .waiting
        body.removeAction(forKey: "walk")
        body.position = .zero
        bubble.isHidden = false
        barBack.isHidden = false
        bubble.setScale(0)
        bubble.run(SKAction.scale(to: 1, duration: 0.2))
        updateBar()
    }

    func updateBar() {
        let progress = max(0, min(1, 1 - cookRemaining / cookTotal))
        barFill.xScale = CGFloat(progress)
    }

    func startEating() {
        phase = .eating
        barBack.isHidden = true
        bubbleIcon.text = "😋"
        let hop = SKAction.sequence([
            SKAction.scale(to: 1.25, duration: 0.12),
            SKAction.scale(to: 1.0, duration: 0.12),
        ])
        body.run(hop)
    }

    func standUp() {
        phase = .leaving
        bubble.isHidden = true
        barBack.isHidden = true
        body.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.moveBy(x: 0, y: 4, duration: 0.15),
            SKAction.moveBy(x: 0, y: -4, duration: 0.15),
        ])))
    }

    func boost() {
        cookRemaining = 0
        updateBar()
        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.3, duration: 0.08),
            SKAction.scale(to: 1.0, duration: 0.08),
        ])
        run(pulse)
    }
}

// MARK: - Scène du restaurant

final class GameScene: SKScene {
    weak var model: GameModel?

    private struct Slot {
        let node: SKNode
        var customer: CustomerNode?
    }

    private var slots: [Slot] = []
    private let starLayer = SKNode()
    private let floorNode = SKNode()
    private let kitchenNode = SKNode()
    private let world = SKNode()

    private var lastTime: TimeInterval = 0
    private var spawnClock: Double = 0
    private var kitchenSignature = ""
    private var isSetUp = false

    private let topInset: CGFloat = 120
    private let bottomInset: CGFloat = 100
    private let kitchenHeight: CGFloat = 90
    private let seatOffset = CGPoint(x: -8, y: 8)

    private var kitchenTop: CGFloat { size.height - topInset }

    private var floorRect: CGRect {
        CGRect(x: 12, y: bottomInset,
               width: size.width - 24,
               height: kitchenTop - kitchenHeight - bottomInset - 8)
    }

    private var doorPoint: CGPoint { CGPoint(x: size.width / 2, y: bottomInset - 30) }

    // MARK: Cycle de vie

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.06, green: 0.05, blue: 0.16, alpha: 1)
        if !isSetUp {
            starLayer.zPosition = -10
            floorNode.zPosition = -5
            kitchenNode.zPosition = -4
            addChild(starLayer)
            addChild(floorNode)
            addChild(kitchenNode)
            addChild(world)
            isSetUp = true
        }
        layoutAll()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if isSetUp { layoutAll() }
    }

    private func layoutAll() {
        guard size.width > 50, size.height > 300 else { return }
        buildStars()
        buildFloor()
        buildKitchenIfNeeded()
        positionSlots()
    }

    // MARK: Décor

    private func buildStars() {
        starLayer.removeAllChildren()
        for _ in 0..<70 {
            let star = SKSpriteNode(color: .white, size: CGSize(width: 2, height: 2))
            star.position = CGPoint(x: CGFloat.random(in: 0...size.width),
                                    y: CGFloat.random(in: 0...size.height))
            star.alpha = CGFloat.random(in: 0.2...0.9)
            let d = Double.random(in: 0.8...2.0)
            star.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.15, duration: d),
                SKAction.fadeAlpha(to: 0.9, duration: d),
            ])))
            starLayer.addChild(star)
        }
    }

    private func buildFloor() {
        floorNode.removeAllChildren()
        let r = floorRect
        guard r.width > 0, r.height > 0 else { return }

        let floor = SKShapeNode(rect: r, cornerRadius: 24)
        floor.fillColor = UIColor(red: 0.19, green: 0.15, blue: 0.36, alpha: 0.95)
        floor.strokeColor = UIColor(red: 0.55, green: 0.42, blue: 0.95, alpha: 1)
        floor.lineWidth = 3
        floorNode.addChild(floor)

        // Sas d'entrée
        let door = SKShapeNode(rect: CGRect(x: r.midX - 45, y: r.minY - 5, width: 90, height: 10),
                               cornerRadius: 5)
        door.fillColor = UIColor(red: 0.3, green: 0.95, blue: 1, alpha: 1)
        door.strokeColor = .clear
        door.glowWidth = 4
        floorNode.addChild(door)
    }

    private func buildKitchenIfNeeded() {
        guard let model else { return }
        let sig = "\(model.unlockedDishes)-\(model.data.chefLevel)-\(Int(size.width))x\(Int(size.height))"
        guard sig != kitchenSignature else { return }
        kitchenSignature = sig
        kitchenNode.removeAllChildren()

        let rect = CGRect(x: 12, y: kitchenTop - kitchenHeight, width: size.width - 24, height: kitchenHeight)
        let counter = SKShapeNode(rect: rect, cornerRadius: 18)
        counter.fillColor = UIColor(red: 0.36, green: 0.40, blue: 0.55, alpha: 1)
        counter.strokeColor = UIColor(red: 0.65, green: 0.75, blue: 1.0, alpha: 1)
        counter.lineWidth = 3
        kitchenNode.addChild(counter)

        // Les plats du menu (grisés tant qu'ils sont verrouillés)
        let unlocked = model.unlockedDishes
        let spacing = rect.width / CGFloat(Catalog.dishes.count)
        for i in Catalog.dishes.indices {
            let label = SKLabelNode(text: Catalog.dishes[i].emoji)
            label.fontSize = 24
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            label.position = CGPoint(x: rect.minX + spacing * (CGFloat(i) + 0.5), y: rect.maxY - 24)
            label.alpha = unlocked.contains(i) ? 1 : 0.18
            kitchenNode.addChild(label)
        }

        // Les chefs
        let chefCount = max(1, min(model.data.chefLevel, 6))
        let chefSpacing: CGFloat = 42
        let startX = rect.midX - chefSpacing * CGFloat(chefCount - 1) / 2
        for k in 0..<chefCount {
            let chef = SKLabelNode(text: "🧑‍🍳")
            chef.fontSize = 28
            chef.verticalAlignmentMode = .center
            chef.horizontalAlignmentMode = .center
            chef.position = CGPoint(x: startX + chefSpacing * CGFloat(k), y: rect.minY + 26)
            let bob = SKAction.sequence([
                SKAction.moveBy(x: 0, y: 4, duration: 0.3),
                SKAction.moveBy(x: 0, y: -4, duration: 0.3),
            ])
            chef.run(SKAction.sequence([
                SKAction.wait(forDuration: Double(k) * 0.12),
                SKAction.repeatForever(bob),
            ]))
            kitchenNode.addChild(chef)
        }
    }

    // MARK: Tables

    private func makeTableNode() -> SKNode {
        let node = SKNode()

        let leg = SKShapeNode(rectOf: CGSize(width: 8, height: 16))
        leg.fillColor = UIColor(white: 0.8, alpha: 1)
        leg.strokeColor = .clear
        leg.position = CGPoint(x: 0, y: -34)
        node.addChild(leg)

        let table = SKShapeNode(ellipseOf: CGSize(width: 70, height: 26))
        table.fillColor = UIColor(red: 0.25, green: 0.75, blue: 0.85, alpha: 1)
        table.strokeColor = UIColor(white: 1, alpha: 0.7)
        table.lineWidth = 2
        table.position = CGPoint(x: 0, y: -20)
        node.addChild(table)

        return node
    }

    private func positionSlots() {
        let rect = floorRect
        guard rect.height > 0 else { return }
        let cols = 3
        let rows = 4
        let cellW = rect.width / CGFloat(cols)
        let cellH = (rect.height - 50) / CGFloat(rows)
        for i in slots.indices {
            let col = i % cols
            let row = i / cols
            slots[i].node.position = CGPoint(x: rect.minX + cellW * (CGFloat(col) + 0.5),
                                             y: rect.maxY - cellH * (CGFloat(row) + 0.5))
            slots[i].node.zPosition = CGFloat(row) + 1
        }
    }

    private func syncTables() {
        guard let model else { return }
        let target = min(model.data.tables, GameModel.maxTables)

        // Partie recommencée : on repart de zéro
        if slots.count > target {
            for slot in slots { slot.node.removeFromParent() }
            for child in world.children where child is CustomerNode { child.removeFromParent() }
            slots.removeAll()
        }

        let wasEmpty = slots.isEmpty
        var newNodes: [SKNode] = []
        while slots.count < target {
            let node = makeTableNode()
            world.addChild(node)
            slots.append(Slot(node: node, customer: nil))
            newNodes.append(node)
        }
        guard !newNodes.isEmpty else { return }
        positionSlots()
        if !wasEmpty {
            for node in newNodes {
                node.setScale(0)
                node.run(SKAction.sequence([
                    SKAction.scale(to: 1.2, duration: 0.18),
                    SKAction.scale(to: 1.0, duration: 0.1),
                ]))
            }
        }
    }

    // MARK: Boucle de jeu

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 0 : min(currentTime - lastTime, 0.25)
        lastTime = currentTime
        guard let model, size.height > 300 else { return }

        syncTables()
        buildKitchenIfNeeded()

        spawnClock += dt
        if spawnClock >= model.spawnInterval {
            spawnClock = spawnCustomer() ? 0 : model.spawnInterval
        }

        let speed = model.cookSpeed
        for i in slots.indices {
            guard let customer = slots[i].customer else { continue }
            switch customer.phase {
            case .walking, .leaving:
                break
            case .waiting:
                customer.cookRemaining -= dt * speed
                customer.updateBar()
                if customer.cookRemaining <= 0 { customer.startEating() }
            case .eating:
                customer.eatRemaining -= dt
                if customer.eatRemaining <= 0 { pay(customer, slotIndex: i) }
            }
        }
    }

    private func spawnCustomer() -> Bool {
        guard let model, let dish = model.unlockedDishes.randomElement() else { return false }
        let free = slots.indices.filter { slots[$0].customer == nil }
        guard let idx = free.randomElement() else { return false }

        let customer = CustomerNode(alien: Catalog.aliens.randomElement() ?? "👽",
                                    dishIndex: dish,
                                    slotIndex: idx,
                                    cookTime: Catalog.dishes[dish].cookTime,
                                    eatTime: GameModel.eatTime)
        customer.position = doorPoint
        customer.zPosition = 10
        world.addChild(customer)
        slots[idx].customer = customer

        let slotPos = slots[idx].node.position
        let target = CGPoint(x: slotPos.x + seatOffset.x, y: slotPos.y + seatOffset.y)
        let distance = hypot(target.x - doorPoint.x, target.y - doorPoint.y)
        let walk = SKAction.move(to: target, duration: TimeInterval(distance / 260))
        walk.timingMode = .easeInEaseOut
        customer.run(SKAction.sequence([
            walk,
            SKAction.run { [weak self, weak customer] in
                guard let self, let customer else { return }
                self.seat(customer)
            },
        ]))
        return true
    }

    private func seat(_ customer: CustomerNode) {
        let idx = customer.slotIndex
        guard idx < slots.count, slots[idx].customer === customer else {
            customer.removeFromParent()
            return
        }
        customer.move(toParent: slots[idx].node)
        customer.position = seatOffset
        customer.zPosition = 1
        customer.sitDown()
    }

    private func pay(_ customer: CustomerNode, slotIndex i: Int) {
        guard let model else { return }
        let amount = model.price(ofDish: customer.dishIndex)
        model.earn(amount)

        slots[i].customer = nil
        customer.move(toParent: world)
        customer.zPosition = 10
        customer.standUp()
        showFloatingText("+\(formatMoney(amount))", at: CGPoint(x: customer.position.x, y: customer.position.y + 30))

        let distance = hypot(doorPoint.x - customer.position.x, doorPoint.y - customer.position.y)
        customer.run(SKAction.sequence([
            SKAction.move(to: doorPoint, duration: TimeInterval(distance / 300)),
            SKAction.fadeOut(withDuration: 0.2),
            SKAction.removeFromParent(),
        ]))
    }

    private func showFloatingText(_ text: String, at point: CGPoint) {
        let label = SKLabelNode(text: text)
        label.fontName = "AvenirNext-Heavy"
        label.fontSize = 20
        label.fontColor = UIColor(red: 1, green: 0.88, blue: 0.2, alpha: 1)
        label.position = point
        label.zPosition = 100
        world.addChild(label)
        label.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 50, duration: 0.9),
                SKAction.fadeOut(withDuration: 0.9),
            ]),
            SKAction.removeFromParent(),
        ]))
    }

    // MARK: Toucher : servir plus vite

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let p = touch.location(in: self)
        var best: CustomerNode?
        var bestDistance: CGFloat = 55
        for slot in slots {
            guard let c = slot.customer, c.phase == .waiting, let parent = c.parent else { continue }
            let cp = convert(c.position, from: parent)
            let d = hypot(cp.x - p.x, cp.y - p.y)
            if d < bestDistance {
                best = c
                bestDistance = d
            }
        }
        best?.boost()
    }
}
