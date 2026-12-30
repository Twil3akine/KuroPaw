![KuroPaw — 金色の毛糸玉を追いかける黒猫](docs/kuropaw.gif)

<p align="center">
  <a href="https://github.com/Twil3akine/KuroPaw/releases/latest/download/KuroPaw-macOS-arm64.zip"><strong>Mac版をダウンロード</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/Twil3akine/KuroPaw/releases/download/v1.0.4-windows.1/KuroPaw-Windows-x64.zip"><strong>Windows試用版をダウンロード</strong></a>
  &nbsp; · &nbsp; <a href="#build">ソースからビルド</a>
</p>

KuroPawは、デスクトップで黒猫がマウスを追いかけるアプリです。マウスを止めると、猫はその場で座り、やがて丸くなって眠ります。猫がボタンや文字に重なっても、そのままクリックできます。

[Mac版1.0.4](https://github.com/Twil3akine/KuroPaw/releases/tag/v1.0.4)では、Mission Controlでデスクトップを選ぶ間も猫と毛糸玉が見えるようになりました。[設定画面](#settings)の行間を広げ、音量を変えずに効果音をオン・オフできるようにしました。

[Macで使う](#mac) ・ [Windowsで使う](#windows) ・ [設定と一時停止](#settings)

<a id="mac"></a>

## Macで使う

Appleシリコン搭載のMacとmacOS 14以降が必要です。アニメーション付きの矢印が毛糸玉に重なる場合は、[専用の配布版](#animated-arrow)もあります。

1. [ZIPファイル](https://github.com/Twil3akine/KuroPaw/releases/latest/download/KuroPaw-macOS-arm64.zip)を展開し、`KuroPaw.app` を「アプリケーション」フォルダに移します。自分だけで使う場合は `~/Applications` に置いても構いません。
2. KuroPawを開きます。[Raycast](https://manual.raycast.com/applications)をお使いの場合は、`KuroPaw` と入力してアプリを選び、Returnキーを押します。
3. 初回は設定画面が開きます。上のアニメーションと同じ見た目にするには、「ポインタ」で「毛糸玉」、「ポインタの色」で「金色」を選び、「猫との距離」を10 ptにします。

**以前のバージョンから更新する場合**は、メニューバーの猫をクリックして「終了」を選び、今のアプリを新しい `KuroPaw.app` に置き換えてください。設定はそのまま引き継がれます。

> 配布版はアドホック署名で、Appleの公証は受けていません。初回起動時にmacOSが警告を表示する場合があります。[Appleの案内](https://support.apple.com/ja-jp/102445)をご確認ください。

<a id="windows"></a>

## Windowsで使う

[Windows 11 x64向けの試用版](https://github.com/Twil3akine/KuroPaw/releases/tag/v1.0.4-windows.1)は、インストールせずに使えます。

1. [KuroPaw-Windows-x64.zip](https://github.com/Twil3akine/KuroPaw/releases/download/v1.0.4-windows.1/KuroPaw-Windows-x64.zip)を右クリックし、「すべて展開」を選びます。
2. 展開したフォルダーで `KuroPaw.exe` を開きます。`KuroPaw.exe.config` は同じフォルダーに置いてください。初回は設定画面が開きます。
3. 初期設定ではWindowsのカーソルが表示されます。毛糸玉に変えるには、「ポインタ」で「毛糸玉」を選びます。「標準」に戻すと、黒猫だけがWindowsのカーソルについてきます。

猫やポインタが設定画面に重なると、操作の邪魔にならないように猫だけが隠れます。設定画面を閉じるか、マウスを画面から離すと猫が戻ります。

タスクバーの通知領域にある猫を左クリックすると設定が開き、右クリックすると一時停止と再開を切り替えられます。アイコンが見つからないときは、もう一度 `KuroPaw.exe` を開いてください。アプリを終了するには、設定画面の「終了」を押します。

<p align="center">
  <img src="docs/windows-poses.png" width="640" alt="Windows版で描いた黒猫。上から立ち姿、クリック、座った姿、お昼寝、7色の毛糸玉。">
</p>

[Windows版の設定画面](docs/windows-settings.png)では、目の色とポインタの色を別々に選べます。大きさと距離は画面の表示倍率に合わせて調整されます。

**アンインストールするには**、KuroPawを終了し、展開したフォルダーを削除します。設定も消す場合は `%LOCALAPPDATA%\KuroPaw\settings.xml` を削除してください。

> Windows試用版にはコード署名がないため、起動時に警告が表示されることがあります。[GitHub Actions](https://github.com/Twil3akine/KuroPaw/actions/workflows/windows.yml)のWindows Server 2025で起動と操作を確認しました。Windows 11の実機での音の聞こえ方、複数画面での追従、カーソルの重なりは未確認です。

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

[クリック音のサンプル（MP3・約3秒）](https://raw.githubusercontent.com/Twil3akine/KuroPaw/v1.0.4/docs/clicks.mp3)では、左クリック、右クリック、左のダブルクリック、猫が転がっている間の右クリックを順に聞けます。

## ポインタを選ぶ

「点」「肉球」「毛糸玉」を選ぶと、通常のデスクトップでは元のカーソルが隠れます。**クリック位置は点・肉球・毛糸玉の中心です。**

Mac版の初期設定は金色の点、Windows版は標準カーソルです。ポインタの色は猫の目の色とは別に、金色、ピンク、ミント、水色、紫、白、黒の7色から選べます。「標準」を選ぶと、猫を表示したまま元のカーソルに戻せます。

<p align="center">
  <img src="docs/pointers.png" width="560" alt="点・肉球・毛糸玉の全7色を、明るい背景と暗い背景で比較">
</p>

### 毛糸玉の動き

毛糸玉はマウスに合わせて転がり、糸が猫の後ろになびきます。マウスを止めた後に揺れるのは糸の先だけです。すばやく動かすほど揺れが大きくなり、約0.4秒で[止めたときの向き](docs/yarn.gif)に落ち着きます。

<p align="center">
  <img src="docs/sway.gif" width="480" alt="左はゆっくり、右はすばやくマウスを動かして止めたときの糸先の揺れ">
</p>

### 猫との距離

設定画面の「ポインタの色」の下に「猫との距離」があります。スライダーを左に動かすと猫が近づき、右に動かすと離れます。範囲は0〜72、初期値は4です。単位はMac版がpt、Windows版がpxです。Mac版では以前の「間隔」の設定も引き継がれます。

<p align="center">
  <img src="docs/spacing.png" width="624" alt="猫の大きさを90 ptにそろえ、猫との距離を左から0 pt、24 pt、72 ptにした例">
</p>

数値は猫とポインタの間に追加する余白です。猫の大きさや向き、画面の端までの距離によって、見た目の間隔は変わります。

<a id="settings"></a>

## 設定と一時停止

設定を開くには、Macではメニューバーの猫を、[Windows](#windows)では通知領域の猫をクリックします。アイコンが見つからないときは、もう一度KuroPawを開いてください。アプリを閉じるには設定画面の右下にある「終了」をクリックします。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/settings-dark.png">
    <img src="docs/settings-light.png" width="336" alt="設定画面。猫の見た目、ポインタ、効果音と動作の順に設定できます。">
  </picture>
</p>

| 設定 | できること |
| --- | --- |
| 目の色・大きさ | 目の色を4色から選び、猫の大きさを調整できます。影や白い縁取りも切り替えられます。 |
| 効果音 | チェックを外すとすべての効果音が止まり、入れ直すと前の音量に戻ります。スライダーから指を離すと鳴き声を試聴できます。0%からオンにすると初期音量の30%に戻ります。パソコン全体の音量は変わりません。 |
| お昼寝まで | 初期設定は10秒です。「眠らない」を選んでも、猫は座ったり伏せたりします。 |
| 動きを控えめに | 猫が歩いたり転がったりせずにマウスについてきます。毛糸玉の回転と糸の揺れも止まります。 |
| スクショに写す | 初期設定はオフです。オンにすると、画面全体や選択範囲のスクリーンショットに猫とポインタが写ります。ほかのアプリのウインドウだけを撮る場合は対象外です。 |

「スクショに写す」をオフにしても、[画面共有や一部の撮影アプリ](https://webrtc.googlesource.com/src/%2B/218dbfd72225e2d2f95db5922f2e0854dd816ccf)には猫が映ることがあります。**録画や画面共有の前に猫を隠すには、猫のアイコンを右クリックしてください。** 一時停止すると猫が隠れて効果音が止まり、元のカーソルに戻ります。もう一度右クリックすると再開します。

<a id="build"></a>

## ソースからビルド

### Mac版のビルド

Swift 6とmacOS SDKを含むXcodeまたはCommand Line Toolsが必要です。外部パッケージは使いません。

```sh
git clone https://github.com/Twil3akine/KuroPaw.git
cd KuroPaw
./build.sh
open build/KuroPaw.app
```

`./test.sh` で型チェックと[動作テスト](Tests/Checks.swift)を実行できます。テスト中は猫とポインタが一時的に表示されるため、Macにログインしてデスクトップを開いた状態で実行してください。

### Windows版のビルド

[.NET SDK 10](https://dotnet.microsoft.com/download/dotnet/10.0)をインストールし、PowerShellで次のコマンドを実行します。アプリの実行には[Windows 11に付属する.NET Framework](https://learn.microsoft.com/ja-jp/dotnet/framework/install/on-windows-and-server)を使います。

```powershell
git clone https://github.com/Twil3akine/KuroPaw.git
Set-Location KuroPaw
dotnet build Windows/Tests/KuroPaw.Tests.csproj -c Release -warnaserror
.\Windows\Tests\bin\Release\net48\KuroPaw.Tests.exe
.\Windows\bin\Release\net48\KuroPaw.exe
```

[Windows版のテスト](Windows/Tests)では設定画面と猫が一時的に表示され、描画結果を `proof` フォルダーに保存します。

## 仕組みとプライバシー

Mac版はSwiftとCore Graphicsで[猫](Sources/CatArt.swift)と[ポインタ](Sources/Pointer.swift)を描き、[マウスの移動やクリック、スクロール](Sources/Desktop.swift)に合わせて動かします。[Windows版](Windows)はC#とWindows Forms、GDI+を使います。どちらも設定は端末内に保存し、マウスの操作履歴を記録したり、外部にデータを送ったりしません。ログイン時の自動起動も設定しません。

Windows版では、標準以外のポインタを使う間だけ[補助プロセス](Windows/CursorGuard.cs)が[Windowsのカーソル](https://learn.microsoft.com/ja-jp/windows/win32/api/magnification/nf-magnification-magshowsystemcursor)を一時的に隠します。カーソルのテーマは変更しません。「スクショに写す」をオフにすると、[Windowsの画面キャプチャ除外機能](https://learn.microsoft.com/ja-jp/windows/win32/api/winuser/nf-winuser-setwindowdisplayaffinity)を使います。撮影方法や環境によっては猫が映ることがあります。

<a id="animated-arrow"></a>

### Mission Controlで矢印が重なるときは

猫と毛糸玉は[透明なウインドウ](Sources/Desktop.swift)に描き、[Mission Controlを開いても表示が続く設定](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct/stationary)にしています。デスクトップを選んでいる間は、macOSが元の矢印を再表示することがあります。

アニメーション付きの矢印を使っている方は、[専用版のZIP](https://github.com/Twil3akine/KuroPaw/releases/download/v1.0.4/KuroPaw-macOS-arm64-animated-arrow.zip)を選べます。通常版を終了し、展開したアプリと入れ替えてください。静止した矢印には効果がありません。

専用版では「点」「肉球」「毛糸玉」を使う間、[補助プログラム](Tools/CursorGuard.swift)がMac全体のアニメーション付き矢印を小さな点に差し替えます。「標準」に切り替えるか、KuroPawを一時停止・終了すると元の絵柄に戻ります。補助プログラムも強制終了して点が残った場合は、カーソルのテーマを適用し直してください。ソースから専用版を作るには `KUROPAW_ANIMATED_ARROW=1 ./build.sh` を実行します。

ほかのアプリの上でカーソルを隠すため、[Core Graphicsの機能](https://developer.apple.com/documentation/coregraphics/cgdisplayhidecursor%28_%3A%29)と[macOSの非公開設定](https://www.acheron.fail/posts/pixel-picker/)を併用しています。[この設定](Sources/SystemCursor.swift)はKuroPawの実行中だけ有効です。macOSの更新によっては、元のカーソルが表示されたままになることがあります。

## 参考にしたアプリと効果音

[Cat Cursor](https://www.catcursor.space/) と [Playground](https://play.catcursor.space/) を参考に、猫の姿や動きを独自に実装しました。KuroPawは非公式の個人プロジェクトです。[5種類の効果音](Resources)はSoundで生成し、長さと音量を調整しました。
