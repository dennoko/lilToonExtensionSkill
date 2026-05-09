# lilToon 2.x 注入マクロ カタログ

> **対象バージョン:** lilToon 2.x.x
> **出典:** https://lilxyzw.github.io/lilToon/ja_JP/dev/custom_shader.html

---

## 変数・テクスチャ宣言マクロ

### `LIL_CUSTOM_PROPERTIES`
**位置:** CBUFFER（定数バッファ）内  
**用途:** GPU へ渡すスカラー変数を宣言する

```hlsl
#define LIL_CUSTOM_PROPERTIES \
    float4  _CustomVertexWaveScale; \
    float4  _CustomVertexWaveStrength; \
    float   _CustomVertexWaveSpeed;
```

使用可能な型: `float`, `int`, `uint`, `float2`, `float3`, `float4`, `float4x4`

---

### `LIL_CUSTOM_TEXTURES`
**位置:** グローバルスコープ（CBUFFER外）  
**用途:** Texture2D / Sampler State の宣言  
必ず `TEXTURE2D` と `SAMPLER` のペアで宣言すること（`sampler2D` 直書き不可）

```hlsl
#define LIL_CUSTOM_TEXTURES \
    TEXTURE2D(_CustomVertexWaveMask); \
    SAMPLER(sampler_CustomVertexWaveMask);
```

---

## appdata 強制追加マクロ（`custom_insert.hlsl` 側に記述）

頂点シェーダーの入力構造体（appdata）に項目を強制追加する。

| マクロ名 | 追加されるメンバー | セマンティクス |
|---|---|---|
| `LIL_REQUIRE_APP_POSITION` | `positionOS` | POSITION |
| `LIL_REQUIRE_APP_TEXCOORD0` | `uv0` | TEXCOORD0 |
| `LIL_REQUIRE_APP_TEXCOORD1` | `uv1` | TEXCOORD1 |
| `LIL_REQUIRE_APP_TEXCOORD2` | `uv2` | TEXCOORD2 |
| `LIL_REQUIRE_APP_TEXCOORD3` | `uv3` | TEXCOORD3 |
| `LIL_REQUIRE_APP_TEXCOORD4` | `uv4` | TEXCOORD4 |
| `LIL_REQUIRE_APP_TEXCOORD5` | `uv5` | TEXCOORD5 |
| `LIL_REQUIRE_APP_TEXCOORD6` | `uv6` | TEXCOORD6 |
| `LIL_REQUIRE_APP_TEXCOORD7` | `uv7` | TEXCOORD7 |
| `LIL_REQUIRE_APP_COLOR` | `color` | COLOR |
| `LIL_REQUIRE_APP_NORMAL` | `normalOS` | NORMAL |
| `LIL_REQUIRE_APP_TANGENT` | `tangentOS` | TANGENT |
| `LIL_REQUIRE_APP_VERTEXID` | `vertexID` | SV_VertexID |

```hlsl
// custom_insert.hlsl での記述例
#define LIL_REQUIRE_APP_COLOR
#define LIL_REQUIRE_APP_TEXCOORD1
```

---

## v2f メンバー追加マクロ

### `LIL_CUSTOM_V2F_MEMBER`
**位置:** v2f 構造体定義内  
**記述場所:** `custom.hlsl`  
**用途:** 頂点→フラグメント間で独自データを受け渡す

```hlsl
// 頂点カラーを渡す例
#define LIL_CUSTOM_V2F_MEMBER(type, name) \
    type name;
```

---

### v2f 強制有効化（`custom_insert.hlsl` 側に記述）

| マクロ名 | 効果 |
|---|---|
| `LIL_V2F_FORCE_NORMAL` | 法線 (`normalWS`) を v2f に強制追加 |
| `LIL_V2F_FORCE_TANGENT` | タンジェントを v2f に強制追加 |
| `LIL_V2F_FORCE_BITANGENT` | バイタンジェントを v2f に強制追加 |

```hlsl
// custom_insert.hlsl での記述例
#define LIL_V2F_FORCE_NORMAL
```

---

## 頂点シェーダーマクロ

