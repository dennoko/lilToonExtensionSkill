// =============================================================================
// CustomInspector.cs — lilToon 2.x 拡張シェーダー カスタムインスペクター テンプレート
// =============================================================================
// 対象バージョン: lilToon 2.x.x
// 参照: https://lilxyzw.github.io/lilToon/ja_JP/dev/custom_shader.html
//
// 配置場所: Assets/Editor/ 以下（Editorフォルダ内必須）
// 名前空間とクラス名を lilCustomShaderDatas.lilblock の EditorName と一致させること
//   lilblock:    EditorName "MyNamespace.MyShaderInspector"
//   このファイル: namespace MyNamespace { public class MyShaderInspector : ShaderGUI }
// =============================================================================

using UnityEditor;
using UnityEngine;

namespace MyNamespace
{
    public class MyShaderInspector : ShaderGUI
    {
        // ─── プロパティキャッシュ ──────────────────────────────────────────────
        MaterialProperty _CustomFeatureEnabled;
        MaterialProperty _CustomEffectColor;
        MaterialProperty _CustomEffectStrength;
        MaterialProperty _CustomSpeed;
        MaterialProperty _CustomAmount;
        MaterialProperty _CustomMaskTex;

        // ─── GUI エントリポイント ──────────────────────────────────────────────
        public override void OnGUI(MaterialEditor materialEditor, MaterialProperty[] props)
        {
            LoadCustomProperties(props);

            // lilToon の標準GUIを描画する場合（lilToon の GUI ヘルパーを利用）
            // base.OnGUI(materialEditor, props);
            // ↑ 必要に応じて有効化。通常は独自GUIのみで良い。

            DrawCustomProperties(materialEditor, props);
        }

        // ─── プロパティの読み込み ──────────────────────────────────────────────
        void LoadCustomProperties(MaterialProperty[] props)
        {
            // false: プロパティが見つからなくてもエラーにしない
            _CustomFeatureEnabled = FindProperty("_CustomFeatureEnabled", props, false);
            _CustomEffectColor    = FindProperty("_CustomEffectColor",    props, false);
            _CustomEffectStrength = FindProperty("_CustomEffectStrength", props, false);
            _CustomSpeed          = FindProperty("_CustomSpeed",          props, false);
            _CustomAmount         = FindProperty("_CustomAmount",         props, false);
            _CustomMaskTex        = FindProperty("_CustomMaskTex",        props, false);
        }

        // ─── カスタムプロパティのGUI描画 ──────────────────────────────────────
        void DrawCustomProperties(MaterialEditor materialEditor, MaterialProperty[] props)
        {
            EditorGUILayout.Space();
            EditorGUILayout.LabelField("Custom Effect Settings", EditorStyles.boldLabel);
            EditorGUI.indentLevel++;

            // ─ 機能スイッチ（float プロパティをトグルとして表示） ─
            if (_CustomFeatureEnabled != null)
            {
                EditorGUI.BeginChangeCheck();
                bool enabled = EditorGUILayout.Toggle(
                    "Enable Custom Effect",
                    _CustomFeatureEnabled.floatValue > 0.5f
                );
                if (EditorGUI.EndChangeCheck())
                    _CustomFeatureEnabled.floatValue = enabled ? 1.0f : 0.0f;
            }

            // ─ 機能が有効な場合のみプロパティを表示 ─
            bool isEnabled = _CustomFeatureEnabled != null && _CustomFeatureEnabled.floatValue > 0.5f;
            EditorGUI.BeginDisabledGroup(!isEnabled);
            {
                if (_CustomEffectColor != null)
                    materialEditor.ShaderProperty(_CustomEffectColor, "Effect Color");

                if (_CustomEffectStrength != null)
                    materialEditor.ShaderProperty(_CustomEffectStrength, "Strength");

                if (_CustomSpeed != null)
                    materialEditor.ShaderProperty(_CustomSpeed, "Animation Speed");

                if (_CustomAmount != null)
                    materialEditor.ShaderProperty(_CustomAmount, "Animation Amount");

                if (_CustomMaskTex != null)
                    materialEditor.ShaderProperty(_CustomMaskTex, "Mask Texture");
            }
            EditorGUI.EndDisabledGroup();

            EditorGUI.indentLevel--;

            // ─ マテリアル共通設定（レンダリングキュー等） ─
            materialEditor.RenderQueueField();
            materialEditor.EnableInstancingField();
        }
    }
}

// =============================================================================
// 利用可能な lilToon GUI ユーティリティ（lilToon の Editor ヘルパー参照）
//
// スタイル（lilEditorGUI.boxOuter 等）:
//   boxOuter        : プロパティボックス外側
//   boxInnerHalf    : プロパティボックス内側（ラベルあり）
//   boxInner        : プロパティボックス内側（ラベルなし）
//   customBox       : Unity デフォルト風（縁取り付き）
//   customToggleFont: 太字フォント
//
// 関数（要 using lilToon; および Assembly Definition References への lilToon.Editor 追加）:
//   bool Foldout(string title, string help, bool display)  → Foldout 描画
//   void DrawLine()                                        → 区切り線描画
//   void DrawWebButton(string text, string URL)            → Webボタン描画
//   void LoadCustomLanguage(string langFileGUID)           → 言語ファイル読み込み
// =============================================================================
