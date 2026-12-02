import SpriteKit

enum Height {
    case high, low
}

/// 1人のファイター。見た目（矩形の組み合わせ）と状態機械を持つ。
final class Fighter: SKNode {
    enum Mode {
        case idle, punching, guarding, stunned, falling
    }

    // タイミング定数（秒）
    static let strikeStartup: TimeInterval = 0.10   // パンチ発生までの時間
    static let punchTotal: TimeInterval = 0.38      // パンチ全体の長さ
    static let highY: CGFloat = 44
    static let lowY: CGFloat = 22

    let facing: CGFloat            // +1: 右向き / -1: 左向き
    private(set) var mode: Mode = .idle
    private(set) var height: Height = .high

    /// 外部（入力 or CPU）が毎フレーム設定するガード意思
    var desiredGuard: Height?
    /// -1: 左 / 0: 停止 / +1: 右（ワールド座標）
    var moveDir: CGFloat = 0
    /// パンチ発生フレームで呼ばれる
    var onStrike: ((Fighter, Height) -> Void)?

    private var timer: TimeInterval = 0
    private var struck = false

    private let body: SKSpriteNode
    private let arm: SKSpriteNode
    private let shield: SKSpriteNode

    var canAct: Bool { mode == .idle || mode == .guarding }

    init(color: SKColor, facing: CGFloat) {
        self.facing = facing

        let container = SKSpriteNode(color: .clear, size: .zero)
        let legs = SKSpriteNode(color: color.withAlphaComponent(0.75), size: CGSize(width: 20, height: 22))
        legs.anchorPoint = CGPoint(x: 0.5, y: 0)
        let torso = SKSpriteNode(color: color, size: CGSize(width: 24, height: 24))
        torso.anchorPoint = CGPoint(x: 0.5, y: 0)
        torso.position = CGPoint(x: 0, y: 22)
        let head = SKSpriteNode(color: SKColor(red: 0.96, green: 0.80, blue: 0.62, alpha: 1),
                                size: CGSize(width: 16, height: 14))
        head.anchorPoint = CGPoint(x: 0.5, y: 0)
        head.position = CGPoint(x: 0, y: 46)
        let eye = SKSpriteNode(color: .black, size: CGSize(width: 3, height: 3))
        eye.position = CGPoint(x: 4, y: 7)
        head.addChild(eye)
        container.addChild(legs)
        container.addChild(torso)
        container.addChild(head)
        self.body = container

        arm = SKSpriteNode(color: SKColor(red: 0.96, green: 0.80, blue: 0.62, alpha: 1),
                           size: CGSize(width: 30, height: 8))
        arm.anchorPoint = CGPoint(x: 0, y: 0.5)
        arm.position = CGPoint(x: 10, y: Fighter.highY)
        arm.isHidden = true

        shield = SKSpriteNode(color: .white, size: CGSize(width: 6, height: 18))
        shield.position = CGPoint(x: 18, y: Fighter.highY)
        shield.isHidden = true

        super.init()
        addChild(body)
        addChild(arm)
        addChild(shield)
        xScale = facing
        zPosition = 10
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) is not supported") }

    // MARK: - Actions

    func punch(_ h: Height) {
        guard canAct else { return }
        mode = .punching
        height = h
        timer = 0
        struck = false
        refresh()
    }

    func stun(_ duration: TimeInterval) {
        guard mode != .falling else { return }
        mode = .stunned
        timer = duration
        refresh()
    }

    func fall() {
        mode = .falling
        refresh()
    }

    func reset(x: CGFloat, y: CGFloat) {
        removeAllActions()
        position = CGPoint(x: x, y: y)
        alpha = 1
        yScale = 1
        mode = .idle
        desiredGuard = nil
        moveDir = 0
        timer = 0
        refresh()
    }

    // MARK: - Update

    func update(dt: TimeInterval) {
        switch mode {
        case .punching:
            timer += dt
            if !struck && timer >= Fighter.strikeStartup {
                struck = true
                onStrike?(self, height)
            }
            if mode == .punching && timer >= Fighter.punchTotal {
                mode = .idle
            }
        case .stunned:
            timer -= dt
            if timer <= 0 { mode = .idle }
        case .idle, .guarding:
            if let g = desiredGuard {
                mode = .guarding
                height = g
            } else {
                mode = .idle
            }
        case .falling:
            break
        }
        refresh()
    }

    private func refresh() {
        arm.isHidden = (mode != .punching)
        arm.position.y = height == .high ? Fighter.highY : Fighter.lowY
        shield.isHidden = (mode != .guarding)
        shield.position.y = height == .high ? Fighter.highY : Fighter.lowY
        body.alpha = (mode == .stunned) ? 0.55 : 1.0
    }

    /// 被弾・ガード時のエフェクト用に、打点（ワールド座標）を返す
    func hitPoint(_ h: Height) -> CGPoint {
        CGPoint(x: position.x + facing * 14,
                y: position.y + (h == .high ? Fighter.highY : Fighter.lowY))
    }
}
