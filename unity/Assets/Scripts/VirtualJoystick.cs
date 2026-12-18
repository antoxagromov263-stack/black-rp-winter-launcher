using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

public class VirtualJoystick : MonoBehaviour, IPointerDownHandler, IBeginDragHandler, IDragHandler, IPointerUpHandler
{
    public ThirdPersonController player;
    public float radius = 90f;
    RectTransform baseRect;
    RectTransform knob;
    Vector2 input;
    VehicleController[] vehicles;

    void Awake()
    {
        baseRect = GetComponent<RectTransform>();
        knob = transform.Find("Knob").GetComponent<RectTransform>();
        vehicles = FindObjectsOfType<VehicleController>();
    }

    public void OnPointerDown(PointerEventData eventData) => OnDrag(eventData);
    public void OnBeginDrag(PointerEventData eventData) => OnDrag(eventData);

    public void OnDrag(PointerEventData eventData)
    {
        if (!RectTransformUtility.ScreenPointToLocalPointInRectangle(baseRect, eventData.position, eventData.pressEventCamera, out var local))
            return;

        input = Vector2.ClampMagnitude(local / radius, 1f);
        knob.anchoredPosition = input * radius;
        VehicleController occupiedVehicle = FindOccupiedVehicle();
        if (occupiedVehicle != null)
            occupiedVehicle.DriveInput = input;
        else if (player)
            player.MoveInput = input;
    }

    VehicleController FindOccupiedVehicle()
    {
        if (vehicles == null) vehicles = FindObjectsOfType<VehicleController>();
        foreach (VehicleController vehicle in vehicles)
            if (vehicle != null && vehicle.IsOccupied) return vehicle;
        return null;
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        input = Vector2.zero;
        knob.anchoredPosition = Vector2.zero;
        if (player) player.MoveInput = Vector2.zero;
        VehicleController occupiedVehicle = FindOccupiedVehicle();
        if (occupiedVehicle != null) occupiedVehicle.DriveInput = Vector2.zero;
    }
}
