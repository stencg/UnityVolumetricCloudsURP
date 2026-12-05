using UnityEditor;
using UnityEngine;
using Mode = VolumetricCloudsURP.CloudOcclusionEdgeMode;

[CustomPropertyDrawer(typeof(Mode))]
internal sealed class CloudOcclusionEdgeModeDrawer : PropertyDrawer
{
    private static readonly GUIContent[] Labels =
    {
        new GUIContent("None"), new GUIContent("Depth Edge Blur"),
        new GUIContent("Depth Edge Blur Debug"), new GUIContent("MSAA")
    };

    private static readonly int[] Values =
    {
        (int)Mode.None, (int)Mode.DepthEdgeBlur, (int)Mode.DepthEdgeBlurDebug, (int)Mode.MSAA
    };

    public override void OnGUI(Rect position, SerializedProperty property, GUIContent label)
    {
        EditorGUI.IntPopup(position, property, Labels, Values, label);
    }
}
