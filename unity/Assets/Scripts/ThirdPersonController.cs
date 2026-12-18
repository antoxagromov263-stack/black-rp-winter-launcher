using UnityEngine;

[RequireComponent(typeof(Rigidbody))]
public class ThirdPersonController : MonoBehaviour
{
    [Header("Movement")]
    public float walkSpeed = 4.5f;
    public float runSpeed = 7.5f;
    public float acceleration = 18f;
    public float jumpForce = 5.5f;
    public Transform CameraTransform;

    public Vector2 MoveInput { get; set; }
    public bool RunHeld { get; set; }

    Rigidbody body;
    bool jumpRequested;
    bool grounded;

    void Awake()
    {
        body = GetComponent<Rigidbody>();
        body.interpolation = RigidbodyInterpolation.Interpolate;
        body.collisionDetectionMode = CollisionDetectionMode.Continuous;
        body.constraints = RigidbodyConstraints.FreezeRotation;
    }

    public void Jump()
    {
        jumpRequested = true;
    }

    void FixedUpdate()
    {
        Vector3 forward = CameraTransform ? CameraTransform.forward : Vector3.forward;
        Vector3 right = CameraTransform ? CameraTransform.right : Vector3.right;
        forward.y = 0f;
        right.y = 0f;
        forward.Normalize();
        right.Normalize();

        Vector3 direction = Vector3.ClampMagnitude(right * MoveInput.x + forward * MoveInput.y, 1f);
        float speed = RunHeld ? runSpeed : walkSpeed;

        Vector3 velocity = body.velocity;
        Vector3 targetHorizontal = direction * speed;
        Vector3 currentHorizontal = new Vector3(velocity.x, 0f, velocity.z);
        Vector3 nextHorizontal = Vector3.MoveTowards(
            currentHorizontal,
            targetHorizontal,
            acceleration * Time.fixedDeltaTime
        );
        body.velocity = new Vector3(nextHorizontal.x, velocity.y, nextHorizontal.z);

        if (direction.sqrMagnitude > 0.02f)
        {
            Quaternion desired = Quaternion.LookRotation(direction);
            transform.rotation = Quaternion.Slerp(transform.rotation, desired, Time.fixedDeltaTime * 10f);
        }

        if (jumpRequested && grounded)
        {
            body.AddForce(Vector3.up * jumpForce, ForceMode.VelocityChange);
            grounded = false;
        }

        jumpRequested = false;
    }

    void OnCollisionStay(Collision collision)
    {
        for (int i = 0; i < collision.contactCount; i++)
        {
            if (collision.GetContact(i).normal.y > 0.55f)
            {
                grounded = true;
                return;
            }
        }
    }

    void OnCollisionExit(Collision collision)
    {
        grounded = false;
    }
}
