# VRChat向けシェーダー最適化ガイドライン

---

## シェーダーキーワード制限

### 制限値
- **グローバルキーワード上限: 256個**（Unity全体で共有）
- VRChatワールドには他プレイヤーのアバターが多数存在するため、
  キーワードを追加するたびにワールド全体のリソースが圧迫される。

### キーワード生成を避ける実装パターン

**禁止: キーワードによる分岐**
```hlsl
// これらは新規キーワードを生成する
#pragma multi_compile _ _CUSTOM_FEATURE_ON
#pragma shader_feature _MY_EFFECT
[Toggle] _EnableEffect ("Enable Effect", Float) = 0
```

**推奨: 動的分岐（float + if文）**
```hlsl
// Propertyは Float または Range で定義
_CustomFeatureEnabled ("Enable Effect", Float) = 0

// HLSL側は if文で分岐（GPU分岐予測で十分効率的）
if (_CustomFeatureEnabled > 0.5) {
    col.rgb += _CustomEffectColor.rgb;
}
```

**推奨: Unityビルトインキーワードの再利用**
```hlsl
// 新規キーワードを作らず既存のものを流用
#pragma multi_compile _ _NORMALMAP  // Unity標準キーワード
```

---

## Performance Rank とシェーダーの関係

VRChatのパフォーマンスランク（Excellent / Good / Medium / Poor / Very Poor）は
以下のシェーダー関連指標に影響される。

| 指標 | 影響度 | 推奨値（PC） | 推奨値（Quest） |
|---|---|---|---|
| Shader Pass数 | 高 | ≤ 4 | ≤ 2 |
| テクスチャ数 | 高 | ≤ 4（追加分） | ≤ 2（追加分） |
| テクスチャ解像度 | 中 | 最大2K | 最大1K |
| 追加命令数 | 中 | 過剰でなければOK | 最小限 |

---

## テクスチャ最適化

### RGBAパッキング（最重要）
複数のグレースケールマスクを1枚のRGBAテクスチャに統合する。

```
Before（非効率）:
- _CustomMaskTex1 (R only) → 1テクスチャサンプル
- _CustomMaskTex2 (R only) → 1テクスチャサンプル
- _CustomMaskTex3 (R only) → 1テクスチャサンプル
合計: 3サンプル

After（最適化）:
- _CustomPackedMasks (RGBA)
  R: マスク1
  G: マスク2
  B: マスク3
  A: 未使用 or マスク4
合計: 1サンプル
```

```hlsl
// パッキングされたマスクの使用例
#define LIL_CUSTOM_TEXTURES \
    TEXTURE2D(_CustomPackedMasks); \
    SAMPLER(sampler_CustomPackedMasks);

#define OVERRIDE_MAIN_ALBEDO \
    float4 masks = SAMPLE_TEXTURE2D(_CustomPackedMasks, sampler_CustomPackedMasks, input.uv0); \
    float breathMask    = masks.r; \
    float glitterMask   = masks.g; \
    float rimMask       = masks.b; \
    // masks.a は予備
```

### テクスチャ解像度の選択基準
- マスクテクスチャ: 512x512 で十分な場合が多い
- カラーテクスチャ: 1024x1024 を標準とし、4Kは避ける
- ノイズテクスチャ: 256x256 で十分

---

## Quest（Android）固有の制限

Quest版はPCより大幅に厳しい制限がある。

### Quest でのシェーダー追加制約
1. **テクスチャサンプリング数:** PCより少なくする（目安: 追加サンプルは2回以内）
2. **ALU命令数:** 複雑な数学計算（pow, sin の多用）は避ける
3. **テッセレーション:** Quest（OpenGLES）では使用不可
4. **ジオメトリシェーダー:** Quest では非サポート
5. **浮動小数点精度:** `half` 型（16bit）を積極的に使う

### Quest での `half` 型使用
```hlsl
// PCでは問題ないが Quest では精度不足になりうる
float3 normalWS = normalize(input.normalWS);

// Quest対応: half 型を優先
half3 normalWS = normalize(half3(input.normalWS));
half rim = pow(1.0h - saturate(dot(normalWS, half3(viewDir))), _CustomRimPower);
```

### Quest 向けコードの分岐
```hlsl
// lil_common_macro.hlsl のマクロで分岐可能（バージョン要確認）
#if defined(SHADER_API_GLES3) || defined(SHADER_API_GLES)
    // Quest / OpenGLES 向けの軽量実装
    col.rgb += _CustomEmissiveColor.rgb * 0.5;
#else
    // PC / Vulkan 向けの高品質実装
    float emission = AudioLinkData(...).r;
    col.rgb += _CustomEmissiveColor.rgb * emission;
#endif
```

---

## Built-in RP / URP 対応

lilToonは `lil_pipeline.hlsl` でパイプライン差異を吸収しているが、
拡張コード内でも意識が必要な箇所がある。

### ライト情報の取得（バージョン依存）
```hlsl
// Built-in RP
float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);

// URP（GetMainLight関数）
#if defined(LIL_SRP_VERSION_MAJOR)
    Light mainLight = GetMainLight();
    float3 lightDir = mainLight.direction;
#else
    float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
#endif
```

### クロスプラットフォームテクスチャサンプリング
```hlsl
// 常にこのマクロを使う（直接 tex2D を使わない）
float4 color = SAMPLE_TEXTURE2D(_CustomMyTex, sampler_CustomMyTex, uv);
```

---

## Shader Locking との互換性

lilToon の Shader Locking（最適化機能）は、マテリアル設定を元に
不要なコードをプリプロセッサで削除する。

**カスタム拡張との互換を保つためのルール:**
1. カスタム変数は `LIL_CUSTOM_PROPERTIES` で宣言し、CBUFFER に追加する
2. カスタムテクスチャは `LIL_CUSTOM_TEXTURES` で宣言する
3. 処理全体を独自の関数に切り出す場合は `custom_insert.hlsl` にインクルードする

---

## アバタービルドサイズの目安

| 項目 | 目安 |
|---|---|
| シェーダーパス追加 | 1パス追加 ≈ 描画負荷2倍（アウトライン等） |
| テクスチャ追加 | 2Kテクスチャ ≈ 4MB（非圧縮）→ 圧縮で約1/4 |
| 追加変数（float） | GPU負荷への影響は軽微 |
