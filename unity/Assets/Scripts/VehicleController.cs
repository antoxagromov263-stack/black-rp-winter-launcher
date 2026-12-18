using UnityEngine;

[RequireComponent(typeof(Rigidbody), typeof(BoxCollider))]
public class VehicleController : MonoBehaviour
{
    [Header("Driving")]
    public float acceleration = 12f;
    public float reverseAcceleration = 7f;
    public float maxSpeed = 18f;
    public float reverseMaxSpeed = 6f;
    public float steeringSpeed = 85f;
    public float grip = 5f;

    public Vector2 DriveInput { get; set; }
    public bool IsOccupied { get; private set; }

    Rigidbody body;
    float throttle;
    float steering;

    void Awake()
    {
        body = GetComponent<Rigidbody>();
        body.mass = 1100f;
        body.drag = .35f;
        body.angularDrag = 3f;
        body.interpolation = RigidbodyInterpolation.Interpolate;
        body.collisionDetectionMode = CollisionDetectionMode.Continuous;
        body.constraints = RigidbodyConstraints.FreezeRotationX | RigidbodyConstraints.FreezeRotationZ;
        body.centerOfMass = new Vector3(0f, -.35f, 0f);
    }

    public void SetOccupied(bool occupied)
    {
        IsOccupied = occupied;
        DriveInput = Vector2.zero;
        if (!occupied) body.velocity = Vector3.zero;
    }

    void FixedUpdate()
    {
        if (!IsOccupied)
        {
            DriveInput = Vector2.zero;
            return;
        }

        throttle = DriveInput.y;
        steering = DriveInput.x;

        Vector3 forward = transform.forward;
        float forwardSpeed = Vector3.Dot(body.velocity, forward);

        if (throttle > 0f && forwardSpeed < maxSpeed)
            body.AddForce(forward * throttle * acceleration, ForceMode.Acceleration);
        else if (throttle < 0f && forwardSpeed > -reverseMaxSpeed)
            body.AddForce(forward * throttle * reverseAcceleration, ForceMode.Acceleration);

        float speedFactor = Mathf.Clamp01(Mathf.Abs(forwardSpeed) / 2f);
        float direction = forwardSpeed >= 0f ? 1f : -1f;
        float turn = steering * steeringSpeed * speedFactor * direction * Time.fixedDeltaTime;
        body.MoveRotation(body.rotation * Quaternion.Euler(0f, turn, 0f));

        Vector3 lateral = transform.right * Vector3.Dot(body.velocity, transform.right);
        body.AddForce(-lateral * grip, ForceMode.Acceleration);

        if (Mathf.Abs(throttle) < .05f)
            body.velocity = Vector3.MoveTowards(body.velocity, Vector3.zero, 1.8f * Time.fixedDeltaTime);
    }
}
