using UnityEngine;
using UnityEngine.UI;

public class DealershipSystem : MonoBehaviour
{
    [System.Serializable] public class VehicleOffer { public string title; public int price; public Color color; }
    public VehicleOffer[] offers={
        new VehicleOffer{title="SEDAN",price=25000,color=new Color(.7f,.12f,.1f)},
        new VehicleOffer{title="CITY SUV",price=48000,color=new Color(.12f,.25f,.55f)},
        new VehicleOffer{title="SPORT",price=90000,color=new Color(.8f,.65f,.12f)}
    };
    public int selected;
    public string CurrentOffer => offers[selected].title+" • $"+offers[selected].price;
    public void SelectNext(){selected=(selected+1)%offers.Length;}
    public void SelectPrevious(){selected=(selected+offers.Length-1)%offers.Length;}
}
