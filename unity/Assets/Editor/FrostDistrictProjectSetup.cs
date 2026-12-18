#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;
using System.IO;

public static class FrostDistrictProjectSetup
{
    [MenuItem("FROST DISTRICT/Create Main Game Scene")]
    public static void CreateMainGameScene()
    {
        const string folder = "Assets/Scenes";
        const string scenePath = folder + "/Main.unity";

        if (!AssetDatabase.IsValidFolder(folder))
            AssetDatabase.CreateFolder("Assets", "Scenes");

        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var bootstrap = new GameObject("WorldBootstrap");
        bootstrap.AddComponent<WorldBootstrap>();

        EditorSceneManager.SaveScene(scene, scenePath);
        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(scenePath, true)
        };

        AssetDatabase.SaveAssets();
        AssetDatabase.Refresh();
        EditorUtility.DisplayDialog(
            "FROST DISTRICT",
            "Main.unity created and added to Build Settings. Press Play to run the prototype.",
            "OK"
        );
    }
}
#endif
