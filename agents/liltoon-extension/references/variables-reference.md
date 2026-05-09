# 各注入ポイントで利用可能な変数リファレンス

> **対象バージョン:** lilToon 2.x.x  
> **出典:** https://lilxyzw.github.io/lilToon/ja_JP/dev/utilities.html

---

## フラグメントシェーダーの主役: `lilFragData`（`fd`）

lilToon 2.x のフラグメントシェーダーマクロ内では、`fd`（`lilFragData` 型）を通じてデータにアクセスする。
`col`, `viewDir` などのスタンドアロン変数は存在しない。

### `lilFragData` 完全メンバー表

**色情報**

| メンバー | 型 | 説明 |
|---|---|---|
| `fd.col` | `float4` | **最終出力色（RGBA）。OVERRIDE/BEFORE マクロで主にここを書き換える** |
| `fd.albedo` | `float3` | ベースカラー（ライティング前のアルベド） |
| `fd.emissionColor` | `float3` | 発光色の累積値 |
| `fd.lightColor` | `float3` | 受光色（ライトカラー） |

**座標・空間情報**

| メンバー | 型 | 説明 |
|---|---|---|
| `fd.positionOS` | `float3` | オブジェクト空間座標 |
| `fd.positionWS` | `float3` | ワールド空間座標 |
| `fd.positionCS` | `float4` | クリップ空間座標 |
| `fd.positionSS` | `float4` | スクリーン空間座標 |

**UV座標**

| メンバー | 型 | 説明 |
|---|---|---|
| `fd.uv0` | `float2` | UV0（メインUV、生値） |
| `fd.uv1` | `float2` | UV1 |
| `fd.uv2` | `float2` | UV2 |
| `fd.uv3` | `float2` | UV3 |
| `fd.uvMain` | `float2` | メインカラー用UV（タイリング・オフセット適用済み） |
| `fd.uvMat` | `float2` | MatCap用UV |

**法線・ベクトル**

| メンバー | 型 | 説明 |
|---|---|---|
| `fd.N` | `float3` | 法線（ワールド空間、正規化済み） |
| `fd.V` | `float3` | ビュー方向ベクトル（正規化済み、カメラ向き） |
| `fd.TBN` | `float3x3` | 接線空間行列（Normal→Tangent→Bitangent） |

---

## `BEFORE_UNPACK_V2F` 内で利用可能な変数

v2f が展開される前の段階。`fd` と `input`（v2f）の**両方**が利用できる唯一の場所。

| 変数 | 型 | 説明 |
|---|---|---|
| `fd` | `lilFragData` | フラグメントデータ（展開前で一部未初期化） |
| `input` | v2f | 生の v2f 構造体データ |
| `input.uv0` | `float2` | v2f 内の UV0 |

```hlsl
// 例: fd.uv0 を input.uv0 で上書き（通常は自動で行われるが手動制御したい場合）
#define BEFORE_UNPACK_V2F \
    fd.uv0 = input.uv0;
```

---

## `BEFORE_MAIN` / `OVERRIDE_MAIN` 内で利用可能な変数

メインカラー（アルベド）処理の介入点。最も一般的に使う場所。

| 変数 | 型 | 説明 |
|---|---|---|
| `fd.col` | `float4` | 現在の出力色 |
| `fd.albedo` | `float3` | アルベド色 |
| `fd.uv0`, `fd.uvMain` | `float2` | UV座標 |
| `fd.N` | `float3` | 法線 |
| `fd.V` | `float3` | ビュー方向 |
| `fd.positionWS` | `float3` | ワールド座標 |

```hlsl
// リムライト追加（fd.N と fd.V を使用）
#define BEFORE_MAIN \
    float NdotV = saturate(dot(fd.N, fd.V)); \
    float rim = pow(1.0 - NdotV, _CustomRimPower); \
    fd.col.rgb += _CustomRimColor.rgb * rim * _CustomRimStrength;
```

---

## `LIL_CUSTOM_VERTEX_OS` 内で利用可能な変数

オブジェクト空間での頂点処理。

