using UnityEngine;
using UnityEngine.Rendering;
using System.Collections.Generic;

public class WorldBootstrap : MonoBehaviour
{
    readonly Dictionary<string, Material> materialCache = new Dictionary<string, Material>();
    [Header("District layout")]
    public int blocksX = 7;
    public int blocksZ = 9;
    public float blockSpacing = 24f;

    void Start()
    {
        Application.targetFrameRate = 30;
        QualitySettings.vSyncCount = 0;
        RenderSettings.ambientLight = new Color(.68f, .73f, .80f);
        RenderSettings.fog = true;
        RenderSettings.fogColor = new Color(.72f, .82f, .89f);
        RenderSettings.fogMode = FogMode.ExponentialSquared;
        RenderSettings.fogDensity = .0018f;

        var sun = new GameObject("Sun").AddComponent<Light>();
        sun.type = LightType.Directional;
        sun.transform.rotation = Quaternion.Euler(48f, -32f, 0f);
        sun.intensity = 1.0f;
        sun.shadows = LightShadows.Hard;

        BuildGround();
        BuildRoadGrid();
        BuildDistrict();
        BuildTraffic();
        SpawnPlayer();
        SpawnGameSystems();
    }

    Material Mat(Color c, float metallic = 0f)
    {
        string key = c.ToString() + "_" + metallic.ToString();
        if (materialCache.TryGetValue(key, out Material cached)) return cached;
        var m = new Material(Shader.Find("Standard"));
        m.color = c;
        m.metallic = metallic;
        m.SetFloat("_Glossiness", .28f);
        materialCache.Add(key, m);
        return m;
    }

    GameObject Cube(string name, Vector3 pos, Vector3 scale, Color color, bool solid = false)
    {
        var g = GameObject.CreatePrimitive(PrimitiveType.Cube);
        g.name = name; g.transform.position = pos; g.transform.localScale = scale;
        g.GetComponent<Renderer>().sharedMaterial = Mat(color);
        if (!solid) Destroy(g.GetComponent<Collider>());
        return g;
    }

    void BuildGround() => Cube("Terrain", new Vector3(0,-.6f,0), new Vector3(230,.8f,270), new Color(.78f,.84f,.88f));

    void BuildRoadGrid()
    {
        var asphalt = new Color(.16f,.19f,.23f);
        var concrete = new Color(.72f,.78f,.82f);
        for (int x=-3; x<=3; x++)
        {
            float px=x*blockSpacing;
            Cube("Road_NS",new Vector3(px,-.08f,0),new Vector3(9,.12f,260),asphalt);
            Cube("Sidewalk",new Vector3(px-5.3f,.0f,0),new Vector3(1.4f,.22f,260),concrete);
            Cube("Sidewalk",new Vector3(px+5.3f,.0f,0),new Vector3(1.4f,.22f,260),concrete);
            for(int z=-120;z<120;z+=12) Cube("LaneMark",new Vector3(px,-.005f,z),new Vector3(.13f,.025f,5f),new Color(.92f,.84f,.58f));
        }
        for(int z=-4;z<=4;z++)
        {
            float pz=z*blockSpacing;
            Cube("Road_EW",new Vector3(0,-.07f,pz),new Vector3(220,.13f,8),asphalt);
            Cube("Sidewalk_EW",new Vector3(0,.0f,pz-4.8f),new Vector3(220,.2f,1.2f),concrete);
            Cube("Sidewalk_EW",new Vector3(0,.0f,pz+4.8f),new Vector3(220,.2f,1.2f),concrete);
        }
    }

    void BuildDistrict()
    {
        Color[] palette={new Color(.48f,.59f,.68f),new Color(.66f,.73f,.78f),new Color(.53f,.62f,.70f),new Color(.72f,.75f,.78f)};
        for(int x=-3;x<=3;x++) for(int z=-4;z<=4;z++)
        foreach(int side in new[]{-1,1})
        {
            float px=x*blockSpacing+side*7.7f, pz=z*blockSpacing+8f;
            float h=5.5f+Mathf.Abs((x*3+z*5+side)%4)*1.5f;
            Color wall=palette[Mathf.Abs(x-z+side)%palette.Length];
            Cube("Building",new Vector3(px,h/2,pz),new Vector3(9,h,12),wall,true);
            Cube("Roof",new Vector3(px,h+.18f,pz),new Vector3(9.4f,.36f,12.4f),new Color(.88f,.92f,.95f));
            for(int floor=0;floor<Mathf.FloorToInt(h/2.5f);floor++)
            for(int col=-1;col<=1;col++)
            {
                float wy=1.5f+floor*2.5f, wx=px+col*2.7f;
                Cube("Window",new Vector3(wx,wy,pz-6.08f),new Vector3(1.25f,1.15f,.12f),new Color(.12f,.32f,.43f));
            }
            Cube("Door",new Vector3(px,.95f,pz-6.12f),new Vector3(1.3f,1.9f,.16f),new Color(.27f,.17f,.11f));
            if(z%2==0) BuildTree(new Vector3(px+side*7f,0,pz+8f));
        }
    }

