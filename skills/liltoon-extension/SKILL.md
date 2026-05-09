---
name: liltoon-extension
description: >
  VRChat向けlilToon 2.x カスタム拡張シェーダーの開発をサポート。
  自然言語による機能要求からHLSLコード・.lilblockファイル・CustomInspector.csの
  全5コンポーネントを生成・編集する。VRChat制約の自動チェックと最適化を含む。
argument-hint: "<機能名> [--quest] [--audiolink]"
allowed-tools: [Read, Write, Edit, Glob, Grep, Bash]
---

# lilToon 2.x 拡張シェーダー開発スキル

> **対象バージョン:** lilToon 2.x.x  
> **公式ドキュメント:** https://lilxyzw.github.io/lilToon/ja_JP/dev/custom_shader.html

## トリガー条件
以下の状況でこのスキルを使用する:
- lilToonに新しい視覚エフェクトを追加したい
- カスタムマテリアルプロパティを追加したい
- AudioLink・Avatar Dynamicsと連携したエフェクトを作りたい
- 既存の拡張シェーダーをデバッグ・最適化したい
- VRChatシェーダー制約エラーを解決したい

---

## ワークフロー

### フェーズ1: 状況把握（必須）
1. プロジェクト内の既存ファイルを確認する
   ```
   Glob: Assets/**/*.hlsl, Assets/**/*.lilblock, Assets/**/*.lilcontainer
   ```
2. 既存の `custom.hlsl` / `custom_insert.hlsl` が存在する場合は Read で読み込む
3. lilToonがインストールされているか確認する
   ```
   Glob: Assets/lilToon/Shader/Includes/lil_common.hlsl
   ```
4. `--quest` フラグがある場合は Quest制約モードを有効にする

### フェーズ2: 設計
5. 要求機能に最適な注入マクロを選択する  
   → 下記「注入マクロ早見表」を参照
6. 各マクロで利用できる変数を確認する  
   → 下記「lilFragData / 頂点変数 早見表」を参照
7. シェーダーキーワードを追加しない設計になっているか確認する  
   → 「絶対に守るルール」セクション（RULE-2）を確認

### フェーズ3: 実装
8. 以下の5コンポーネントを生成・編集する（「コンポーネント仕様」セクション参照）
9. テンプレートのひな形は「コンポーネント仕様」セクションの各コード例を使用する

### フェーズ4: 検証（必須）
10. VRChatチェックリストを確認する
11. エラーが予想される場合はデバッグセクションの対処法を提示する

---

## 絶対に守るルール

### RULE-1: lilToonコアファイルを編集しない
`Assets/lilToon/Shader/` 以下のファイルはReadのみ許可。
拡張は必ず注入マクロ（`#define BEFORE_*` / `#define OVERRIDE_*` / `#define LIL_CUSTOM_*`）経由で行う。

### RULE-2: シェーダーキーワードを増やさない
```hlsl
// 禁止
#pragma multi_compile _ _CUSTOM_FEATURE_ON
[Toggle] _EnableEffect ("Enable Effect", Float) = 0

// 必須: float プロパティ + 動的分岐
_CustomFeatureEnabled ("Enable Effect", Float) = 0
// HLSL: if (_CustomFeatureEnabled > 0.5) { ... }
```

### RULE-3: 変数名に `_Custom` 接頭辞を付ける
```hlsl
// 禁止（lilToon内部と衝突の可能性）
float _Speed;
float4 _Color2;

// 必須
float _CustomBreathSpeed;
float4 _CustomGlitterColor;
```

### RULE-4: フラグメントシェーダーでは `fd.*` を使う
lilToon 2.x では色・法線・UVはすべて `lilFragData fd` 経由でアクセスする。
```hlsl
// 誤り（1.x 時代の書き方 — 2.x では動作しない）
col.rgb = lerp(col.rgb, _CustomColor.rgb, mask);
viewDir ...

// 正しい（2.x）
fd.col.rgb = lerp(fd.col.rgb, _CustomColor.rgb, mask);
fd.V ...
```

