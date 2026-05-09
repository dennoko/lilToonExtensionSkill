# lilToon Extension Skill

VRChat向け [lilToon](https://github.com/lilxyzw/lilToon) 2.x カスタム拡張シェーダー開発のための Claude Code スキルです。

## 概要

自然言語で機能を要求するだけで、lilToon 2.x 拡張シェーダーに必要な全コンポーネントを生成します。

**生成対象:**
- `custom.hlsl` — 注入マクロによる拡張ロジック
- `custom_insert.hlsl` — インクルード・v2f設定
- `lilCustomShaderDatas.lilblock` — シェーダー識別情報
- `lilCustomShaderProperties.lilblock` — プロパティ定義
- `CustomInspector.cs` — Unity Inspector拡張

**主な機能:**
- VRChat制約の自動チェック（キーワード増加禁止・Quest対応）
- lilToon 2.x の変数仕様に沿ったコード生成（`fd.*` / `vertexInput.*`）
- AudioLink・Avatar Dynamics連携パターン
- `--quest` フラグによるQuest最適化モード

## インストール

公式マーケットプレイスを経由せず、本リポジトリ（カスタムマーケットプレイス）から直接インストールします。

### Claude Code CLIからインストールする場合（ターミナル）

```bash
# マーケットプレイスとして本リポジトリを追加
claude plugin marketplace add https://raw.githubusercontent.com/dennoko/lilToonExtensionSkill/main/marketplace.json

# スキルをインストール
claude plugin install liltoon-extension-skill
```

### Claude Code 起動中（REPL）からインストールする場合

```
> /plugin marketplace add https://raw.githubusercontent.com/dennoko/lilToonExtensionSkill/main/marketplace.json
> /plugin install liltoon-extension-skill
```

## 使い方

Unityプロジェクトのルートで以下のように呼び出します:

```
/liltoon-extension-skill:liltoon-extension 呼吸アニメーション付きアバターシェーダー
/liltoon-extension-skill:liltoon-extension AudioLink対応エミッシブ --audiolink
/liltoon-extension-skill:liltoon-extension リムライト強調 --quest
```

## スキル一覧

| スキル名 | 説明 |
|---|---|
| `liltoon-extension` | lilToon 2.x 拡張シェーダーの全コンポーネント生成・編集 |

## 必要環境

- [Claude Code](https://claude.ai/code) CLI
- Unity + lilToon 2.x.x インストール済みプロジェクト
- (オプション) [AudioLink](https://github.com/llealloo/vrc-udon-audio-link) — AudioLink連携機能使用時

## 参考

- [lilToon 公式ドキュメント（カスタムシェーダー）](https://lilxyzw.github.io/lilToon/ja_JP/dev/custom_shader.html)
- [VRChat Shader Guidelines](https://creators.vrchat.com/avatars/shader-fallback-system/)