    void BuildTree(Vector3 p)
    {
        Cube("TreeTrunk",p+Vector3.up,new Vector3(.45f,2f,.45f),new Color(.30f,.19f,.11f));
        var crown=GameObject.CreatePrimitive(PrimitiveType.Sphere);
        crown.name="TreeCrown"; crown.transform.position=p+Vector3.up*3f;
        crown.transform.localScale=new Vector3(2.6f,3.0f,2.6f);
        crown.GetComponent<Renderer>().sharedMaterial=Mat(new Color(.10f,.24f,.28f));
        Destroy(crown.GetComponent<Collider>());
        var snow = GameObject.CreatePrimitive(PrimitiveType.Sphere);
        snow.name = "Snow on tree"; snow.transform.position = p + Vector3.up * 4.0f;
        snow.transform.localScale = new Vector3(1.45f, .8f, 1.45f);
        snow.GetComponent<Renderer>().material = Mat(new Color(.92f,.96f,1f));
        Destroy(snow.GetComponent<Collider>());
    }

    void BuildTraffic()
    {
        Vector3[] spots={new Vector3(4,0,9),new Vector3(3,0,31),new Vector3(-50,0,-53)};
        Color[] colors={new Color(.65f,.12f,.10f),new Color(.12f,.25f,.55f),Color.gray};
        for(int i=0;i<spots.Length;i++)
        {
            var car=new GameObject("Driveable vehicle");
            car.transform.position=spots[i];
            car.transform.rotation=Quaternion.Euler(0, i == 0 ? 180f : 0f, 0);
            car.AddComponent<BoxCollider>().size=new Vector3(2.1f,1.3f,4f);
            car.AddComponent<Rigidbody>();
            car.AddComponent<VehicleController>();
            CubeChild(car.transform,"Body",new Vector3(0,.65f,0),new Vector3(2.1f,.7f,4f),colors[i]);
            CubeChild(car.transform,"Cabin",new Vector3(0,1.2f,.25f),new Vector3(1.55f,.65f,2f),new Color(.08f,.18f,.24f));
            foreach(float sx in new[]{-1f,1f}) foreach(float sz in new[]{-1.25f,1.25f})
            {
                var wheel=GameObject.CreatePrimitive(PrimitiveType.Cylinder);
                wheel.transform.SetParent(car.transform,false); wheel.transform.localPosition=new Vector3(sx, .38f, sz);
                wheel.transform.localScale=new Vector3(.38f,.15f,.38f); wheel.transform.localRotation=Quaternion.Euler(0,0,90);
                wheel.GetComponent<Renderer>().sharedMaterial=Mat(Color.black);
                Destroy(wheel.GetComponent<Collider>());
            }
        }
    }

    void CubeChild(Transform parent,string n,Vector3 p,Vector3 s,Color c)
    {
        var g=GameObject.CreatePrimitive(PrimitiveType.Cube);g.name=n;g.transform.SetParent(parent,false);
        g.transform.localPosition=p;g.transform.localScale=s;g.GetComponent<Renderer>().material=Mat(c);
        Destroy(g.GetComponent<Collider>());
    }

    void SpawnPlayer()
    {
        var p=GameObject.CreatePrimitive(PrimitiveType.Capsule);
        p.name="Player";p.transform.position=new Vector3(0,1,5);
        p.GetComponent<Renderer>().material=Mat(new Color(.12f,.35f,.72f));
        var rb=p.AddComponent<Rigidbody>();rb.constraints=RigidbodyConstraints.FreezeRotation;
        var controller = p.AddComponent<ThirdPersonController>();
        var cam=new GameObject("Main Camera").AddComponent<Camera>();
        cam.tag="MainCamera";
        var follow = cam.gameObject.AddComponent<ThirdPersonCamera>();
        follow.target=p.transform;
        controller.CameraTransform=cam.transform;
    }

    void SpawnGameSystems()
    {
        var ui=new GameObject("Mobile HUD");ui.AddComponent<MobileHUD>();
        var dealer=new GameObject("Dealership");dealer.AddComponent<DealershipSystem>();
    }
}
