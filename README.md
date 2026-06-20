# アーカイブマネージャー（ZIP/RAR 解凍・圧縮アプリ）

iPhone・iPad向けの ZIP / RAR / TAR / TAR.GZ 解凍・ZIP圧縮アプリです。
Flutterで作られており、Windows上で開発し、クラウドのMacサービス（Codemagic）を
使うことでMacを持たずにApp Storeへ公開できるように設計されています。

## できること

- ZIP / RAR / TAR / TAR.GZ ファイルの解凍（パスワード付きZIP・RARにも対応）
- 複数ファイルをまとめてZIPに圧縮（パスワード保護も可能）
- 解凍・圧縮したファイルの一覧表示、他アプリへの共有、削除

## 現時点での制限・注意点

- **7z形式は非対応です。** Flutter/iOS向けに信頼できる7z処理ライブラリが
  見つからなかったため、今回は見送っています。需要が高ければ将来追加できます。
- **RARの「作成」(圧縮)はできません。** RAR圧縮形式はRARLab社の独自技術のため、
  ライセンス上、解凍のみが許可されています（ZIPで圧縮すれば十分実用的です）。
- RARの解凍には `rar` という比較的新しい・利用者の少ないパッケージを使っています。
  動作が不安定な場合は、READMEの「既知の問題」を参照してください。
- アプリの文言は日本語のみです（多言語対応は今後の拡張ポイントです）。

---

## 1. 開発環境のセットアップ（Windows）

### 1-1. Flutter SDK のインストール

1. https://docs.flutter.dev/get-started/install/windows を開き、最新の
   Flutter SDKをダウンロードして任意の場所（例: `C:\src\flutter`）に展開する。
2. 環境変数 `PATH` に `C:\src\flutter\bin` を追加する。
3. コマンドプロンプトやPowerShellで以下を実行して動作確認する。

   ```
   flutter doctor
   ```

   Androidまわりで警告が出ても、ひとまずは無視してOKです（後述のAndroidテスト用に
   Android Studioのインストールが必要になったら案内が出ます）。

### 1-2. エディタの準備

VS Code（無料）がおすすめです。「Flutter」拡張機能をインストールしてください。

### 1-3. このプロジェクトを Flutter プロジェクトとして完成させる

このフォルダには **アプリの中身（lib/, pubspec.yaml, test/）** だけが入っており、
Android/iOS用の土台フォルダ（`android/`, `ios/` など）は含まれていません。
これは `flutter create` というコマンドで生成する必要があります。

1. このフォルダとは別の場所に、空のFlutterプロジェクトを作る。

   ```
   flutter create archive_manager_base
   ```

2. `archive_manager_base` の中にできる以下のフォルダを、**このフォルダ（archive_manager）に
   そのままコピーする**。

   - `android/`
   - `ios/`
   - （Web版やデスクトップ版も試したい場合は `web/`, `windows/`, `macos/`, `linux/` も）

3. `archive_manager_base` フォルダはもう使わないので削除してよい。

4. このフォルダ（archive_manager）で依存パッケージを取得する。

   ```
   cd archive_manager
   flutter pub get
   ```

5. 静的解析と自動テストを実行して、コードに問題がないか確認する。

   ```
   flutter analyze
   flutter test
   ```

   `flutter test` では ZIP / TAR.GZ の圧縮・解凍ロジックが自動でチェックされます
   （RARの解凍は実機・シミュレーターでの確認が必要なため対象外です）。

### 1-4. iOS用の追加設定（RARファイルを選べるようにする）

`ios/Runner/Info.plist` を開き、`</dict>` の直前に以下を追加してください
（RARファイルをファイル選択ダイアログで認識できるようにするための設定です）。

```xml
<key>UTExportedTypeDeclarations</key>
<array>
  <dict>
    <key>UTTypeConformsTo</key>
    <array>
      <string>public.data</string>
      <string>public.archive</string>
    </array>
    <key>UTTypeDescription</key>
    <string>RAR Archive</string>
    <key>UTTypeIdentifier</key>
    <string>com.rarlab.rar-archive</string>
    <key>UTTypeTagSpecification</key>
    <dict>
      <key>public.filename-extension</key>
      <array>
        <string>rar</string>
        <string>rev</string>
        <string>cbr</string>
      </array>
    </dict>
  </dict>
</array>
```

また、アプリのファイルを「ファイル」アプリからも見えるようにしたい場合は、
同じ `Info.plist` に以下も追加してください（任意）。

```xml
<key>UIFileSharingEnabled</key>
<true/>
<key>LSSupportsOpeningDocumentsInPlace</key>
<true/>
```

---

## 2. Android端末・エミュレーターでの動作確認（Windowsのみで完結）

Windows上でも **Android版** であれば普通に動作確認できます。まずはこちらで
画面操作や解凍・圧縮の動きを確かめるのがおすすめです。

1. Android Studioをインストールし、`flutter doctor` の指示に従ってAndroid SDK等を
   セットアップする。
2. Androidエミュレーターを起動する、またはスマホをUSBでつなぎ開発者モードを有効にする。
3. プロジェクトフォルダで以下を実行する。

   ```
   flutter run
   ```

