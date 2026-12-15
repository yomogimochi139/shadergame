using System.Collections;
using UnityEngine;

// 血しぶきプレハブ(Quad + BloodSplat マテリアル)に付ける。Colliderは外しておく
public class BloodSplat : MonoBehaviour
{
    public float duration = 0.25f;
    Material mat;

    void Start()
    {
        mat = GetComponent<Renderer>().material; // インスタンス化される
        mat.SetFloat("_Seed", Random.value * 100f);
        StartCoroutine(Spread());
    }

    IEnumerator Spread()
    {
        for (float t = 0; t < duration; t += Time.deltaTime)
        {
            float k = 1f - Mathf.Pow(1f - t / duration, 3f); // 勢いよく広がって減速
            mat.SetFloat("_Progress", k);
            yield return null;
        }
        mat.SetFloat("_Progress", 1f);
    }

    void OnDestroy() { if (mat) Destroy(mat); }
}
