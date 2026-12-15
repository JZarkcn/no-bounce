<p align="center">
  <img src="Resources/AppIcon.png" width="128" alt="No Bounce のアイコン">
</p>

<h1 align="center">No Bounce</h1>

<p align="center">
  集中したいとき、Dock のアイコンを跳ねさせない。メニューバーでワンクリック。<br>
  <a href="README.md">English</a> · <a href="README.zh-CN.md">中文说明（静坞）</a>
</p>

<p align="center">
  <img src="docs/promo/no-bounce-demo-ja.gif" width="720" alt="No Bounce のデモ：コーディング中や画面共有中に Dock のアイコンが跳ね続け、集中に切り替えると止まる">
</p>

## できること

アプリが注意を引こうとすると、macOS はあなたが見るまで Dock のアイコンを跳ねさせ続けます。No Bounce は作業中だけそれを止め、終わったら元に戻します。`defaults write com.apple.dock no-bouncing -bool true` をメニューバーのスイッチ（スケジュール付き）にしたアプリです。

- **今のモードをメニューバーに表示：** 🌙 **集中** はアイコンが跳ねません。🔔 **通常** は macOS のいつもの動作です。
- **スケジュールで切り替え：** 曜日と時間を選べます（例：平日 9:00〜18:00）。日付をまたぐ時間帯も使えます。
- **おやすみモードと連動（macOS 26 以降）：** 「ショートカット」のオートメーションを一度設定すると、集中モードのオン／オフに合わせて切り替わります。手順はアプリの中で案内します。
- **URL コマンド：** `open nobounce://on`、`off`、`toggle`、`settings` をターミナル、Raycast、Alfred、ショートカットから使えます。
- **邪魔をしない：** Dock アイコンなし、⌘Tab にも出ません。通信なし、データ収集なし。
- **日本語・英語・簡体字中国語：** システムの言語に合わせて表示し、設定で変更もできます。

バッジや通知はいつも通り届きます。止まるのは跳ねる動きだけです。

## インストール

1. [Releases](../../releases) から `NoBounce-<バージョン>.dmg` をダウンロードし、**No Bounce** を「アプリケーション」にドラッグします。
2. 初めて開くとき、macOS は「検証できません」と表示します。No Bounce は無料の Apple 開発者アカウントで署名していて、有料の Developer ID による公証を受けていないためです。「完了」をクリックしてから **システム設定 → プライバシーとセキュリティ** を開き、一番下までスクロールして **このまま開く** をクリックします。必要なのは最初の 1 回だけです。DMG の中の `Install Guide 安装指南.html` に画像付きの手順があります。

   ターミナルを使えるなら、次の 1 行でも同じです：

   ```bash
   xattr -dr com.apple.quarantine "/Applications/No Bounce.app"
   ```

macOS 13 以降が必要です。Apple シリコンと Intel の両方に対応しています。

## しくみ

特別なことはしていません。macOS に昔からある Dock の設定を切り替えて、Dock を再起動しているだけです：

```bash
defaults write com.apple.dock no-bouncing -bool true   # 集中
defaults delete com.apple.dock no-bouncing             # 通常
killall Dock                                           # macOS がすぐに Dock を起動し直します
```

- **切り替えると Dock が 1 秒ほど消えます。** 開いているウインドウや操作スペースには影響しません。開いていた Launchpad や Mission Control は閉じます。
- **通常に戻すときは設定を削除します。** `false` を書き込むのではないので、Mac は本来のデフォルトに戻ります。
- **Dock の設定だけが正です。** ターミナルで変更しても、5 秒以内にメニューバーの表示が追いつきます。
- **集中中はアプリを開くときの跳ねも止めます**（`launchanim`）。デフォルトでオンで、メニューか設定でオフにできます。

`no-bouncing` は Apple のドキュメントにない設定です。長年使えていますが、将来の macOS で変わる可能性があります。

## 設定

| 一般 | スケジュール | 集中モード連携 |
|---|---|---|
| <img src="docs/screenshots/ja/settings-general.png" width="260" alt="一般の設定"> | <img src="docs/screenshots/ja/settings-schedule.png" width="260" alt="スケジュールの設定"> | <img src="docs/screenshots/ja/settings-focus.png" width="260" alt="集中モード連携の設定"> |

## ソースからビルド

Xcode 16 以降が必要です。`NoBounce.xcodeproj` を開いて実行するか、ターミナルで：

```bash
git clone <このリポジトリ> && cd <フォルダ>
scripts/build-app.sh            # "build/No Bounce.app"（Release、ユニバーサル）と NoBounce.zip を作成
scripts/build-app.sh --install  # 「アプリケーション」にコピーして開く
```

プロジェクトには作者の無料開発者チームが設定されています。自分のチームを使うには `TEAM=<チーム ID> scripts/build-app.sh`、この Mac 専用の署名なら `TEAM=- scripts/build-app.sh` を使ってください。

## 翻訳

アプリに表示される文はすべて [`Localization/Strings.csv`](Localization/Strings.csv) の 1 行です（キー、表示場所のメモ、言語ごとの列）。[`Localization/Terms.csv`](Localization/Terms.csv) は用語集で、「集中 = Focus = 专注」「おやすみモード = Do Not Disturb = 勿扰」のように訳語を固定します。用語集と違う訳があるとチェックが失敗します。

言語を追加するには、両方の表に言語コードの列（`ko`、`fr`、`de`、`zh-Hant` など）を足し、`Resources/Info.plist` の `CFBundleLocalizations`、Xcode プロジェクトの `knownRegions`、`L10n.languages` にコードを加えてから `python3 scripts/localize.py` を実行します。

日本語の訳は作者が書いたものです。不自然な表現があれば Issue か Pull Request で教えてください。特に「ショートカット」の画面名（オンにしたとき、すぐに実行、URL を開く）は実際の macOS 日本語版と照らし合わせて直していただけると助かります。

## アンインストール

```bash
pkill -x NoBounce; rm -rf "/Applications/No Bounce.app"
defaults delete com.apple.dock no-bouncing 2>/dev/null
defaults delete com.apple.dock launchanim 2>/dev/null
defaults delete sg.jzarkcn.nobounce 2>/dev/null
killall Dock
```

## サポート

No Bounce は無料のオープンソースです。役に立ったら [コーヒーをおごって](https://buymeacoffee.com/jzarkcn.sg) もらえるとうれしいです。

## ライセンス

[MIT](LICENSE)。Mac、macOS、Dock は Apple Inc. の商標です。No Bounce は Apple とは関係ありません。