### RULE-5: 頂点シェーダーでは `vertexInput` / `vertexNormalInput` を使う
```hlsl
// 誤り（2.x では存在しない変数名）
worldPos.xyz += worldNormal * offset;

// 正しい（2.x）
vertexInput.positionWS += vertexNormalInput.normalWS * offset;
```

### RULE-6: 時間は `LIL_TIME` を使う
```hlsl
// 非推奨（パイプライン依存）
sin(_Time.y * speed)

// 推奨（パイプライン非依存）
sin(LIL_TIME * speed)
```

### RULE-7: Quest対応時はサンプリング数を最小化する
`--quest` モードの場合、複数のグレースケールマスクはRGBAパッキングを推奨する。

---

## コンポーネント仕様

### 1. custom.hlsl — 拡張ロジック本体
注入マクロを `#define` して lilToon の処理に割り込む。

```hlsl
// ─── 変数宣言（CBUFFER に追加） ────────────────────────────────────────────
#define LIL_CUSTOM_PROPERTIES \
    float4 _CustomMyColor; \
    float  _CustomMyStrength; \
    float  _CustomFeatureEnabled;

// ─── テクスチャ宣言 ────────────────────────────────────────────────────────
#define LIL_CUSTOM_TEXTURES \
    TEXTURE2D(_CustomMaskTex); \
    SAMPLER(sampler_CustomMaskTex);

// ─── 頂点シェーダー（オブジェクト空間） ───────────────────────────────────
// 利用可能: positionOS(float4), input(appdata), uvMain(float2)
#define LIL_CUSTOM_VERTEX_OS \
    positionOS.xyz += sin(LIL_TIME * _CustomSpeed) * _CustomAmount;

// ─── 頂点シェーダー（ワールド空間） ───────────────────────────────────────
// 利用可能: vertexInput(lilVertexPositionInputs), vertexNormalInput(lilVertexNormalInputs)
#define LIL_CUSTOM_VERTEX_WS \
    float offset = sin(LIL_TIME * _CustomSpeed) * _CustomAmount; \
    vertexInput.positionWS += vertexNormalInput.normalWS * offset;

// ─── フラグメント前処理（v2f展開前） ─────────────────────────────────────
// 利用可能: fd(lilFragData), input(v2f, 生データ)
#define BEFORE_UNPACK_V2F \
    fd.uv0 = input.uv0;

// ─── メインカラー処理（最多利用） ─────────────────────────────────────────
// 利用可能: fd.col(float4), fd.albedo(float3), fd.N(float3), fd.V(float3),
//           fd.uv0(float2), fd.uvMain(float2), fd.positionWS(float3)
#define BEFORE_MAIN \
    if (_CustomFeatureEnabled > 0.5) { \
        fd.col.rgb = lerp(fd.col.rgb, _CustomMyColor.rgb, _CustomMyStrength); \
    }
```

**主要な注入ポイント一覧** → `references/injection-macros.md` を参照（全26種）

### 2. custom_insert.hlsl — インクルードとv2f調整
```hlsl
// appdata への強制追加
// #define LIL_REQUIRE_APP_COLOR          // input.color を有効化
// #define LIL_REQUIRE_APP_TEXCOORD1      // input.uv1 を有効化

// v2f への強制追加（BEFORE_MAIN で fd.N を使う場合は必須）
// #define LIL_V2F_FORCE_NORMAL

// AudioLink インクルード
// #include "Packages/com.llealloo.audiolink/Runtime/Shaders/AudioLink.hlsl"

// カスタムヘルパー関数（マクロから呼び出す複雑な処理）
// float3 CalcCustomRim(...) { ... }
```

### 3. lilCustomShaderDatas.lilblock — シェーダー識別情報

```
ShaderName "Custom/MyShaderName"
EditorName "MyNamespace.MyShaderInspector"
```

