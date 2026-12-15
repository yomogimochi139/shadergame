using UnityEngine;

// メインカメラ(またはその子)に付ける
public class Flashlight : MonoBehaviour
{
    public Material flashlightMat;      // HorrorFullscreen のマテリアル
    public float outerAngle = 35f;      // 光の外側の角度(全角)
    public float innerAngle = 15f;      // 明るい中心部の角度(全角)
    public float flickerAmount = 0.15f;
    public float lag = 12f;             // 大きいほどカメラに素早く追従
    public KeyCode toggleKey = KeyCode.F;

    bool on = true;
    Vector3 dir;

    void Start() { dir = transform.forward; }

    void Update()
    {
        if (Input.GetKeyDown(toggleKey)) on = !on;

        // 手持ちっぽく、光がワンテンポ遅れて付いてくる
        dir = Vector3.Slerp(dir, transform.forward, 1f - Mathf.Exp(-lag * Time.deltaTime));

        float flicker = 1f - flickerAmount * Mathf.PerlinNoise(Time.time * 12f, 0f);

        flashlightMat.SetVector("_LightPos", transform.position);
        flashlightMat.SetVector("_LightDir", dir);
        flashlightMat.SetFloat("_OuterCos", Mathf.Cos(outerAngle * 0.5f * Mathf.Deg2Rad));
        flashlightMat.SetFloat("_InnerCos", Mathf.Cos(innerAngle * 0.5f * Mathf.Deg2Rad));
        flashlightMat.SetFloat("_Flicker", on ? flicker : 0f);
    }
}
