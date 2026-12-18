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

    void Awake()
    {
        baseRect = GetComponent<RectTransform>();
        knob = transform.Find("Knob").GetComponent<RectTransform>();
    }

    public void OnPointerDown(PointerEventData eventData) => OnDrag(eventData);
    public void OnBeginDrag(PointerEventData eventData) => OnDrag(eventData);

    public void OnDrag(PointerEventData eventData)
    {
        if (!RectTransformUtility.ScreenPointToLocalPointInRectangle(baseRect, eventData.position, eventData.pressEventCamera, out var local))
            return;

        input = Vector2.ClampMagnitude(local / radius, 1f);
        knob.anchoredPosition = input * radius;
        if (player) player.MoveInput = input;
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        input = Vector2.zero;
        knob.anchoredPosition = Vector2.zero;
        if (player) player.MoveInput = Vector2.zero;
    }
}