**ShaderName:** Unityのシェーダー選択メニューに表示されるパス  
**EditorName:** CustomInspector.cs の `namespace.ClassName`（完全修飾名）  
**RenderType / Queue:** このファイルではなく `.lilcontainer` の `lilSubShaderTags {"RenderType" = "Opaque"}` で指定する

### 4. lilCustomShaderProperties.lilblock — プロパティ定義

```
_CustomFeatureEnabled ("Enable Effect", Float) = 0
_CustomMyStrength ("Strength", Range(0, 1)) = 0.5
_CustomMyColor ("Effect Color", Color) = (1, 1, 1, 1)
_CustomEmissiveColor ("Emissive Color", [HDR] Color) = (1, 1, 1, 1)
_CustomMaskTex ("Mask Texture", 2D) = "white" {}
[lilVec3] _CustomDirection ("Direction", Vector) = (0, 1, 0, 0)
```

**禁止:** `[Toggle]` 属性はシェーダーキーワードを生成するため使用禁止。  
代わりに `Float` で定義して HLSL 内で `if` 文を使う。

### 5. CustomInspector.cs — インスペクター拡張

```csharp
using UnityEditor;
using UnityEngine;

namespace MyNamespace
{
    public class MyShaderInspector : ShaderGUI
    {
        MaterialProperty _CustomFeatureEnabled;
        MaterialProperty _CustomMyColor;

        public override void OnGUI(MaterialEditor materialEditor, MaterialProperty[] props)
        {
            _CustomFeatureEnabled = FindProperty("_CustomFeatureEnabled", props, false);
            _CustomMyColor        = FindProperty("_CustomMyColor",        props, false);

            EditorGUILayout.LabelField("Custom Settings", EditorStyles.boldLabel);

            if (_CustomFeatureEnabled != null)
            {
                bool enabled = _CustomFeatureEnabled.floatValue > 0.5f;
                EditorGUI.BeginChangeCheck();
                enabled = EditorGUILayout.Toggle("Enable", enabled);
                if (EditorGUI.EndChangeCheck())
                    _CustomFeatureEnabled.floatValue = enabled ? 1f : 0f;
            }

            if (_CustomMyColor != null)
                materialEditor.ShaderProperty(_CustomMyColor, "Effect Color");
        }
    }
}
```

**ベースクラス:** `ShaderGUI`（Unity標準）  
**名前空間:** `EditorName "MyNamespace.MyShaderInspector"` と一致させること

---

## 実装パターン集

### パターンA: シンプルなカラーオーバーレイ

**custom.hlsl:**
```hlsl
#define LIL_CUSTOM_PROPERTIES \
    float4 _CustomOverlayColor; \
    float  _CustomOverlayStrength;

#define BEFORE_MAIN \
    fd.col.rgb = lerp(fd.col.rgb, _CustomOverlayColor.rgb, \
        _CustomOverlayStrength * _CustomOverlayColor.a);
```

**lilCustomShaderProperties.lilblock:**
```
_CustomOverlayColor ("Overlay Color", Color) = (1,1,1,1)
_CustomOverlayStrength ("Overlay Strength", Range(0,1)) = 0.0
```

---

### パターンB: 頂点アニメーション（呼吸・揺れ）
法線方向への周期的な変位。**2.xでは `vertexInput` / `vertexNormalInput` を使う。**

**custom.hlsl:**
```hlsl
#define LIL_CUSTOM_PROPERTIES \
    float _CustomAnimSpeed; \
    float _CustomAnimAmount;

// LIL_CUSTOM_VERTEX_WS: vertexInput.positionWS と vertexNormalInput.normalWS が利用可能
#define LIL_CUSTOM_VERTEX_WS \
    float wave = sin(LIL_TIME * _CustomAnimSpeed) * _CustomAnimAmount; \
    vertexInput.positionWS += vertexNormalInput.normalWS * wave;
```

**lilCustomShaderProperties.lilblock:**
```
_CustomAnimSpeed ("Animation Speed", Float) = 1.0
_CustomAnimAmount ("Animation Amount", Float) = 0.05
```

