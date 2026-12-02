# StreetBout（プロトタイプ）

横向き1対1の押し出し格闘ゲーム。SwiftUI + SpriteKit、外部アセットなし（全て矩形描画）。

## 遊び方
- 左下: ◀ ▶ で移動
- 右: PUNCH▲/▼（上段/下段パンチ）、GUARD▲/▼（押している間ガード）
- パンチと**同じ高さのガード**で防御。外れるとヒットし相手を押し込める
- 相手を画面端のマンホールまで押し出すと1ラウンド獲得、3本先取で勝利
- CPUはラウンドが進むほど反応（ガード）精度が上がる

## ビルド（Mac + Xcode 15 以上）
```sh
brew install xcodegen
cd StreetBout
xcodegen            # StreetBout.xcodeproj を生成
open StreetBout.xcodeproj
```
Xcodeで実機/シミュレータを選び Run。実機は Signing & Capabilities で Apple ID（無料）を選択。

XcodeGenを使わない場合: Xcodeで「iOS > App（SwiftUI）」を新規作成し、`StreetBout/*.swift` を追加、デフォルトの App/ContentView ファイルを削除、Deployment Target を iOS 16、向きを Landscape のみに設定。

## 構成
| ファイル | 役割 |
|---|---|
| `StreetBoutApp.swift` | エントリポイント、SpriteView |
| `GameScene.swift` | ステージ、入力、判定、ラウンド進行 |
| `Fighter.swift` | 見た目と状態機械（idle/punching/guarding/stunned/falling） |
| `CPUBrain.swift` | CPU AI |

## 調整パラメータ（`GameScene` 先頭の static let）
`reach`（届く距離）、`knockback`（押し込み量）、`walkSpeed`、`winsNeeded`。
`Fighter` の `strikeStartup` / `punchTotal` でパンチの速さを変更。
