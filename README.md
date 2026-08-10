<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Resources/KeepAwakeLogoDark.png">
    <source media="(prefers-color-scheme: light)" srcset="Resources/KeepAwakeLogoLight.png">
    <img alt="Keep Awake logo" src="Resources/KeepAwakeLogoLight.png" width="220">
  </picture>
</p>

<h1 align="center">Keep Awake</h1>

<p align="center">
  メニューバーからMacのスリープを防止する、小さなSwift製アプリです。
</p>

<p align="center">
  <a href="https://www.swift.org"><img src="https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white" alt="Swift 5"></a>
  <a href="https://developer.apple.com/macos/"><img src="https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white" alt="macOS 13 or later"></a>
  <a href="https://developer.apple.com/documentation/appkit"><img src="https://img.shields.io/badge/AppKit-native-147EFB?logo=apple&logoColor=white" alt="Native AppKit"></a>
  <a href="https://developer.apple.com/xcode/"><img src="https://img.shields.io/badge/build-swiftc-FA7343?logo=swift&logoColor=white" alt="Build with swiftc"></a>
  <img src="https://img.shields.io/badge/external%20dependencies-none-2ea44f" alt="No external dependencies">
  <img src="https://img.shields.io/badge/privacy-local--only-2ea44f" alt="Local only">
  <img src="https://img.shields.io/badge/app-menu%20bar-555555?logo=apple&logoColor=white" alt="Menu bar app">
  <img src="https://img.shields.io/badge/signing-ad--hoc-555555" alt="Ad-hoc signing">
</p>

`caffeinate -i -d` をメニューバーから操作する、ローカル利用専用の小さなmacOSアプリです。

## アプリサンプル

<p align="center">
  <img src="Resources/sample.png" alt="Keep Awake menu bar app sample" width="216">
</p>

## 機能

- 無期限でスリープ防止
- 30分 / 1時間 / 2時間
- 任意の分数・時間数
- 指定した日時まで
- 実行中の残り時間表示
- Stop で即時終了
- Dockには表示せず、メニューバーだけに常駐
- メニューバーからmacOSの「ログイン項目」に登録
- ダーク / ライトモード対応のアプリアイコン

内部では同梱の `caffeinate-helper-v1.sh` が以下を実行します。

```sh
/usr/bin/caffeinate -i -d
/usr/bin/caffeinate -i -d -t <seconds>
```

管理者権限、外部パッケージ、常駐デーモンは使用しません。

## インストール

`install-v1.command` を実行すると、アプリをビルドして `/Applications/Keep Awake.app` にインストールします。
インストール後はアプリが起動し、メニューバーにカップアイコンが表示されます。

```sh
cd /path/to/KeepAwakeLocal
./install-v1.command
```

ソースを変更した後に再インストールする場合は、先にビルドを実行します。

```sh
./build-v1.command --no-open
./install-v1.command
```

インストール時に、旧 `~/Applications/Keep Awake.app` と旧形式のLaunchAgentが残っていれば削除します。

## ログイン時の起動

ログイン時の起動は自動登録しません。
メニューバーの「ログイン時に起動」を選ぶと、ユーザーの操作としてmacOSのログイン項目に登録します。
登録後は「システム設定 > 一般 > ログイン項目と機能拡張」で有効 / 無効を変更できます。

## 起動と停止

メニューバーのカップアイコンからスリープ防止の時間を選びます。
アプリを終了する場合は、メニューの「Keep Awakeを終了」を選びます。

## ビルド要件

- macOS 13 以降
- Apple Command Line Tools for Xcode の `swiftc`

確認:

```sh
xcrun --find swiftc
```

未導入の場合:

```sh
xcode-select --install
```

## Gatekeeperについて

このZIPにコンパイル済みバイナリは含めていません。`build-v1.command` が手元のMac上でアプリを生成し、ad-hoc署名します。Apple Developer IDや管理者権限は不要です。

ダウンロード元の属性によって `.command` のダブルクリックが止められる場合は、Terminalから次のように実行してください。

```sh
cd /path/to/KeepAwakeLocal
./build-v1.command
```

## 停止動作

アプリの `Stop` または `Quit Keep Awake` は、アプリ自身が起動した `caffeinate` プロセスだけを終了します。別のTerminalなどで実行している `caffeinate` には触れません。