---

### パターンC: テクスチャマスク付きエフェクト
**2.xでは `LIL_SAMPLE_2D` を使い、UV は `fd.uv0` で参照する。**

**custom.hlsl:**
```hlsl
#define LIL_CUSTOM_PROPERTIES \
    float4 _CustomEffectColor; \
    float  _CustomEffectPower;

#define LIL_CUSTOM_TEXTURES \
    TEXTURE2D(_CustomMaskTex); \
    SAMPLER(sampler_CustomMaskTex);

// fd.uv0 を使ってサンプリング
#define BEFORE_MAIN \
    float mask = LIL_SAMPLE_2D(_CustomMaskTex, sampler_CustomMaskTex, fd.uv0).r; \
    fd.col.rgb += _CustomEffectColor.rgb * mask * _CustomEffectPower;
```

**lilCustomShaderProperties.lilblock:**
```
_CustomEffectColor ("Effect Color", Color) = (1,1,1,1)
_CustomEffectPower ("Effect Power", Float) = 1.0
_CustomMaskTex ("Mask Texture", 2D) = "white" {}
```

---

### パターンD: カスタムリムライト
**2.xでは法線は `fd.N`、ビュー方向は `fd.V` を使う。**

**custom.hlsl:**
```hlsl
#define LIL_CUSTOM_PROPERTIES \
    float4 _CustomRimColor; \
    float  _CustomRimPower; \
    float  _CustomRimStrength;

// fd.N と fd.V が利用可能（LIL_V2F_FORCE_NORMAL は不要、fd には常に含まれる）
#define BEFORE_MAIN \
    float NdotV = saturate(dot(fd.N, fd.V)); \
    float rim = pow(1.0 - NdotV, _CustomRimPower); \
    fd.col.rgb += _CustomRimColor.rgb * rim * _CustomRimStrength;
```

**lilCustomShaderProperties.lilblock:**
```
_CustomRimColor ("Rim Color", Color) = (1,1,1,1)
_CustomRimPower ("Rim Power", Range(0.1,10)) = 3.0
_CustomRimStrength ("Rim Strength", Range(0,1)) = 0.5
```

---

### パターンE: AudioLink連携（音楽反応エフェクト）

**custom_insert.hlsl:**
```hlsl
#include "Packages/com.llealloo.audiolink/Runtime/Shaders/AudioLink.hlsl"
```

**custom.hlsl:**
```hlsl
#define LIL_CUSTOM_PROPERTIES \
    float4 _CustomALEmissiveColor; \
    float  _CustomALBand; \
    float  _CustomALStrength;

// AudioLink 非対応環境ではスキップ（フォールバック付き）
#define BEFORE_EMISSION_1ST \
    if (AudioLinkIsAvailable()) { \
        uint band = (uint)clamp(_CustomALBand, 0, 3); \
        float audioIntensity = AudioLinkData(ALPASS_AUDIOLINK + uint2(band, 0)).r; \
        fd.emissionColor += _CustomALEmissiveColor.rgb * audioIntensity * _CustomALStrength; \
    }
```

**lilCustomShaderProperties.lilblock:**
```
_CustomALEmissiveColor ("AL Emissive Color", Color) = (1,1,1,1)
_CustomALBand ("AL Band (0=Bass 1=Low 2=High 3=Treble)", Range(0,3)) = 0
_CustomALStrength ("AL Strength", Float) = 1.0
```

---

### パターンF: Avatar Dynamics対応（接触反応）
Animator からマテリアルパラメーターを受け取り、接触時に色変化させる。

**custom.hlsl:**
```hlsl
#define LIL_CUSTOM_PROPERTIES \
    float  _CustomTouchIntensity; \
    float4 _CustomTouchColor;

// _CustomTouchIntensity は Animator (Contact Receiver → VRCAnimatorLayerControl) で書き換える
#define BEFORE_MAIN \
    fd.col.rgb = lerp(fd.col.rgb, _CustomTouchColor.rgb, saturate(_CustomTouchIntensity));
```

