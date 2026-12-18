using UnityEngine;

public class ThirdPersonCamera : MonoBehaviour
{
    public Transform target;
    public float distance = 6f, height = 2.7f, sensitivity = 2f;
    float yaw;

    public void AddLookDelta(float deltaX)
    {
        yaw += deltaX * sensitivity;
    }

    void LateUpdate()
    {
        if (!target) return;
        // Mouse input remains available for editor/desktop testing.
        if (Input.mousePresent && Input.GetMouseButton(1))
            yaw += Input.GetAxis("Mouse X") * sensitivity;

        Quaternion rotation = Quaternion.Euler(12f, yaw, 0);
        Vector3 focus = target.position + Vector3.up * 1.35f;
        transform.position = focus + rotation * new Vector3(0, height, -distance);
        transform.rotation = Quaternion.LookRotation(focus - transform.position);
    }
}
