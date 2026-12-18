using UnityEngine;
using UnityEngine.EventSystems;

public class TouchCameraArea : MonoBehaviour, IPointerDownHandler, IBeginDragHandler, IDragHandler
{
    public ThirdPersonCamera targetCamera;
    public float sensitivity = 0.18f;

    public void OnPointerDown(PointerEventData eventData) { }
    public void OnBeginDrag(PointerEventData eventData) { }

    public void OnDrag(PointerEventData eventData)
    {
        if (targetCamera != null)
            targetCamera.AddLookDelta(eventData.delta.x * sensitivity);
    }
}
