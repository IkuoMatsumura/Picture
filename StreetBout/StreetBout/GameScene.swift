import SpriteKit

final class GameScene: SKScene {
    enum Phase { case ready, fighting, roundOver, matchOver }

    // 論理画面 700x320（横向き）
    static let sceneSize = CGSize(width: 700, height: 320)
    static let fieldMin: CGFloat = 90      // 左マンホール位置
    static let fieldMax: CGFloat = 610     // 右マンホール位置
    static let groundY: CGFloat = 150
    static let reach: CGFloat = 64         // パンチが届く距離
    static let minGap: CGFloat = 44        // これ以上は近づけない
    static let walkSpeed: CGFloat = 110
    static let knockback: CGFloat = 26
    static let advance: CGFloat = 12
    static let winsNeeded = 3

    static func make() -> GameScene {
        let s = GameScene(size: sceneSize)
        s.scaleMode = .aspectFit
        return s
    }

    private let player = Fighter(color: SKColor(red: 0.20, green: 0.45, blue: 0.95, alpha: 1), facing: 1)
    private let cpu = Fighter(color: SKColor(red: 0.90, green: 0.25, blue: 0.25, alpha: 1), facing: -1)
    private let brain = CPUBrain()

    private var phase: Phase = .ready
    private var playerWins = 0
    private var cpuWins = 0

    private let scoreLabel = SKLabelNode(fontNamed: "Courier-Bold")
    private let messageLabel = SKLabelNode(fontNamed: "Courier-Bold")

    private var held = Set<String>()
    private var touchButtons = [UITouch: String]()
    private var buttonNodes = [String: SKNode]()
    private var lastTime: TimeInterval = 0

    // MARK: - Setup

    override func didMove(to view: SKView) {
        view.isMultipleTouchEnabled = true
        backgroundColor = SKColor(red: 0.45, green: 0.75, blue: 0.95, alpha: 1)
        removeAllChildren()
        buildStage()
        buildButtons()
        buildHUD()

        for f in [player, cpu] {
            addChild(f)
            f.onStrike = { [weak self] attacker, h in self?.resolveStrike(attacker: attacker, height: h) }
        }
        resetPositions()
        showMessage("STREET BOUT\nTAP TO START")
    }

    private func buildStage() {
        let size = GameScene.sceneSize
        // 背景の建物
        var x: CGFloat = 0
        while x < size.width {
            let w = CGFloat.random(in: 44...80)
            let h = CGFloat.random(in: 50...110)
            let b = SKSpriteNode(color: SKColor(white: CGFloat.random(in: 0.35...0.55), alpha: 1),
                                 size: CGSize(width: w, height: h))
            b.anchorPoint = CGPoint(x: 0, y: 0)
            b.position = CGPoint(x: x, y: 175)
            b.zPosition = 0
            addChild(b)
            x += w + 4
        }
        // 道路
        let road = SKSpriteNode(color: SKColor(white: 0.30, alpha: 1), size: CGSize(width: size.width, height: 55))
        road.anchorPoint = CGPoint(x: 0, y: 0)
        road.position = CGPoint(x: 0, y: 120)
        road.zPosition = 1
        addChild(road)
        // 中央線
        var lx: CGFloat = 10
        while lx < size.width {
            let dash = SKSpriteNode(color: SKColor(white: 0.85, alpha: 1), size: CGSize(width: 24, height: 3))
            dash.anchorPoint = CGPoint(x: 0, y: 0.5)
            dash.position = CGPoint(x: lx, y: 128)
            dash.zPosition = 2
            addChild(dash)
            lx += 48
        }
        // マンホール
        for mx in [GameScene.fieldMin, GameScene.fieldMax] {
            let hole = SKSpriteNode(color: .black, size: CGSize(width: 56, height: 12))
            hole.position = CGPoint(x: mx, y: GameScene.groundY - 2)
            hole.zPosition = 3
            addChild(hole)
        }
        // 下部の操作パネル
        let panel = SKSpriteNode(color: SKColor(white: 0.08, alpha: 1), size: CGSize(width: size.width, height: 120))
        panel.anchorPoint = CGPoint(x: 0, y: 0)
        panel.zPosition = 20
        addChild(panel)
    }