**lilCustomShaderProperties.lilblock:**
```
_CustomTouchIntensity ("Touch Intensity", Range(0,1)) = 0.0
_CustomTouchColor ("Touch Color", Color) = (1,0.3,0.3,1)
```

---

### パターンG: 頂点カラー利用エフェクト
メッシュの頂点カラーをマスクとして使う。

**custom_insert.hlsl:**
```hlsl
#define LIL_REQUIRE_APP_COLOR    // input.color を appdata に追加
```

**custom.hlsl:**
```hlsl
#define LIL_CUSTOM_PROPERTIES \
    float4 _CustomVertexColorEffect; \
    float  _CustomVertexColorStrength;

// 頂点カラー（Rチャンネル）をマスクとして使用
// ※ 頂点カラーをフラグメントに渡すには LIL_CUSTOM_V2F_MEMBER の使用が必要
//   （詳細は references/injection-macros.md の LIL_CUSTOM_V2F_MEMBER セクションを参照）
```

---

## デバッグ・トラブルシューティング

### 頻出エラーと対処法

| エラーメッセージ | 原因 | 対処法 |
|---|---|---|
| `undeclared identifier 'col'` | 2.x では `col` 単体は存在しない | `fd.col` に変更 |
| `undeclared identifier 'worldPos'` | 2.x では使えない変数名 | `vertexInput.positionWS` に変更 |
| `undeclared identifier 'worldNormal'` | 2.x では使えない変数名 | `vertexNormalInput.normalWS` に変更 |
| `undeclared identifier 'viewDir'` | 2.x では単体変数は存在しない | `fd.V` に変更 |
| `undeclared identifier 'input.uv1'` | appdata に uv1 が未追加 | `custom_insert.hlsl` に `#define LIL_REQUIRE_APP_TEXCOORD1` を追加 |
| `'sampler_CustomTex': undeclared` | SAMPLER宣言漏れ | `LIL_CUSTOM_TEXTURES` に `SAMPLER(sampler_CustomTex);` を追加 |
| コンパイル通るが効果なし | バックスラッシュ後の空白 | `\` の後に**何も置かない**（スペース禁止） |
| 特定パスでのみエラー | パス非対応の変数・関数を使用 | `#if defined(LIL_PASS_FORWARD) ... #endif` で分岐 |

### Unityシェーダーエラーログの確認
```powershell
Get-Content "$env:LOCALAPPDATA\Unity\Editor\Editor.log" | Select-String "Shader error"
```

### lilToonコアファイルで変数名を確認する方法
注入ポイントで使える変数が不明な場合:
```
Read: Assets/lilToon/Shader/Includes/lil_common_frag.hlsl
Read: Assets/lilToon/Shader/Includes/lil_common_vert.hlsl
```
該当マクロの前後のコードを確認して変数スコープを特定する。

### シェーダーキャッシュのクリア
```
Library/ShaderCache フォルダを削除 → Unity 再起動
```

---

## VRChatチェックリスト（生成後に必ず確認）

- [ ] `#pragma multi_compile` / `#pragma shader_feature` を**新規追加していない**
- [ ] `[Toggle]` プロパティ属性を**使用していない**
- [ ] フラグメントマクロ内の変数がすべて `fd.*` 経由になっている
- [ ] 頂点マクロ内の座標が `vertexInput.*` / `vertexNormalInput.*` になっている
- [ ] `LIL_TIME` を使っている（`_Time.y` ではなく）
- [ ] テクスチャサンプリングが `LIL_SAMPLE_2D` / `LIL_SAMPLE_2D_LOD` を使っている
- [ ] カスタムプロパティ名がすべて `_Custom` 接頭辞を持つ
- [ ] `Assets/lilToon/Shader/` 以下のファイルを**変更していない**
- [ ] Quest対応の場合: テクスチャパッキングの機会を確認・提案した
- [ ] AudioLink使用時: `AudioLinkIsAvailable()` によるフォールバックがある

