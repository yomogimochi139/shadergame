using UnityEngine;

// 恐怖度(0〜1)に応じて、ビネット・色収差・グレインを強める(任意)
// HPなどから SetFear(1f - hp / maxHp) のように呼ぶ
public class FearController : MonoBehaviour
{
    public Material horrorMat;          // HorrorFullscreen のマテリアル
    [Range(0f, 1f)] public float fear;

    public void SetFear(float value)
    {
        fear = Mathf.Clamp01(value);
    }

    void Update()
    {
        horrorMat.SetFloat("_Vignette",   Mathf.Lerp(0.3f, 0.9f, fear));
        horrorMat.SetFloat("_Aberration", fear * 0.02f);
        horrorMat.SetFloat("_Grain",      Mathf.Lerp(0.04f, 0.15f, fear));
    }
}