    private func buildButtons() {
        func make(_ name: String, _ title: String, _ pos: CGPoint, _ color: SKColor) {
            let node = SKNode()
            node.name = "btn_" + name
            node.position = pos
            node.zPosition = 30
            let shape = SKShapeNode(rectOf: CGSize(width: 78, height: 50), cornerRadius: 8)
            shape.fillColor = color
            shape.strokeColor = .white
            shape.lineWidth = 2
            node.addChild(shape)
            let label = SKLabelNode(fontNamed: "Courier-Bold")
            label.text = title
            label.fontSize = 14
            label.fontColor = .white
            label.verticalAlignmentMode = .center
            node.addChild(label)
            addChild(node)
            buttonNodes[name] = node
        }
        let move = SKColor(white: 0.30, alpha: 1)
        let atk = SKColor(red: 0.75, green: 0.20, blue: 0.20, alpha: 1)
        let grd = SKColor(red: 0.20, green: 0.40, blue: 0.75, alpha: 1)
        make("left", "◀", CGPoint(x: 60, y: 60), move)
        make("right", "▶", CGPoint(x: 150, y: 60), move)
        make("punchHigh", "PUNCH▲", CGPoint(x: 530, y: 92), atk)
        make("punchLow", "PUNCH▼", CGPoint(x: 530, y: 34), atk)
        make("guardHigh", "GUARD▲", CGPoint(x: 622, y: 92), grd)
        make("guardLow", "GUARD▼", CGPoint(x: 622, y: 34), grd)
    }

    private func buildHUD() {
        scoreLabel.fontSize = 20
        scoreLabel.fontColor = .white
        scoreLabel.position = CGPoint(x: GameScene.sceneSize.width / 2, y: 290)
        scoreLabel.zPosition = 40
        addChild(scoreLabel)

        messageLabel.fontSize = 26
        messageLabel.fontColor = .yellow
        messageLabel.numberOfLines = 0
        messageLabel.horizontalAlignmentMode = .center
        messageLabel.verticalAlignmentMode = .center
        messageLabel.position = CGPoint(x: GameScene.sceneSize.width / 2, y: 230)
        messageLabel.zPosition = 40
        addChild(messageLabel)
        updateScore()
    }

    private func updateScore() {
        scoreLabel.text = "YOU \(playerWins) - \(cpuWins) CPU"
    }

    private func showMessage(_ text: String, duration: TimeInterval? = nil) {
        messageLabel.removeAllActions()
        messageLabel.text = text
        messageLabel.alpha = 1
        if let d = duration {
            messageLabel.run(.sequence([.wait(forDuration: d), .fadeOut(withDuration: 0.2)]))
        }
    }

    // MARK: - Round flow

    private func resetPositions() {
        let mid = (GameScene.fieldMin + GameScene.fieldMax) / 2
        player.reset(x: mid - 70, y: GameScene.groundY)
        cpu.reset(x: mid + 70, y: GameScene.groundY)
        brain.reset()
    }

    private func startRound() {
        resetPositions()
        brain.reactChance = min(0.35 + 0.12 * Double(playerWins + cpuWins), 0.8)
        phase = .fighting
        showMessage("FIGHT!", duration: 0.8)
    }

    private func startMatch() {
        playerWins = 0
        cpuWins = 0
        updateScore()
        startRound()
    }

    private func endRound(loser: Fighter) {
        guard phase == .fighting else { return }
        phase = .roundOver
        loser.fall()
        loser.run(.group([
            .moveBy(x: 0, y: -50, duration: 0.6),
            .fadeOut(withDuration: 0.6),
            .scaleY(to: 0.4, duration: 0.6)
        ]))

        let playerWon = (loser === cpu)
        if playerWon { playerWins += 1 } else { cpuWins += 1 }
        updateScore()
        showMessage(playerWon ? "ROUND WIN!" : "ROUND LOST")

        run(.sequence([
            .wait(forDuration: 1.8),
            .run { [weak self] in
                guard let self else { return }
                if self.playerWins >= GameScene.winsNeeded {
                    self.phase = .matchOver
                    self.showMessage("YOU WIN!\nTAP TO RESTART")
                } else if self.cpuWins >= GameScene.winsNeeded {
                    self.phase = .matchOver
                    self.showMessage("YOU LOSE...\nTAP TO RESTART")
                } else {
                    self.startRound()
                }
            }
        ]))
    }

    // MARK: - Combat

    private func opponent(of f: Fighter) -> Fighter { f === player ? cpu : player }