### `LIL_CUSTOM_VERTEX_OS` — オブジェクト空間
**位置:** 頂点シェーダー内、オブジェクト空間での処理段階  
**利用可能な変数:**

| 変数名 | 型 | 説明 |
|---|---|---|
| `input` | `appdata`（`inout`） | 頂点入力構造体 |
| `uvMain` | `float2`（`inout`） | メインUV |
| `positionOS` | `float4`（`inout`） | オブジェクト空間座標（**ここで直接変位させる**） |

```hlsl
// 例: オブジェクト空間でのサイン波アニメーション
#define LIL_CUSTOM_VERTEX_OS \
    float3 waveStrength = LIL_SAMPLE_2D_LOD(_CustomWaveMask, sampler_linear_repeat, input.uv0, 0).r \
        * _CustomWaveStrength.xyz; \
    positionOS.xyz += sin(LIL_TIME * _CustomWaveSpeed \
        + dot(positionOS.xyz, _CustomWaveScale.xyz)) * waveStrength;
```

---

### `LIL_CUSTOM_VERTEX_WS` — ワールド空間
**位置:** 頂点シェーダー内、ワールド空間変換後  
**利用可能な変数:**

| 変数名 | 型 | 説明 |
|---|---|---|
| `input` | `appdata`（`inout`） | 頂点入力構造体 |
| `uvMain` | `float2`（`inout`） | メインUV |
| `vertexInput` | `lilVertexPositionInputs`（`inout`） | 座標データ群（後述） |
| `vertexNormalInput` | `lilVertexNormalInputs`（`inout`） | 法線データ群（後述） |

**`lilVertexPositionInputs` のメンバー:**

| メンバー | 型 | 説明 |
|---|---|---|
| `positionWS` | `float3` | ワールド空間座標 |
| `positionVS` | `float3` | ビュー空間座標 |
| `positionCS` | `float4` | クリップ空間座標 |
| `positionSS` | `float4` | スクリーン空間座標 |

**`lilVertexNormalInputs` のメンバー:**

| メンバー | 型 | 説明 |
|---|---|---|
| `normalWS` | `float3` | ワールド空間法線 |
| `tangentWS` | `float3` | ワールド空間タンジェント |
| `bitangentWS` | `float3` | ワールド空間バイタンジェント |

```hlsl
// 例: 法線方向への呼吸アニメーション（ワールド空間）
#define LIL_CUSTOM_VERTEX_WS \
    float breath = sin(LIL_TIME * _CustomBreathSpeed) * _CustomBreathAmount; \
    vertexInput.positionWS += vertexNormalInput.normalWS * breath;
```

---

## フラグメントシェーダーマクロ

フラグメントシェーダーマクロの内部では `fd`（`lilFragData` 構造体）を通じてデータにアクセスする。
`input` は未展開の v2f 構造体（`BEFORE_UNPACK_V2F` のみ同時利用可）。

### `lilFragData` の主要メンバー

| メンバー | 型 | 説明 |
|---|---|---|
| `fd.col` | `float4` | **最終出力色（rgba）。OVERRIDE マクロで主にここを変更する** |
| `fd.albedo` | `float3` | ベースカラー（アルベド） |
| `fd.emissionColor` | `float3` | 発光色 |
| `fd.lightColor` | `float3` | ライト色 |
| `fd.N` | `float3` | 法線（ワールド空間、正規化済み） |
| `fd.V` | `float3` | ビュー方向ベクトル（正規化済み） |
| `fd.uv0` | `float2` | UV0（メインUV） |
| `fd.uv1` | `float2` | UV1 |
| `fd.uv2` | `float2` | UV2 |
| `fd.uv3` | `float2` | UV3 |
| `fd.uvMain` | `float2` | メインカラー用UV（タイリング・オフセット適用済み） |
| `fd.uvMat` | `float2` | MatCap用UV |
| `fd.positionOS` | `float3` | オブジェクト空間座標 |
| `fd.positionWS` | `float3` | ワールド空間座標 |
| `fd.positionCS` | `float4` | クリップ空間座標 |
| `fd.positionSS` | `float4` | スクリーン空間座標 |
| `fd.TBN` | `float3x3` | 接線空間行列 |

---

