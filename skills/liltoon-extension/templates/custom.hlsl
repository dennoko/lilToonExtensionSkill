// =============================================================================
// custom.hlsl — lilToon 2.x 拡張シェーダー ロジック本体テンプレート
// =============================================================================
// 対象バージョン: lilToon 2.x.x
// 参照: https://lilxyzw.github.io/lilToon/ja_JP/dev/custom_shader.html
//
// 重要: フラグメントシェーダーのデータは fd (lilFragData) 経由でアクセスする
//   fd.col      = 最終出力色 (float4)
//   fd.albedo   = アルベド色 (float3)
//   fd.N        = 法線 (float3)
//   fd.V        = ビュー方向 (float3)
//   fd.uv0      = UV0 (float2)
//   fd.positionWS = ワールド座標 (float3)
//
// 重要: 頂点シェーダーの座標は vertexInput / vertexNormalInput 経由でアクセスする
//   vertexInput.positionWS       = ワールド座標
//   vertexNormalInput.normalWS   = ワールド法線
//
// RULE: lilToonコアファイルを編集しないこと
// RULE: 変数名には _Custom 接頭辞を付けること
// RULE: #pragma multi_compile / shader_feature を追加しないこと
// =============================================================================

#ifndef CUSTOM_INCLUDED
#define CUSTOM_INCLUDED

// =============================================================================
// SECTION 1: プロパティ変数宣言（CBUFFER内に追加される）
// =============================================================================
#define LIL_CUSTOM_PROPERTIES \
    float4  _CustomEffectColor; \
    float   _CustomEffectStrength; \
    float   _CustomFeatureEnabled;

// =============================================================================
// SECTION 2: テクスチャ宣言
// =============================================================================
// #define LIL_CUSTOM_TEXTURES \
//     TEXTURE2D(_CustomMaskTex); \
//     SAMPLER(sampler_CustomMaskTex);

// =============================================================================
// SECTION 3: v2f 構造体への追加メンバー
// =============================================================================
// #define LIL_CUSTOM_V2F_MEMBER(type, name) \
//     type name;

// =============================================================================
// SECTION 4: 頂点シェーダー — オブジェクト空間（変位はこちらが推奨）
// =============================================================================
// 利用可能: input(appdata), uvMain(float2), positionOS(float4)
// テクスチャサンプリングは LOD 指定が必要: LIL_SAMPLE_2D_LOD(tex, samp, uv, lod)
// =============================================================================
// #define LIL_CUSTOM_VERTEX_OS \
//     positionOS.xyz += sin(LIL_TIME * _CustomSpeed) * _CustomAmount * float3(0,1,0);

// =============================================================================
// SECTION 5: 頂点シェーダー — ワールド空間
// =============================================================================
// 利用可能: input(appdata), uvMain(float2),
//           vertexInput(lilVertexPositionInputs), vertexNormalInput(lilVertexNormalInputs)
// 座標変位: vertexInput.positionWS += vertexNormalInput.normalWS * offset;
// =============================================================================
// #define LIL_CUSTOM_VERTEX_WS \
//     float offset = sin(LIL_TIME * _CustomSpeed) * _CustomAmount; \
//     vertexInput.positionWS += vertexNormalInput.normalWS * offset;

// =============================================================================
// SECTION 6: フラグメントシェーダー — v2f 展開前の前処理
// =============================================================================
// 利用可能: fd(lilFragData, 未初期化部分あり), input(v2f)
// 主な用途: UV の手動オーバーライド
// =============================================================================
// #define BEFORE_UNPACK_V2F \
//     fd.uv0 = input.uv0;

// =============================================================================
// SECTION 7: メインカラー処理への介入（最も多用する）
// =============================================================================
// 利用可能: fd.col(float4), fd.albedo(float3), fd.N(float3), fd.V(float3),
//           fd.uv0(float2), fd.uvMain(float2), fd.positionWS(float3)
// BEFORE_MAIN  : メイン処理の前に実行（元の処理も続けて走る）
// OVERRIDE_MAIN: メイン処理そのものを差し替える
// =============================================================================
#define BEFORE_MAIN \
    if (_CustomFeatureEnabled > 0.5) { \
        fd.col.rgb = lerp(fd.col.rgb, _CustomEffectColor.rgb, _CustomEffectStrength * _CustomEffectColor.a); \
    }

// =============================================================================
// SECTION 8: エミッション処理への介入（オプション）
// =============================================================================
// 利用可能: fd.emissionColor(float3), fd.col(float4) 等
// =============================================================================
// #define BEFORE_EMISSION_1ST \
//     fd.emissionColor += _CustomEmissiveColor.rgb * _CustomEmissiveStrength;

// =============================================================================
// SECTION 9: 最終出力への介入（ポストプロセス的な処理）
// =============================================================================
// 利用可能: fd.col(float4) ← ここが最終的な出力色
// =============================================================================
// #define BEFORE_OUTPUT \
//     float gray = dot(fd.col.rgb, float3(0.299, 0.587, 0.114)); \
//     fd.col.rgb = lerp(fd.col.rgb, float3(gray,gray,gray), _CustomGrayscale);

#endif // CUSTOM_INCLUDED
