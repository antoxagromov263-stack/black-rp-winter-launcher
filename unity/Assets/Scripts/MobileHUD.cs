using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

public class MobileHUD : MonoBehaviour
{
    ThirdPersonController player;
    ThirdPersonCamera gameCamera;
    VehicleController activeVehicle;
    Text vehicleHint;

    void Start()
    {
        player = FindObjectOfType<ThirdPersonController>();
        gameCamera = FindObjectOfType<ThirdPersonCamera>();

        var canvas = new GameObject("HUD Canvas").AddComponent<Canvas>();
        canvas.renderMode = RenderMode.ScreenSpaceOverlay;
        var scaler = canvas.gameObject.AddComponent<CanvasScaler>();
        scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
        scaler.referenceResolution = new Vector2(1920, 1080);
        canvas.gameObject.AddComponent<GraphicRaycaster>();

        if (!FindObjectOfType<EventSystem>())
            new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));

        // Right-side transparent area for camera swipes. Buttons are created after it,
        // so they remain on top and receive their own touches.
        var look = new GameObject("Touch Camera Area", typeof(RectTransform), typeof(Image), typeof(TouchCameraArea));
        look.transform.SetParent(canvas.transform, false);
        var lookRect = look.GetComponent<RectTransform>();
        lookRect.anchorMin = new Vector2(.42f, .12f);
        lookRect.anchorMax = new Vector2(1f, 1f);
        lookRect.offsetMin = lookRect.offsetMax = Vector2.zero;
        look.GetComponent<Image>().color = new Color(1, 1, 1, .001f);
        look.GetComponent<TouchCameraArea>().targetCamera = gameCamera;

        CreateJoystick(canvas.transform);
        MakeButton(canvas.transform, "JUMP", new Vector2(-145, 145), new Vector2(128, 128), () => { if (player) player.Jump(); });
        MakeButton(canvas.transform, "RUN", new Vector2(-300, 140), new Vector2(112, 96), ToggleRun);
        MakeButton(canvas.transform, "CAR", new Vector2(-145, 290), new Vector2(128, 88), ToggleVehicle);

        vehicleHint = MakeText(canvas.transform, "CAR: find a vehicle nearby", new Vector2(28, -62), 18);
        vehicleHint.alignment = TextAnchor.UpperLeft;

        var title = MakeText(canvas.transform, "FROST DISTRICT  •  SUNSET BAY", new Vector2(28, -24), 22);
        title.alignment = TextAnchor.UpperLeft;
    }

    void ToggleRun()
    {
        if (player) player.RunHeld = !player.RunHeld;
    }

    void ToggleVehicle()
    {
        if (activeVehicle != null)
        {
            ExitVehicle();
            return;
        }

        if (!player) return;
        VehicleController[] vehicles = FindObjectsOfType<VehicleController>();
        VehicleController nearest = null;
        float bestDistance = 7.5f;
        foreach (VehicleController vehicle in vehicles)
        {
            float distance = Vector3.Distance(player.transform.position, vehicle.transform.position);
            if (distance < bestDistance)
            {
                bestDistance = distance;
                nearest = vehicle;
            }
        }

        if (nearest == null)
        {
            if (vehicleHint) vehicleHint.text = "No vehicle nearby";
            return;
        }

        activeVehicle = nearest;
        activeVehicle.SetOccupied(true);
        player.MoveInput = Vector2.zero;
        player.RunHeld = false;
        player.enabled = false;
        Collider playerCollider = player.GetComponent<Collider>();
        if (playerCollider) playerCollider.enabled = false;
        Rigidbody playerBody = player.GetComponent<Rigidbody>();
        if (playerBody)
        {
            playerBody.velocity = Vector3.zero;
            playerBody.isKinematic = true;
        }
        foreach (Renderer renderer in player.GetComponentsInChildren<Renderer>())
            renderer.enabled = false;

        gameCamera.target = activeVehicle.transform;
        if (vehicleHint) vehicleHint.text = "DRIVING • CAR to exit";
    }

    void ExitVehicle()
    {
        if (!player || !activeVehicle) return;
        activeVehicle.SetOccupied(false);
        player.transform.position = activeVehicle.transform.position + activeVehicle.transform.right * 2.2f + Vector3.up;
        player.transform.rotation = activeVehicle.transform.rotation;

        Rigidbody playerBody = player.GetComponent<Rigidbody>();
        if (playerBody) playerBody.isKinematic = false;
        Collider playerCollider = player.GetComponent<Collider>();
        if (playerCollider) playerCollider.enabled = true;
        foreach (Renderer renderer in player.GetComponentsInChildren<Renderer>())
            renderer.enabled = true;
        player.enabled = true;
        gameCamera.target = player.transform;
        activeVehicle = null;
        if (vehicleHint) vehicleHint.text = "CAR: find a vehicle nearby";
    }

    void CreateJoystick(Transform parent)
    {
        var root = new GameObject("Movement Joystick", typeof(RectTransform), typeof(Image), typeof(VirtualJoystick));
        root.transform.SetParent(parent, false);
        var rect = root.GetComponent<RectTransform>();
        rect.anchorMin = rect.anchorMax = new Vector2(0, 0);
        rect.pivot = new Vector2(0, 0);
        rect.anchoredPosition = new Vector2(65, 65);
        rect.sizeDelta = new Vector2(220, 220);
        var image = root.GetComponent<Image>();
        image.color = new Color(.05f, .18f, .24f, .48f);

        var knob = new GameObject("Knob", typeof(RectTransform), typeof(Image));
        knob.transform.SetParent(root.transform, false);
        var knobRect = knob.GetComponent<RectTransform>();
        knobRect.anchorMin = knobRect.anchorMax = new Vector2(.5f, .5f);
        knobRect.pivot = new Vector2(.5f, .5f);
        knobRect.sizeDelta = new Vector2(86, 86);
        knob.GetComponent<Image>().color = new Color(.2f, .72f, .86f, .9f);

        var joystick = root.GetComponent<VirtualJoystick>();
        joystick.player = player;
        joystick.radius = 90f;
    }

    Button MakeButton(Transform parent, string label, Vector2 offset, Vector2 size, UnityEngine.Events.UnityAction action)
    {
        var go = new GameObject(label, typeof(RectTransform), typeof(Image), typeof(Button));
        go.transform.SetParent(parent, false);
        var rt = go.GetComponent<RectTransform>();
        rt.anchorMin = rt.anchorMax = new Vector2(1, 0);
        rt.pivot = new Vector2(1, 0);
        rt.anchoredPosition = offset;
        rt.sizeDelta = size;
        go.GetComponent<Image>().color = new Color(.08f, .48f, .65f, .88f);
        go.GetComponent<Button>().onClick.AddListener(action);

        var text = MakeText(go.transform, label, Vector2.zero, 23);
        text.alignment = TextAnchor.MiddleCenter;
        var textRect = text.rectTransform;
        textRect.anchorMin = Vector2.zero;
        textRect.anchorMax = Vector2.one;
        textRect.offsetMin = textRect.offsetMax = Vector2.zero;
        return go.GetComponent<Button>();
    }

    Text MakeText(Transform parent, string value, Vector2 pos, int size)
    {
        var go = new GameObject("Label", typeof(RectTransform), typeof(Text));
        go.transform.SetParent(parent, false);
        var text = go.GetComponent<Text>();
        text.text = value;
        text.font = Resources.GetBuiltinResource<Font>("Arial.ttf");
        text.fontSize = size;
        text.color = Color.white;
        text.rectTransform.anchorMin = text.rectTransform.anchorMax = new Vector2(0, 1);
        text.rectTransform.pivot = new Vector2(0, 1);
        text.rectTransform.anchoredPosition = pos;
        text.rectTransform.sizeDelta = new Vector2(700, 50);
        return text;
    }
}
