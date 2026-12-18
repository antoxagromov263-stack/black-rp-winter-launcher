using UnityEngine;

[RequireComponent(typeof(Rigidbody))]
public class ThirdPersonController : MonoBehaviour
{
    public float walkSpeed=4.5f, runSpeed=7.5f, jumpForce=5.5f;
    public Vector2 MoveInput {get;set;}
    public bool RunHeld {get;set;}
    Rigidbody body;
    bool jump;
    void Awake(){body=GetComponent<Rigidbody>();body.interpolation=RigidbodyInterpolation.Interpolate;}
    public void Jump(){jump=true;}
    void FixedUpdate()
    {
        Vector3 dir=new Vector3(MoveInput.x,0,MoveInput.y);
        dir=Vector3.ClampMagnitude(dir,1);
        float speed=RunHeld?runSpeed:walkSpeed;
        Vector3 v=body.velocity; body.velocity=new Vector3(dir.x*speed,v.y,dir.z*speed);
        if(dir.sqrMagnitude>.02f) transform.rotation=Quaternion.Slerp(transform.rotation,Quaternion.LookRotation(dir),Time.fixedDeltaTime*10);
        if(jump && Mathf.Abs(body.velocity.y)<.08f) body.AddForce(Vector3.up*jumpForce,ForceMode.VelocityChange);
        jump=false;
    }
}