### フラグメントシェーダー 注入ポイント一覧

`BEFORE_` は処理の直前に実行、`OVERRIDE_` は処理を上書き（既存処理を無効化）する。

| キーワード | 推奨プレフィックス | 主な用途 |
|---|---|---|
| `UNPACK_V2F` | `BEFORE_` | v2f展開前の前処理（`input` と `fd` の両方が使えるのはここのみ） |
| `ANIMATE_MAIN_UV` | `BEFORE_` / `OVERRIDE_` | メインUVアニメーション前後 |
| `ANIMATE_OUTLINE_UV` | `BEFORE_` / `OVERRIDE_` | アウトラインUVアニメーション |
| `PARALLAX` | `BEFORE_` / `OVERRIDE_` | 視差マップ処理 |
| `MAIN` | `BEFORE_` / `OVERRIDE_` | **メインカラー（アルベド）処理 ← 最多利用** |
| `OUTLINE_COLOR` | `BEFORE_` / `OVERRIDE_` | アウトライン色処理 |
| `FUR` | `BEFORE_` / `OVERRIDE_` | ファー処理 |
| `ALPHAMASK` | `BEFORE_` / `OVERRIDE_` | アルファマスク処理 |
| `DISSOLVE` | `BEFORE_` / `OVERRIDE_` | ディゾルブ処理 |
| `NORMAL_1ST` | `BEFORE_` / `OVERRIDE_` | 1枚目ノーマルマップ処理 |
| `NORMAL_2ND` | `BEFORE_` / `OVERRIDE_` | 2枚目ノーマルマップ処理 |
| `ANISOTROPY` | `BEFORE_` / `OVERRIDE_` | 異方性反射処理 |
| `AUDIOLINK` | `BEFORE_` / `OVERRIDE_` | AudioLink処理 |
| `MAIN2ND` | `BEFORE_` / `OVERRIDE_` | メインカラー2nd処理 |
| `MAIN3RD` | `BEFORE_` / `OVERRIDE_` | メインカラー3rd処理 |
| `SHADOW` | `BEFORE_` / `OVERRIDE_` | **影処理 ← 影の見た目を変えたい場合** |
| `BACKLIGHT` | `BEFORE_` / `OVERRIDE_` | 逆光ライト処理 |
| `REFRACTION` | `BEFORE_` / `OVERRIDE_` | 屈折処理 |
| `REFLECTION` | `BEFORE_` / `OVERRIDE_` | 反射処理 |
| `MATCAP` | `BEFORE_` / `OVERRIDE_` | MatCap処理 |
| `MATCAP_2ND` | `BEFORE_` / `OVERRIDE_` | MatCap 2nd処理 |
| `RIMLIGHT` | `BEFORE_` / `OVERRIDE_` | **リムライト処理** |
| `GLITTER` | `BEFORE_` / `OVERRIDE_` | グリッター（ラメ）処理 |
| `EMISSION_1ST` | `BEFORE_` / `OVERRIDE_` | **1枚目エミッション処理** |
| `EMISSION_2ND` | `BEFORE_` / `OVERRIDE_` | 2枚目エミッション処理 |
| `DISSOLVE_ADD` | `BEFORE_` / `OVERRIDE_` | ディゾルブ境界発光処理 |
| `BLEND_EMISSION` | `BEFORE_` / `OVERRIDE_` | エミッション合成 |
| `DISTANCE_FADE` | `BEFORE_` / `OVERRIDE_` | 距離フェード処理 |
| `FOG` | `BEFORE_` / `OVERRIDE_` | フォグ処理 |
| `OUTPUT` | `BEFORE_` / `OVERRIDE_` | **最終出力 ← ポストプロセス的な後処理** |

---

### `BEFORE_UNPACK_V2F` の使用例
v2f（`input`）と lilFragData（`fd`）の両方が利用できる唯一の場所。

```hlsl
// 例: UV を fd に手動コピー（通常は不要だが細かい制御に使う）
#define BEFORE_UNPACK_V2F \
    fd.uv0 = input.uv0;
```

---

### `BEFORE_MAIN` / `OVERRIDE_MAIN` の使用例
メインカラー（アルベド）への最もシンプルな介入点。

