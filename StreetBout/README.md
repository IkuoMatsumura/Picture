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

## Windowsのみの場合（GitHub Actions + Sideloadly）
1. GitHub の **Actions** タブで `Build unsigned IPA` を実行（push でも自動実行）。
2. 完了後、Artifacts から `StreetBout-unsigned-ipa` をダウンロードして zip を展開（`StreetBout.ipa`）。
3. Windows に iTunes と iCloud（Apple公式サイト版）をインストールし、**Sideloadly**（公式サイト）を起動。
4. iPhone を USB 接続し、`StreetBout.ipa` をドラッグ → Apple ID（無料）を入力 → Start。
5. iPhone の 設定 > 一般 > VPNとデバイス管理 で開発元を「信頼」、必要なら 設定 > プライバシーとセキュリティ > デベロッパモード を ON。
6. 署名は7日で失効するため、再度 Sideloadly でインストールし直す。

ビルドが失敗した場合は Artifacts の `build-log` を確認（またはその内容を共有）。
