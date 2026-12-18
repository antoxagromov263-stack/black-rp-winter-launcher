using UnityEngine;

[RequireComponent(typeof(Rigidbody))]
public class ThirdPersonController : MonoBehaviour
{
    public float walkSpeed = 4.5f;
    public float runSpeed = 7.5f;
    public float jumpForce = 5.5f;
    public Transform CameraTransform;

    public Vector2 MoveInput { get; set; }
    public bool RunHeld { get; set; }

    Rigidbody body;
    bool jumpRequested;

    void Awake()
    {
        body = GetComponent<Rigidbody>();
        body.interpolation = RigidbodyInterpolation.Interpolate;
    }

    public void Jump() { jumpRequested = true; }

    void FixedUpdate()
    {
        Vector3 forward = CameraTransform ? CameraTransform.forward : Vector3.forward;
        Vector3 right = CameraTransform ? CameraTransform.right : Vector3.right;
        forward.y = 0f;
        right.y = 0f;
        forward.Normalize();
        right.Normalize();

        Vector3 direction = right * MoveInput.x + forward * MoveInput.y;
        direction = Vector3.ClampMagnitude(direction, 1f);

        float speed = RunHeld ? runSpeed : walkSpeed;
        Vector3 currentVelocity = body.velocity;
        body.velocity = new Vector3(direction.x * speed, currentVelocity.y, direction.z * speed);

        if (direction.sqrMagnitude > 0.02f)
        {
            Quaternion desired = Quaternion.LookRotation(direction);
            transform.rotation = Quaternion.Slerp(transform.rotation, desired, Time.fixedDeltaTime * 10f);
        }

        if (jumpRequested && Mathf.Abs(body.velocity.y) < 0.08f)
            body.AddForce(Vector3.up * jumpForce, ForceMode.VelocityChange);

        jumpRequested = false;
    }
}
