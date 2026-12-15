using UnityEngine;

// 血痕プレハブ(Quad + BloodStain マテリアル)に付ける。Colliderは外しておく
public class BloodStain : MonoBehaviour
{
    public float dryTime = 30f;   // 完全に乾くまでの秒数
    Material mat;
    float t;

    void Start()
    {
        mat = GetComponent<Renderer>().material;
        mat.SetFloat("_Seed", Random.value * 100f);

        // 床・天井(Quadが水平)なら垂れを出さない
        if (Mathf.Abs(transform.forward.y) > 0.9f)
            mat.SetFloat("_DripLength", 0f);
    }

    void Update()
    {
        if (t >= dryTime) return;
        t += Time.deltaTime;
        mat.SetFloat("_Dryness", Mathf.Clamp01(t / dryTime));
    }

    void OnDestroy() { if (mat) Destroy(mat); }
}