| 変数 | 型 | 方向 | 説明 |
|---|---|---|---|
| `input` | `appdata` | `inout` | 頂点入力構造体 |
| `uvMain` | `float2` | `inout` | メインUV |
| `positionOS` | `float4` | `inout` | オブジェクト空間座標（**直接変位させる**） |
| `input.uv0` | `float2` | read | UV0（`LIL_REQUIRE_APP_TEXCOORD0` が必要） |
| `input.color` | `float4` | read | 頂点カラー（`LIL_REQUIRE_APP_COLOR` が必要） |
| `input.normalOS` | `float3` | read | 法線OS（`LIL_REQUIRE_APP_NORMAL` が必要） |

```hlsl
// 例: サイン波アニメーション（OS空間）
#define LIL_CUSTOM_VERTEX_OS \
    positionOS.xyz += sin(LIL_TIME * _CustomSpeed) * _CustomAmount * float3(0,1,0);
```

---

## `LIL_CUSTOM_VERTEX_WS` 内で利用可能な変数

ワールド空間での頂点処理。変位の多くはこちらを使う。

| 変数 | 型 | 方向 | 説明 |
|---|---|---|---|
| `input` | `appdata` | `inout` | 頂点入力構造体 |
| `uvMain` | `float2` | `inout` | メインUV |
| `vertexInput` | `lilVertexPositionInputs` | `inout` | 座標データ（下表参照） |
| `vertexNormalInput` | `lilVertexNormalInputs` | `inout` | 法線データ（下表参照） |

**`lilVertexPositionInputs` メンバー（`vertexInput.*`）:**

| メンバー | 型 | 説明 |
|---|---|---|
| `vertexInput.positionWS` | `float3` | ワールド座標（**ここを変更して頂点変位**） |
| `vertexInput.positionVS` | `float3` | ビュー空間座標 |
| `vertexInput.positionCS` | `float4` | クリップ空間座標 |
| `vertexInput.positionSS` | `float4` | スクリーン空間座標 |

**`lilVertexNormalInputs` メンバー（`vertexNormalInput.*`）:**

| メンバー | 型 | 説明 |
|---|---|---|
| `vertexNormalInput.normalWS` | `float3` | ワールド空間法線（正規化済み） |
| `vertexNormalInput.tangentWS` | `float3` | ワールド空間タンジェント |
| `vertexNormalInput.bitangentWS` | `float3` | ワールド空間バイタンジェント |

```hlsl
// 例: 法線方向への呼吸アニメーション（WS空間）
#define LIL_CUSTOM_VERTEX_WS \
    float offset = sin(LIL_TIME * _CustomBreathSpeed) * _CustomBreathAmount; \
    vertexInput.positionWS += vertexNormalInput.normalWS * offset;
```

---

## Unityビルトイン変数（全コンテキストで利用可能）

| 変数名 | 型 | 説明 |
|---|---|---|
| `LIL_TIME` | `float` | 現在時間（パイプライン抽象化済み、`_Time.y` 相当） |
| `_Time` | `float4` | x=t/20, y=t, z=t*2, w=t*3（直接使用は非推奨） |
| `_SinTime` | `float4` | sin(_Time) |
| `_CosTime` | `float4` | cos(_Time) |
| `_WorldSpaceCameraPos` | `float3` | カメラのワールド座標 |
| `_ScreenParams` | `float4` | x=幅, y=高さ |
| `unity_DeltaTime` | `float4` | x=deltaTime, y=1/deltaTime |

---

## HLSL 数学関数クイックリファレンス

| 関数 | 説明 | 典型的な使用例 |
|---|---|---|
| `saturate(x)` | 0〜1にクランプ | `saturate(dot(fd.N, fd.V))` |
| `lerp(a,b,t)` | 線形補間 | `lerp(fd.col.rgb, targetColor, mask)` |
| `step(edge, x)` | x >= edge なら1 | トゥーンシェーディングの境界 |
| `smoothstep(a,b,x)` | 滑らかな0→1 | 影の境界を滑らかに |
| `pow(x, n)` | べき乗 | `pow(NdotV, _RimPower)` |
| `normalize(v)` | 正規化 | `normalize(fd.N)` |
| `dot(a,b)` | 内積 | `dot(fd.N, fd.V)` |
| `sin(LIL_TIME * speed)` | 時間ベース波形 | アニメーション |
| `frac(x)` | 小数部分 | UVタイリング |
| `abs(x)` | 絶対値 | |
| `max(a,b)` / `min(a,b)` | 最大・最小 | クランプ処理 |
| `reflect(i,n)` | 反射ベクトル | スペキュラー計算 |
