using UnityEngine;

// 最初から壁に付けておく血痕用。BloodStain.cs の代わりに付ける(Colliderは外しておく)
[ExecuteAlways]
[RequireComponent(typeof(Renderer))]
public class StaticBloodStain : MonoBehaviour
{
    public float seed = 12.3f;
    [Range(0f, 1f)]   public float dryness = 1f;       // 置きっぱなしなら乾いた状態(1)が自然
    [Range(0.2f, 1f)] public float size = 0.55f;
    [Range(0f, 0.5f)] public float dripLength = 0.35f; // 床なら0にする

    static readonly int SeedId = Shader.PropertyToID("_Seed");
    static readonly int DryId  = Shader.PropertyToID("_Dryness");
    static readonly int SizeId = Shader.PropertyToID("_Size");
    static readonly int DripId = Shader.PropertyToID("_DripLength");

    MaterialPropertyBlock mpb;

    void OnEnable()   { Apply(); }
    void OnValidate() { Apply(); }

    void Apply()
    {
        var r = GetComponent<Renderer>();
        if (mpb == null) mpb = new MaterialPropertyBlock();
        r.GetPropertyBlock(mpb);
        mpb.SetFloat(SeedId, seed);
        mpb.SetFloat(DryId, dryness);
        mpb.SetFloat(SizeId, size);
        mpb.SetFloat(DripId, dripLength);
        r.SetPropertyBlock(mpb);
    }

    // Inspectorの右上「︙」から実行できます
    [ContextMenu("Randomize Seed")]
    void RandomizeSeed()
    {
        seed = Random.value * 100f;
        Apply();
    }

    // 向いている方向(forward)にある壁へ貼り付けます
    [ContextMenu("Snap To Surface")]
    void Snap()
    {
        if (Physics.Raycast(transform.position - transform.forward * 0.5f, transform.forward, out var hit, 3f))
        {
            transform.position = hit.point + hit.normal * 0.005f;
            transform.rotation = Quaternion.LookRotation(-hit.normal, Vector3.up);
        }
    }
}
