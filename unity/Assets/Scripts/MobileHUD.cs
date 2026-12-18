using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

public class MobileHUD : MonoBehaviour
{
    ThirdPersonController player;
    void Start()
    {
        player=FindObjectOfType<ThirdPersonController>();
        var canvas=new GameObject("HUD Canvas").AddComponent<Canvas>();
        canvas.renderMode=RenderMode.ScreenSpaceOverlay;
        canvas.gameObject.AddComponent<CanvasScaler>().uiScaleMode=CanvasScaler.ScaleMode.ScaleWithScreenSize;
        canvas.gameObject.GetComponent<CanvasScaler>().referenceResolution=new Vector2(1920,1080);
        canvas.gameObject.AddComponent<GraphicRaycaster>();
        if(!FindObjectOfType<EventSystem>()) new GameObject("EventSystem",typeof(EventSystem),typeof(StandaloneInputModule));
        MakeButton(canvas.transform,"JUMP",new Vector2(-150,150),new Vector2(130,130),()=>player.Jump());
        MakeButton(canvas.transform,"RUN",new Vector2(-310,145),new Vector2(120,100),()=>player.RunHeld=!player.RunHeld);
        var title=MakeText(canvas.transform,"FROST DISTRICT  •  SUNSET BAY",new Vector2(30,-30),24);
        title.alignment=TextAnchor.UpperLeft;
    }
    Button MakeButton(Transform parent,string label,Vector2 offset,Vector2 size,UnityEngine.Events.UnityAction action)
    {
        var go=new GameObject(label,typeof(RectTransform),typeof(Image),typeof(Button));go.transform.SetParent(parent,false);
        var rt=go.GetComponent<RectTransform>();rt.anchorMin=rt.anchorMax=new Vector2(1,0);rt.pivot=new Vector2(1,0);rt.anchoredPosition=offset;rt.sizeDelta=size;
        go.GetComponent<Image>().color=new Color(.08f,.48f,.65f,.85f);
        go.GetComponent<Button>().onClick.AddListener(action);
        var t=MakeText(go.transform,label,Vector2.zero,24);t.alignment=TextAnchor.MiddleCenter;
        var tr=t.rectTransform;tr.anchorMin=Vector2.zero;tr.anchorMax=Vector2.one;tr.offsetMin=tr.offsetMax=Vector2.zero;
        return go.GetComponent<Button>();
    }
    Text MakeText(Transform parent,string value,Vector2 pos,int size)
    {
        var go=new GameObject("Label",typeof(RectTransform),typeof(Text));go.transform.SetParent(parent,false);
        var t=go.GetComponent<Text>();t.text=value;t.font=Resources.GetBuiltinResource<Font>("Arial.ttf");t.fontSize=size;t.color=Color.white;
        t.rectTransform.anchorMin=t.rectTransform.anchorMax=new Vector2(0,1);t.rectTransform.pivot=new Vector2(0,1);t.rectTransform.anchoredPosition=pos;t.rectTransform.sizeDelta=new Vector2(700,50);
        return t;
    }
}
