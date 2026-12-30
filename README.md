![KuroPaw — デスクトップでマウスを追いかける黒猫](docs/kuropaw.gif)

KuroPawは、デスクトップで黒猫がマウスを追いかけるアプリです。手を止めると、猫はその場で座り、やがて丸くなって眠ります。猫の下にあるボタンや文字もそのままクリックできます。

[**Mac版 1.0.4をダウンロード**](https://github.com/Twil3akine/KuroPaw/releases/latest/download/KuroPaw-macOS-arm64.zip)<br>macOS 14以降・Appleシリコン

[**Windows試用版をダウンロード**](https://github.com/Twil3akine/KuroPaw/releases/download/v1.0.4-windows.1/KuroPaw-Windows-x64.zip)<br>Windows 11・x64

[Macで使う](#mac) · [Windowsで使う](#windows) · [設定](#settings)

<a id="windows-demo"></a>

## Windows版の動き

<p align="center">
  <img src="docs/windows-demo.gif" width="448" alt="黒猫が金色の毛糸玉を追いかけ、左右の前足でタッチし、一回転してから座って眠る様子">
</p>

黒猫が毛糸玉を追いかけ、クリックで前足を出し、スクロールでころんと転がります。最後は毛糸玉のそばでお昼寝です。

[Windows版 Preview 1](https://github.com/Twil3akine/KuroPaw/releases/tag/v1.0.4-windows.1)を[Windows Server 2025で録画](https://github.com/Twil3akine/KuroPaw/actions/runs/52721902480)した約17秒のGIFです。マウス操作は自動で再現しました。

<details>
<summary>肉球に切り替える（約20秒）</summary>

<p align="center">
  <img src="docs/windows-settings.gif" width="760" alt="Windowsの設定画面で金色の毛糸玉からピンクの肉球に切り替え、最後に目を白、毛糸玉を黒にする操作">
</p>

目の色とポインタの色は別々に選べます。設定画面に猫やポインタが重なる間は、操作の邪魔にならないように猫だけが隠れます。

</details>

<details>
<summary>毛糸玉をドラッグ（約10秒）</summary>

<p align="center">
  <img src="docs/windows-drag.gif" width="432" alt="白い目の黒猫が前足を伸ばして黒い毛糸玉をつかみ、ドラッグに合わせて体の向きを変える様子">
</p>

</details>

[ポーズと色見本](docs/windows-poses.png) · [設定画面](docs/windows-settings.png) · [操作一覧](#play)

<a id="mac"></a>

## Macで使う

1. [Mac版のZIP](https://github.com/Twil3akine/KuroPaw/releases/latest/download/KuroPaw-macOS-arm64.zip)を展開し、`KuroPaw.app` を「アプリケーション」フォルダに移します。自分だけで使う場合は `~/Applications` に置いても構いません。
2. KuroPawを開きます。[Raycast](https://manual.raycast.com/applications)から起動する場合は `KuroPaw` と入力し、アプリを選んでReturnキーを押します。
3. 初回は設定画面が開きます。Mac版の初期設定は金色の点です。「ポインタ」で「毛糸玉」を選ぶと、金色の毛糸玉に変わります。

> Mac版はアドホック署名で、Appleの公証は受けていません。初回起動時に警告が表示されたら、[Appleの案内](https://support.apple.com/ja-jp/102445)をご確認ください。

[1.0.4の変更点](https://github.com/Twil3akine/KuroPaw/releases/tag/v1.0.4) · [Mission Controlで矢印が重なるとき](#animated-arrow)

<details>
<summary>以前のバージョンから更新するには</summary>

メニューバーの猫をクリックして「終了」を選び、今のアプリを新しい `KuroPaw.app` に置き換えます。設定はそのまま引き継がれます。

1.0.4ではMission Controlでデスクトップを選ぶ間も猫と毛糸玉が見えるようになりました。設定画面の行間を広げ、音量を変えずに効果音をオン・オフできるようにしました。

</details>

<a id="windows"></a>

## Windowsで使う

1. [Windows試用版のZIP](https://github.com/Twil3akine/KuroPaw/releases/download/v1.0.4-windows.1/KuroPaw-Windows-x64.zip)を右クリックし、「すべて展開」を選びます。インストールは不要です。
2. 展開したフォルダーで `KuroPaw.exe` を開きます。`KuroPaw.exe.config` は同じフォルダーに置いてください。
3. 初回に開く設定画面で「ポインタ」を「標準」から「毛糸玉」に切り替えます。Windowsのカーソルを使う場合は「標準」のままにします。

[上のGIF](#windows-demo)では金色の毛糸玉を選び、「大きさ」を112 px、「猫との距離」を10 px、「お昼寝まで」を5秒にしています。

> Windows試用版にはコード署名がないため、起動時に警告が表示されることがあります。[Windows Server 2025で起動と操作を確認](https://github.com/Twil3akine/KuroPaw/actions/runs/52701434349)しました。Windows 11の実機での音の聞こえ方、複数画面での追従、カーソルの重なりは未確認です。

<details>
<summary>Windows版を削除するには</summary>

KuroPawを終了し、展開したフォルダーを削除します。設定も消す場合は `%LOCALAPPDATA%\KuroPaw\settings.xml` を削除してください。

</details>

<a id="play"></a>

## 猫と遊ぶ

| マウスの操作 | 猫の動き |
| --- | --- |
| 動かして止める | 進んできた方向を向いたまま、約1秒で座り、約3秒で伏せます。 |
| 左・右クリック | ボタンに応じて片方の前足を出します。真後ろから見ると前足は体に隠れます。 |
| 中央クリック | 両方の前足を出します。 |
| ドラッグ | 両方の前足を伸ばしてつかみます。 |
| スクロール | スクロールの向きに合わせて転がります。 |
| 左右に何度も振る | びっくりして、さらに振るとひっくり返ります。 |

[追いかける様子](docs/follow.gif) · [クリックを5方向から見る](docs/click.gif) · [座って伏せる様子](docs/sit.gif)

### クリック音

左クリックで少し高い「ポッ」、右クリックで少し低い「ポコッ」と鳴ります。ダブルクリックでは2回、長押しでは押したときに1回だけです。猫が転がる音や鳴き声の途中でも、クリック音が聞こえます。

[クリック音のサンプル（MP3・約3秒）](https://raw.githubusercontent.com/Twil3akine/KuroPaw/v1.0.4/docs/clicks.mp3)では、左クリック、右クリック、左のダブルクリック、猫が転がっている間の右クリックを順に聞けます。

<a id="pointer"></a>

## ポインタを選ぶ

「点」「肉球」「毛糸玉」を選ぶと、通常のデスクトップでは元のカーソルが隠れます。**クリック位置は点・肉球・毛糸玉の中心です。** 「標準」を選ぶと、黒猫はそのままで元のカーソルに戻ります。

<p align="center">
  <img src="docs/pointers.png" width="560" alt="金色、ピンク、ミント、水色、紫、白、黒の点・肉球・毛糸玉を明るい背景と暗い背景で比較">
</p>

ポインタは金色、ピンク、ミント、水色、紫、白、黒の7色から選べます。猫の目とは別に色を決められます。

### 毛糸玉の動き

毛糸玉はマウスに合わせて転がり、糸が猫の後ろになびきます。マウスを止めた後に揺れるのは糸の先だけです。すばやく動かすほど揺れが大きくなり、約0.4秒で[止めたときの向き](docs/yarn.gif)に落ち着きます。

<p align="center">
  <img src="docs/sway.gif" width="480" alt="マウスをゆっくり動かしたときと、すばやく動かしたときの糸先の揺れの違い">
</p>

### 猫との距離

「ポインタの色」の下に「猫との距離」があります。スライダーを左に動かすと猫が近づき、右に動かすと離れます。追加する余白は0〜72、初期値は4です。単位はMac版がpt、Windows版がpxです。

<p align="center">
  <img src="docs/spacing.png" width="624" alt="猫の大きさを90 ptにそろえ、距離を左から0 pt、24 pt、72 ptにした例">
</p>

猫の大きさや向き、画面の端までの距離によって、見た目の間隔は変わります。Windows版では画面の表示倍率に合わせて大きさと距離を調整します。Mac版は以前の「間隔」の設定を引き継ぎます。

<a id="settings"></a>

## 設定と一時停止

Macではメニューバー、Windowsではタスクバーの通知領域に猫のアイコンがあります。見つからないときはKuroPawをもう一度開いてください。

- **左クリック**で設定を開きます。アプリを終了するには右下の「終了」を押します。
- **右クリック**で一時停止すると、猫が隠れて音が止まり、元のカーソルに戻ります。もう一度右クリックすると再開します。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/settings-dark.png">
    <img src="docs/settings-light.png" width="336" alt="Macの設定画面。猫の見た目、ポインタ、効果音と動作を変更できます。">
  </picture>
</p>

- **猫の見た目**　目の色は金色、若葉色、空色、白の4色です。猫の大きさ、影、白い縁取りも変えられます。[ポインタの色や猫との距離](#pointer)も調整できます。
- **効果音**　チェックを外すとすべての効果音が止まり、入れ直すと前の音量に戻ります。0%からオンにすると初期音量の30%に戻ります。スライダーから指を離すと鳴き声を試聴できます。パソコン全体の音量は変わりません。
- **お昼寝まで**　初期設定は10秒です。「眠らない」を選んでも、猫は座ったり伏せたりします。
- **動きを控えめに**　猫が歩いたり転がったりせずにマウスについてきます。毛糸玉の回転と糸の揺れも止まります。
- **スクショに写す**　初期設定はオフです。オンにすると、画面全体や選択範囲のスクリーンショットに猫とポインタが写ります。ほかのアプリのウインドウだけを撮る場合は対象外です。

> **録画や画面共有で猫を隠したいときは、事前に一時停止してください。** 「スクショに写す」をオフにしても、[画面共有や一部の撮影アプリ](https://webrtc.googlesource.com/src/%2B/218dbfd72225e2d2f95db5922f2e0854dd816ccf)には猫が映ることがあります。

<a id="animated-arrow"></a>

## Mission Controlで矢印が重なるときは

Mac版は[透明なウインドウ](Sources/Desktop.swift)に猫と毛糸玉を描き、[Mission Controlでも表示を続けます](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct/stationary)。デスクトップを選んでいる間は、macOSが元の矢印を再表示することがあります。

アニメーション付きの矢印を使っている場合は[専用版のZIP](https://github.com/Twil3akine/KuroPaw/releases/download/v1.0.4/KuroPaw-macOS-arm64-animated-arrow.zip)を選べます。通常版を終了し、展開したアプリと入れ替えてください。静止した矢印には効果がありません。

専用版では「点」「肉球」「毛糸玉」を使う間、[補助プログラム](Tools/CursorGuard.swift)がMac全体のアニメーション付き矢印を小さな点に差し替えます。「標準」に切り替えるか、KuroPawを一時停止・終了すると元の絵柄に戻ります。補助プログラムも強制終了して点が残った場合は、カーソルのテーマを適用し直してください。

## 仕組みとプライバシー

設定は端末内に保存します。マウスの操作履歴を記録したり、外部にデータを送ったりしません。ログイン時の自動起動も設定しません。

<details>
<summary>MacとWindowsでの描画とカーソルの制御</summary>

Mac版はSwiftとCore Graphicsで[猫](Sources/CatArt.swift)と[ポインタ](Sources/Pointer.swift)を描き、[マウスの移動やクリック、スクロール](Sources/Desktop.swift)に合わせて動かします。ほかのアプリの上でカーソルを隠すため、[Core Graphicsの機能](https://developer.apple.com/documentation/coregraphics/cgdisplayhidecursor%28_%3A%29)と[macOSの非公開設定](https://www.acheron.fail/posts/pixel-picker/)を併用しています。[この設定](Sources/SystemCursor.swift)はKuroPawの実行中だけ有効です。macOSの更新によっては、元のカーソルが表示されたままになることがあります。

[Windows版](Windows)はC#とWindows Forms、GDI+で[猫](Windows/CatArt.cs)と[ポインタ](Windows/PointerArt.cs)を描きます。標準以外のポインタを使う間だけ[補助プロセス](Windows/CursorGuard.cs)が[Windowsのカーソル](https://learn.microsoft.com/ja-jp/windows/win32/api/magnification/nf-magnification-magshowsystemcursor)を一時的に隠します。カーソルのテーマは変更しません。「スクショに写す」がオフのときは[Windowsの画面キャプチャ除外機能](https://learn.microsoft.com/ja-jp/windows/win32/api/winuser/nf-winuser-setwindowdisplayaffinity)を使います。撮影方法や環境によっては猫が映ることがあります。

</details>

<a id="build"></a>

## ソースからビルド

<details>
<summary>Mac版のビルドとテスト</summary>

Swift 6とmacOS SDKを含むXcodeまたはCommand Line Toolsが必要です。外部パッケージは使いません。

```sh
git clone https://github.com/Twil3akine/KuroPaw.git
cd KuroPaw
./build.sh
open build/KuroPaw.app
```

アニメーション付きの矢印向けに専用版を作るには `KUROPAW_ANIMATED_ARROW=1 ./build.sh` を実行します。

`./test.sh` で型チェックと[動作テスト](Tests/Checks.swift)を実行できます。テスト中は猫とポインタが一時的に表示されるため、Macにログインしてデスクトップを開いた状態で実行してください。

</details>

<details>
<summary>Windows版のビルドとテスト</summary>

[.NET SDK 10](https://dotnet.microsoft.com/download/dotnet/10.0)をインストールし、PowerShellで次のコマンドを実行します。アプリの実行には[Windows 11に付属する.NET Framework](https://learn.microsoft.com/ja-jp/dotnet/framework/install/on-windows-and-server)を使います。

```powershell
git clone https://github.com/Twil3akine/KuroPaw.git
Set-Location KuroPaw
dotnet build Windows/Tests/KuroPaw.Tests.csproj -c Release -warnaserror
.\Windows\Tests\bin\Release\net48\KuroPaw.Tests.exe
.\Windows\bin\Release\net48\KuroPaw.exe
```

[Windows版のテスト](Windows/Tests)では設定画面と猫が一時的に表示され、描画結果を `proof` フォルダーに保存します。[GitHub Actions](https://github.com/Twil3akine/KuroPaw/actions/workflows/windows.yml)からも実行できます。

</details>

## 参考にしたアプリと効果音

[Cat Cursor](https://www.catcursor.space/) と [Playground](https://play.catcursor.space/) を参考に、猫の姿や動きを独自に実装しました。KuroPawは非公式の個人プロジェクトです。[5種類の効果音](Resources)はSoundで生成し、長さと音量を調整しました。

[Mac版](#mac) · [Windows版](#windows) · [設定](#settings) · [ビルド](#build)