```hlsl
// アルベドにカスタム色をブレンド（処理の前に適用）
#define BEFORE_MAIN \
    fd.albedo = lerp(fd.albedo, _CustomColor.rgb, _CustomStrength);

// アルベドを完全に上書き（処理そのものを差し替え）
#define OVERRIDE_MAIN \
    fd.col = _CustomColor;
```

---

### `BEFORE_EMISSION_1ST` / `OVERRIDE_EMISSION_1ST` の使用例

```hlsl
// AudioLink に連動したエミッション追加
#define BEFORE_EMISSION_1ST \
    if (AudioLinkIsAvailable()) { \
        float audioData = AudioLinkData(ALPASS_AUDIOLINK + uint2(0, 0)).r; \
        fd.emissionColor += _CustomEmColor.rgb * audioData; \
    }
```

---

### `BEFORE_OUTPUT` / `OVERRIDE_OUTPUT` の使用例
全処理後の最終調整。

```hlsl
// グレースケール変換（彩度ゼロ）
#define BEFORE_OUTPUT \
    float gray = dot(fd.col.rgb, float3(0.299, 0.587, 0.114)); \
    fd.col.rgb = lerp(fd.col.rgb, float3(gray,gray,gray), _CustomGrayscale);
```

---

## パス判定マクロ（特定パスのみで処理する場合）

```hlsl
#if defined(LIL_PASS_FORWARD)
    // ForwardBase / UniversalForward / ForwardOnly / SRPDefaultUnlit
#endif

#if defined(LIL_PASS_FORWARDADD)
    // ForwardAdd（Built-in RP のみ）
#endif

#if defined(LIL_PASS_SHADOWCASTER)
    // ShadowCaster
#endif

#if defined(LIL_PASS_DEPTHONLY)
    // DepthOnly（URP / HDRP）
#endif

#if defined(LIL_PASS_DEPTHNORMALS)
    // DepthNormals（URP）
#endif

#if defined(LIL_PASS_MOTIONVECTORS)
    // MotionVectors（HDRP）
#endif

#if defined(LIL_PASS_META)
    // META パス
#endif
```

---

## テクスチャサンプリングマクロ

| マクロ | 用途 |
|---|---|
| `LIL_SAMPLE_2D(tex, samp, uv)` | 通常の2Dサンプリング（フラグメントシェーダー用） |
| `LIL_SAMPLE_2D_LOD(tex, samp, uv, lod)` | LOD指定サンプリング（**頂点シェーダー内では必須**） |

```hlsl
// フラグメントシェーダーでのサンプリング
float mask = LIL_SAMPLE_2D(_CustomMaskTex, sampler_CustomMaskTex, fd.uv0).r;

// 頂点シェーダー内でのサンプリング（LOD指定必須）
float wave = LIL_SAMPLE_2D_LOD(_CustomWaveMask, sampler_linear_repeat, input.uv0, 0).r;
```

---

## 時間マクロ

| マクロ | 説明 |
|---|---|
| `LIL_TIME` | 現在の時間（`_Time.y` に相当、パイプライン抽象化済み） |

```hlsl
// 正しい（パイプライン非依存）
float wave = sin(LIL_TIME * _CustomSpeed);

// 非推奨（Built-in RP でしか確実に動作しない）
float wave = sin(_Time.y * _CustomSpeed);
```

---

## マクロ記述の注意点

1. **バックスラッシュの後に空白・コメントを置かない（コンパイルエラーの原因）**
2. **最終行にバックスラッシュは不要**
3. **各HLSL文末にセミコロンが必要**

```hlsl
// 正しい形式
#define BEFORE_MAIN \
    float mask = LIL_SAMPLE_2D(_CustomTex, sampler_CustomTex, fd.uv0).r; \
    fd.col.rgb += _CustomColor.rgb * mask;

// 誤り（最終行のバックスラッシュ）
#define BEFORE_MAIN \
    float mask = LIL_SAMPLE_2D(_CustomTex, sampler_CustomTex, fd.uv0).r; \
    fd.col.rgb += _CustomColor.rgb * mask;  \   ← ここのバックスラッシュは不要
```
