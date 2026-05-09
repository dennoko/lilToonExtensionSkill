// =============================================================================
// custom_insert.hlsl — lilToon 2.x 拡張シェーダー インクルード・宣言テンプレート
// =============================================================================
// 対象バージョン: lilToon 2.x.x
//
// このファイルは custom.hlsl より前に処理される。
// 以下の用途に使用する:
//   1. 外部ライブラリのインクルード（AudioLink 等）
//   2. appdata 構造体へのメンバー強制追加（LIL_REQUIRE_APP_*）
//   3. v2f 構造体へのメンバー強制追加（LIL_V2F_FORCE_*）
//   4. Unity 依存の関数・変数宣言
//   5. カスタムヘルパー関数の定義
//
// 注意: 特定パスでコンパイルエラーが出る場合は
//       #if defined(LIL_PASS_FORWARD) ... #endif で囲んで分岐するか
//       問題の定義を #undef してから再定義する
// =============================================================================

// =============================================================================
// SECTION 1: appdata への強制メンバー追加
// =============================================================================
// 頂点シェーダー内（LIL_CUSTOM_VERTEX_OS/WS）で input.uv1, input.color 等を
// 使いたい場合は対応するマクロを定義する

// #define LIL_REQUIRE_APP_TEXCOORD1     // input.uv1 を有効化
// #define LIL_REQUIRE_APP_TEXCOORD2     // input.uv2 を有効化
// #define LIL_REQUIRE_APP_COLOR         // input.color を有効化
// #define LIL_REQUIRE_APP_NORMAL        // input.normalOS を有効化
// #define LIL_REQUIRE_APP_TANGENT       // input.tangentOS を有効化
// #define LIL_REQUIRE_APP_VERTEXID      // input.vertexID を有効化

// =============================================================================
// SECTION 2: v2f への強制メンバー追加
// =============================================================================
// BEFORE_MAIN 等のフラグメントマクロで fd.N（法線）が必要な場合は有効化

// #define LIL_V2F_FORCE_NORMAL          // fd.N / normalWS を v2f に強制追加
// #define LIL_V2F_FORCE_TANGENT         // タンジェントを強制追加
// #define LIL_V2F_FORCE_BITANGENT       // バイタンジェントを強制追加

// =============================================================================
// SECTION 3: 外部インクルード
// =============================================================================

// AudioLink との連携（パッケージ "com.llealloo.audiolink" がインストール済みの場合）
// #include "Packages/com.llealloo.audiolink/Runtime/Shaders/AudioLink.hlsl"

// =============================================================================
// SECTION 4: カスタムヘルパー関数
// =============================================================================
// custom.hlsl のマクロ内ではインライン展開のみ可能なため、
// 複雑なロジックはここで関数として定義してからマクロから呼び出す

/*
// AudioLink ユーティリティ（AudioLink.hlsl インクルード後に有効）
float GetAudioBandIntensity(uint band)
{
    #if defined(AUDIOLINK_INCLUDED)
        if (!AudioLinkIsAvailable()) return 0.0;
        return AudioLinkData(ALPASS_AUDIOLINK + uint2(band, 0)).r;
    #else
        return 0.0;
    #endif
}
*/

/*
// カスタムリムライト関数
float3 CalcCustomRim(float3 N, float3 V, float power, float3 rimColor)
{
    float NdotV = saturate(dot(N, V));
    return rimColor * pow(1.0 - NdotV, power);
}
// 使用例（BEFORE_MAIN 内）:
//   fd.col.rgb += CalcCustomRim(fd.N, fd.V, _CustomRimPower, _CustomRimColor.rgb);
*/

// =============================================================================
// SECTION 5: パス固有の処理（特定パスのみでコードを有効化する場合）
// =============================================================================
/*
#if defined(LIL_PASS_FORWARD)
    // ForwardBase パスのみで実行したい処理
#endif

#if defined(LIL_PASS_SHADOWCASTER)
    // ShadowCaster パスでは不要な処理を無効化する例
    // #undef BEFORE_MAIN
#endif
*/