    private func resolveStrike(attacker: Fighter, height: Height) {
        guard phase == .fighting else { return }
        let defender = opponent(of: attacker)
        let dist = abs(defender.position.x - attacker.position.x)
        guard dist <= GameScene.reach, defender.mode != .falling else { return }  // 空振り

        // ガード成功: 同じ高さでガードしている
        if defender.mode == .guarding && defender.height == height {
            attacker.stun(0.30)
            spark(at: defender.hitPoint(height), color: .white)
            return
        }

        // ヒット: 相手を押し込む
        defender.stun(0.30)
        spark(at: defender.hitPoint(height), color: .yellow)

        let dir = attacker.facing
        let newX = defender.position.x + dir * GameScene.knockback
        let advanced = attacker.position.x + dir * GameScene.advance
        attacker.position.x = min(max(advanced, GameScene.fieldMin + 8), GameScene.fieldMax - 8)

        if newX < GameScene.fieldMin || newX > GameScene.fieldMax {
            defender.position.x = min(max(newX, GameScene.fieldMin), GameScene.fieldMax)
            endRound(loser: defender)
        } else {
            defender.position.x = newX
        }
    }

    private func spark(at p: CGPoint, color: SKColor) {
        for i in 0..<4 {
            let s = SKSpriteNode(color: color, size: CGSize(width: 6, height: 6))
            s.position = p
            s.zPosition = 15
            addChild(s)
            let angle = CGFloat(i) * .pi / 2 + .pi / 4
            s.run(.sequence([
                .group([.moveBy(x: cos(angle) * 14, y: sin(angle) * 14, duration: 0.15),
                        .fadeOut(withDuration: 0.15)]),
                .removeFromParent()
            ]))
        }
    }

    // MARK: - Update loop

    override func update(_ currentTime: TimeInterval) {
        let dt: TimeInterval = lastTime == 0 ? 0 : min(currentTime - lastTime, 1.0 / 20.0)
        lastTime = currentTime

        if phase == .fighting {
            var dir: CGFloat = 0
            if held.contains("left") { dir -= 1 }
            if held.contains("right") { dir += 1 }
            player.moveDir = dir
            if held.contains("guardHigh") {
                player.desiredGuard = .high
            } else if held.contains("guardLow") {
                player.desiredGuard = .low
            } else {
                player.desiredGuard = nil
            }
            brain.update(dt: dt, me: cpu, foe: player, reach: GameScene.reach)
        } else {
            player.moveDir = 0
            cpu.moveDir = 0
            player.desiredGuard = nil
            cpu.desiredGuard = nil
        }

        player.update(dt: dt)
        cpu.update(dt: dt)
        move(player, dt: dt)
        move(cpu, dt: dt)
    }

    private func move(_ f: Fighter, dt: TimeInterval) {
        guard phase == .fighting, f.canAct, f.moveDir != 0 else { return }
        let other = opponent(of: f)
        let oldX = f.position.x
        var x = oldX + f.moveDir * GameScene.walkSpeed * CGFloat(dt)
        x = min(max(x, GameScene.fieldMin + 8), GameScene.fieldMax - 8)
        let oldDist = abs(oldX - other.position.x)
        let newDist = abs(x - other.position.x)
        if newDist < GameScene.minGap && newDist < oldDist { return }  // めり込み防止
        f.position.x = x
    }

    // MARK: - Touch

    private func buttonName(at p: CGPoint) -> String? {
        for node in nodes(at: p) {
            var n: SKNode? = node
            while let c = n {
                if let name = c.name, name.hasPrefix("btn_") { return String(name.dropFirst(4)) }
                n = c.parent
            }
        }
        return nil
    }

    private func press(_ name: String) {
        held.insert(name)
        buttonNodes[name]?.alpha = 0.6
        guard phase == .fighting else { return }
        switch name {
        case "punchHigh": player.punch(.high)
        case "punchLow": player.punch(.low)
        default: break
        }
    }

    private func release(_ name: String) {
        held.remove(name)
        buttonNodes[name]?.alpha = 1
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if phase == .ready || phase == .matchOver {
            startMatch()
            return
        }
        for t in touches {
            if let name = buttonName(at: t.location(in: self)) {
                touchButtons[t] = name
                press(name)
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            if let name = touchButtons.removeValue(forKey: t) { release(name) }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }
}