これでアプリがAndroid上で起動します。ZIP/RARの解凍、ZIP圧縮、パスワードの動作を
ここで一通り確認しておくと安心です。

---

## 3. iOS実機・App Store向けビルド（Macなし・Codemagic利用）

iOSアプリは最終的にXcode（Mac専用）でビルド・署名する必要があります。
Macを持っていなくても、クラウド上のMacを借りられる **Codemagic** という
CI/CDサービスを使えば、Windowsだけで最後までApp Store公開まで進められます。

### 3-1. Apple Developer Program に登録する

1. https://developer.apple.com/programs/enroll/ から登録する（年間 $99）。
2. 個人名義（または会社名義）での登録が必要です。承認には数日かかることがあります。

### 3-2. このプロジェクトをGitリポジトリにする

```
git init
git add .
git commit -m "Initial commit"
```

GitHub等に新しいリポジトリを作成し、push しておきます。

### 3-3. Codemagicに登録してアプリを連携する

1. https://codemagic.io でアカウントを作成し、GitHubなどと連携する。
2. 「Add application」から、先ほどpushしたリポジトリを選択する。
3. プロジェクトの種類は「Flutter App」を選ぶ。

### 3-4. App Store Connect APIキーを作成してCodemagicに登録する

1. https://appstoreconnect.apple.com/access/integrations/api を開く。
2. 「+」で新しいキーを作成し、アクセス権限は `App Manager` を選ぶ。
3. ダウンロードした `.p8` ファイル、Key ID、Issuer ID を控える
   （`.p8` ファイルは一度しかダウンロードできないので注意）。
4. Codemagicの「Team settings」→「Team integrations」→「Developer Portal」→
   「Manage keys」で、上記の情報を登録する。名前は `codemagic` のままでよい
   （このプロジェクトの `codemagic.yaml` がその名前を参照しています）。

### 3-5. codemagic.yaml を自分用に編集する

このプロジェクトのルートにある `codemagic.yaml` を開き、以下を自分の値に変更する。

- `bundle_identifier`: 例 `com.yourname.archivemanager` のような、自分だけの
  一意なID。App Store Connectで新しいアプリを登録するときにも同じIDを使います。

### 3-6. App Store Connectでアプリの「枠」を作る

1. https://appstoreconnect.apple.com/apps で「+」→「新規App」。
2. Bundle ID は `codemagic.yaml` に書いたものと同じものを選択（最初に
   Apple Developer Portal側でBundle IDを登録する必要があります。
   https://developer.apple.com/account/resources/identifiers/list ）。
3. アプリ名・言語・カテゴリなどを入力して作成する。

### 3-7. Codemagicでビルドを実行する

1. Codemagicのアプリ画面で `codemagic.yaml` が検出されていることを確認する。
2. 「Start new build」→ `ios-workflow` を選んで実行する。
3. 初回はCodemagicが自動的に証明書・プロビジョニングプロファイルを作成し、
   ビルド・署名・TestFlightへのアップロードまで自動で行います（10〜20分程度）。
4. 完了したらApp Store Connect上のTestFlightタブで動作確認できます。

### 3-8. 一般公開する

TestFlightでの動作確認が済んだら、`codemagic.yaml` の
`submit_to_app_store: false` を `true` に変更してから再度ビルドを実行するか、
App Store Connect上で手動審査提出を行ってください。
審査に必要なスクリーンショットやアプリ説明文、プライバシーポリシーURLなどは
App Store Connect側で別途準備が必要です。

---

## 4. 既知の問題・トラブルシューティング

- **RARファイルの解凍が失敗する**: `rar` パッケージ自体がまだ新しく実績が少ないため、
  特定のRARファイル（特殊な圧縮オプションを使ったものなど）でエラーになる可能性が
  あります。失敗時はZIPで作り直してもらう案内をアプリ内に出す、または
  `lib/services/archive_service.dart` の `_extractRar` 部分を、評価の高い他の
  実装に差し替えることも検討してください。
- **`flutter create` 後に pubspec.yaml が上書きされた**: 本ガイドの手順通り、
  別フォルダで `flutter create` した後に `android/` `ios/` フォルダだけを
  コピーしてくれば、このプロジェクトの `pubspec.yaml` や `lib/` は上書きされません。
- **Codemagicのビルドが証明書関連で失敗する**: Apple Developer Programの
  承認が完了しているか、Bundle IDが Developer Portal / App Store Connect /
  `codemagic.yaml` の3か所すべてで一致しているかを確認してください。

---

## フォルダ構成

```
archive_manager/
  lib/
    main.dart                  # アプリのエントリーポイント
    screens/
      home_screen.dart         # ホーム画面（保存済みファイル一覧）
      extract_screen.dart      # 解凍画面
      compress_screen.dart     # 圧縮画面
    services/
      archive_service.dart     # 解凍・圧縮の中核ロジック
      archive_models.dart      # 例外クラスや結果データの定義
      storage_paths.dart       # 保存先フォルダのパス管理
    widgets/
      password_dialog.dart     # パスワード入力ダイアログ
  test/
    archive_service_test.dart  # ZIP/TAR.GZロジックの自動テスト
  pubspec.yaml                 # 依存パッケージの定義
  codemagic.yaml                # クラウドMacでのiOSビルド設定
```
