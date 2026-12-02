import SpriteKit

/// 簡易CPU。接近 → ランダム攻撃/ガード、相手のパンチに確率で反応してガードする。
final class CPUBrain {
    /// 相手のパンチに反応してガードを合わせる確率（0〜1）
    var reactChance: Double = 0.35

    private var thinkTimer: TimeInterval = 0.5
    private var guardTimer: TimeInterval = 0
    private var reactedToCurrentPunch = false

    func reset() {
        thinkTimer = 0.6
        guardTimer = 0
        reactedToCurrentPunch = false
    }

    func update(dt: TimeInterval, me: Fighter, foe: Fighter, reach: CGFloat) {
        let dist = abs(foe.position.x - me.position.x)

        // ガード保持時間の管理
        if guardTimer > 0 {
            guardTimer -= dt
            if guardTimer <= 0 { me.desiredGuard = nil }
        }

        // 相手のパンチに反応
        if foe.mode == .punching {
            if !reactedToCurrentPunch {
                reactedToCurrentPunch = true
                if dist <= reach + 10, Double.random(in: 0..<1) < reactChance {
                    me.desiredGuard = foe.height
                    guardTimer = 0.45
                }
            }
        } else {
            reactedToCurrentPunch = false
        }

        // 一定間隔で行動を決定
        thinkTimer -= dt
        guard thinkTimer <= 0 else { return }
        thinkTimer = Double.random(in: 0.25...0.6)
        guard me.canAct else { return }

        let toward: CGFloat = foe.position.x > me.position.x ? 1 : -1

        if dist > reach - 8 {
            me.moveDir = toward
            thinkTimer = 0.15
            return
        }

        me.moveDir = 0
        let roll = Double.random(in: 0..<1)
        let h: Height = Bool.random() ? .high : .low
        switch roll {
        case ..<0.50:
            me.desiredGuard = nil
            guardTimer = 0
            me.punch(h)
        case ..<0.80:
            me.desiredGuard = h
            guardTimer = Double.random(in: 0.35...0.7)
        case ..<0.90:
            me.moveDir = -toward   // 少し下がる
            thinkTimer = 0.2
        default:
            break
        }
    }
}
