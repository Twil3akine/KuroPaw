![KuroPaw — 金色の毛糸玉を追いかける黒猫](docs/kuropaw.gif)

<p align="center">
  <a href="https://github.com/Twil3akine/KuroPaw/releases/latest/download/KuroPaw-macOS-arm64.zip"><strong>Mac版をダウンロード</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/Twil3akine/KuroPaw/releases/tag/v1.0.3">1.0.3の変更点</a>
  &nbsp; · &nbsp; <a href="#build">ソースからビルド</a>
</p>

KuroPawは黒猫がデスクトップでマウスを追いかけるMacアプリです。マウスを止めると、猫はその場で座り、やがて丸くなって眠ります。猫がボタンや文字に重なっても、そのままクリックできます。

## はじめに

配布版はmacOS 14以降を搭載したAppleシリコンのMac用です。

1. [ZIPファイル](https://github.com/Twil3akine/KuroPaw/releases/latest/download/KuroPaw-macOS-arm64.zip)を展開し、`KuroPaw.app` を「アプリケーション」フォルダに移します。自分だけで使う場合は `~/Applications` に置いても構いません。
2. KuroPawを開きます。[Raycast](https://manual.raycast.com/applications)をお使いの場合は、`KuroPaw` と入力してアプリを選び、Returnキーを押します。
3. 初回は設定画面が開きます。上のアニメーションと同じ見た目にするには、「ポインタ」で「毛糸玉」、「ポインタの色」で「金色」を選び、「猫との距離」を10 ptにします。

**以前のバージョンから更新する場合**は、メニューバーの猫をクリックして「終了」を選び、今のアプリを新しい `KuroPaw.app` に置き換えてください。設定はそのまま引き継がれます。

> 配布版はアドホック署名で、Appleの公証は受けていません。初回起動時にmacOSが警告を表示する場合があります。[Appleの案内](https://support.apple.com/ja-jp/102445)をご確認ください。

## 猫と遊ぶ

| マウスの操作 | 猫の動き |
| --- | --- |
| 動かして止める | 進んできた方向を向いたまま、約1秒で座り、約3秒で伏せます。 |
| 左右のボタンをクリックする | ボタンに応じて片方の前足を出します。背中を向けているときは前足が体に隠れます。 |
| 中央ボタンをクリックする | 両方の前足を出します。 |
| ドラッグする | 両方の前足を伸ばしてつかみます。 |
| スクロールする | スクロールの向きに合わせて転がります。 |
| 左右に何度も振る | びっくりして、さらに振るとひっくり返ります。 |

[追いかける様子](docs/follow.gif) ・ [クリックを5方向から見る](docs/click.gif) ・ [座って伏せる様子](docs/sit.gif)

### クリック音

左クリックでは少し高い「ポッ」、右クリックでは少し低い「ポコッ」という音が鳴ります。ダブルクリックでは2回、長押しでは押したときに1回だけです。猫が転がる音や鳴き声の途中でも、クリック音が聞こえます。

[クリック音のサンプル（MP3・約3秒）](https://raw.githubusercontent.com/Twil3akine/KuroPaw/v1.0.3/docs/clicks.mp3)では、左クリック、右クリック、左のダブルクリック、猫が転がっている間の右クリックを順に聞けます。

## ポインタを選ぶ

「点」「肉球」「毛糸玉」を選ぶと、普段のデスクトップではMacのカーソルが隠れます。**クリック位置はどの形でも中心です。**

初期設定は金色の点です。ポインタの色は猫の目の色とは別に、金色、ピンク、ミント、水色、紫、白、黒の7色から選べます。「標準」を選ぶと、猫を表示したままMacのカーソルに戻せます。

<p align="center">
  <img src="docs/pointers.png" width="560" alt="点・肉球・毛糸玉の全7色を、明るい背景と暗い背景で比較">
</p>

### 毛糸玉の動き

毛糸玉はマウスに合わせて転がり、糸が猫の後ろになびきます。マウスを止めた後に揺れるのは糸の先だけです。すばやく動かすほど揺れが大きくなり、約0.4秒で[止めたときの向き](docs/yarn.gif)に落ち着きます。

<p align="center">
  <img src="docs/sway.gif" width="480" alt="左はゆっくり、右はすばやくマウスを動かして止めたときの糸先の揺れ">
</p>

### 猫との距離

メニューバーの猫をクリックすると、「ポインタの色」の下に「猫との距離」があります。スライダを左に動かすと猫が近づき、右に動かすと離れます。0〜72 ptの範囲で調整でき、初期値は4 ptです。以前の「間隔」の設定も引き継がれます。

<p align="center">
  <img src="docs/spacing.png" width="624" alt="猫の大きさを90 ptにそろえ、猫との距離を左から0 pt、24 pt、72 ptにした例">
</p>

数値は猫とポインタの間に追加する余白です。猫の大きさや向き、画面の端までの距離によって、見た目の間隔は変わります。

## 設定と一時停止

メニューバーの猫をクリックすると設定が開きます。アイコンが見つからないときは、FinderやRaycastからもう一度KuroPawを開いてください。アプリを閉じるには設定画面の右下にある「終了」をクリックします。

| 設定 | できること |
| --- | --- |
| 目の色・大きさ | 目の色を4色から選び、猫の大きさを調整できます。影や白い縁取りも切り替えられます。 |
| 効果音 | 初期音量は30%です。スライダから指を離すと鳴き声を試聴できます。0%で消音になり、Macの音量は変わりません。 |
| お昼寝まで | 初期設定は10秒です。「眠らない」を選んでも、猫は座ったり伏せたりします。 |
| 動きを控えめに | 猫が歩いたり転がったりせずにマウスについてきます。毛糸玉の回転と糸の揺れも止まります。 |
| スクショに写す | 初期設定はオフです。オンにすると、画面全体や選択範囲のスクリーンショットに猫とポインタが写ります。ほかのアプリのウインドウだけを撮る場合は対象外です。 |

「スクショに写す」をオフにしても、[画面共有や一部の撮影アプリ](https://webrtc.googlesource.com/src/%2B/218dbfd72225e2d2f95db5922f2e0854dd816ccf)には猫が映ることがあります。**録画や画面共有の前に猫を隠すには、メニューバーの猫を右クリックしてください。** 一時停止すると猫が隠れて効果音が止まり、元のカーソルに戻ります。もう一度右クリックすると再開します。

<a id="build"></a>

## ソースからビルド

Swift 6とmacOS SDKを含むXcodeまたはCommand Line Toolsが必要です。外部パッケージは使いません。

```sh
git clone https://github.com/Twil3akine/KuroPaw.git
cd KuroPaw
./build.sh
open build/KuroPaw.app
```

`./test.sh` で型チェックと[動作テスト](Tests/Checks.swift)を実行できます。テスト中は猫とポインタが一時的に表示されるため、Macにログインしてデスクトップを開いた状態で実行してください。

## 仕組みとプライバシー

[猫](Sources/CatArt.swift)と[ポインタ](Sources/Pointer.swift)をSwiftとCore Graphicsで描き、[マウスの移動やクリック、スクロール](Sources/Desktop.swift)に合わせて動かします。設定はMac内に保存します。外部にデータを送信せず、ログイン時の自動起動も設定しません。

### デスクトップを選ぶ画面で標準の矢印が見えるのはなぜですか？

KuroPawはMacのカーソルを隠し、猫とポインタを[透明なウインドウ](Sources/Desktop.swift)に描いています。このウインドウは[Mission Controlを開くと隠れる設定](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct/transient)です。デスクトップの一覧では猫や毛糸玉が消え、標準の矢印が見えることがあります。

ほかのアプリの上でカーソルを隠すため、[Core Graphicsの機能](https://developer.apple.com/documentation/coregraphics/cgdisplayhidecursor%28_%3A%29)と[macOSの非公開設定](https://www.acheron.fail/posts/pixel-picker/)を併用しています。[この設定](Sources/SystemCursor.swift)はKuroPawの実行中だけ有効です。macOSの更新によっては、元のカーソルが表示されたままになることがあります。

## 参考にしたアプリと効果音

[Cat Cursor](https://www.catcursor.space/) と [Playground](https://play.catcursor.space/) を参考に、猫の姿や動きを独自に実装しました。KuroPawは非公式の個人プロジェクトです。[5種類の効果音](Resources)はSoundで生成し、長さと音量を調整しました。