---

## 注入マクロ早見表

| マクロ / キーワード | 推奨プレフィックス | 主な用途 |
|---|---|---|
| `LIL_CUSTOM_PROPERTIES` | — | CBUFFER へのスカラー変数宣言 |
| `LIL_CUSTOM_TEXTURES` | — | テクスチャ・サンプラー宣言 |
| `LIL_CUSTOM_VERTEX_OS` | — | 頂点シェーダー（オブジェクト空間変位） |
| `LIL_CUSTOM_VERTEX_WS` | — | 頂点シェーダー（ワールド空間変位） |
| `UNPACK_V2F` | `BEFORE_` | v2f展開前（`input` と `fd` 両方使える唯一の場所） |
| `MAIN` | `BEFORE_` / `OVERRIDE_` | **メインカラー処理 ← 最多利用** |
| `SHADOW` | `BEFORE_` / `OVERRIDE_` | 影処理 |
| `RIMLIGHT` | `BEFORE_` / `OVERRIDE_` | リムライト処理 |
| `EMISSION_1ST` | `BEFORE_` / `OVERRIDE_` | **エミッション処理** |
| `EMISSION_2ND` | `BEFORE_` / `OVERRIDE_` | エミッション2nd |
| `REFLECTION` | `BEFORE_` / `OVERRIDE_` | 反射処理 |
| `MATCAP` | `BEFORE_` / `OVERRIDE_` | MatCap処理 |
| `GLITTER` | `BEFORE_` / `OVERRIDE_` | グリッター処理 |
| `OUTPUT` | `BEFORE_` / `OVERRIDE_` | **最終出力（ポストプロセス的後処理）** |
| `ANIMATE_MAIN_UV` | `BEFORE_` / `OVERRIDE_` | メインUVアニメーション |
| `NORMAL_1ST` | `BEFORE_` / `OVERRIDE_` | ノーマルマップ処理 |
| `AUDIOLINK` | `BEFORE_` / `OVERRIDE_` | AudioLink処理 |
| `ALPHAMASK` | `BEFORE_` / `OVERRIDE_` | アルファマスク処理 |
| `DISSOLVE` | `BEFORE_` / `OVERRIDE_` | ディゾルブ処理 |
| `FOG` | `BEFORE_` / `OVERRIDE_` | フォグ処理 |

> **完全なカタログ（全26種+）:** プラグインの `references/injection-macros.md` を参照

---

## lilFragData / 頂点変数 早見表

**フラグメント（`fd.*`）- 全マクロ共通**

| メンバー | 型 | 説明 |
|---|---|---|
| `fd.col` | `float4` | **最終出力色（RGBA）** |
| `fd.albedo` | `float3` | アルベド色 |
| `fd.emissionColor` | `float3` | 発光色 |
| `fd.N` | `float3` | 法線（ワールド空間、正規化済み） |
| `fd.V` | `float3` | ビュー方向（正規化済み） |
| `fd.uv0` | `float2` | UV0（生値） |
| `fd.uvMain` | `float2` | メインUV（タイリング適用済み） |
| `fd.positionWS` | `float3` | ワールド座標 |

**頂点シェーダー `LIL_CUSTOM_VERTEX_WS`**

| 変数 | 型 | 説明 |
|---|---|---|
| `vertexInput.positionWS` | `float3` | ワールド座標（**変位はここを変更**） |
| `vertexNormalInput.normalWS` | `float3` | ワールド空間法線 |
| `vertexNormalInput.tangentWS` | `float3` | タンジェント |

**頂点シェーダー `LIL_CUSTOM_VERTEX_OS`**

| 変数 | 型 | 説明 |
|---|---|---|
| `positionOS` | `float4` | オブジェクト空間座標（**変位はここを変更**） |
| `input.uv0` | `float2` | UV0（`LIL_REQUIRE_APP_TEXCOORD0` 必要） |

> **完全な変数リファレンス:** プラグインの `references/variables-reference.md` を参照
