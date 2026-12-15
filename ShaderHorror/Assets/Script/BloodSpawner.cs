using System.Collections;
using System.Collections.Generic;
using UnityEngine;

// 攻撃や弾が当たったときに Spawn(hit) を呼ぶ
public class BloodSpawner : MonoBehaviour
{
    public GameObject splatPrefab;     // Quad + BloodSplat(血しぶき)
    public GameObject stainPrefab;     // Quad + BloodStain(血痕)
    public float offset = 0.005f;      // 壁から浮かせる距離(ちらつく場合は0.01に)
    public Vector2 scaleRange = new Vector2(0.4f, 1.2f);
    public float splatLifetime = 1.5f; // 血しぶきを消すまでの秒数
    public float stainDelay = 0.2f;    // 血しぶきが広がってから血痕を出すまでの秒数
    public int maxStains = 30;         // 血痕の最大数(超えたら古いものから消す)

    readonly Queue<GameObject> stains = new Queue<GameObject>();

    public void Spawn(RaycastHit hit, bool withSplat = true, bool withStain = true)
    {
        Vector3 n = hit.normal;
        Quaternion rot = GetRotation(n);
        float scale = Random.Range(scaleRange.x, scaleRange.y);

        if (withSplat && splatPrefab)
        {
            // 血痕より少し手前に置いて、重なったときに血しぶきが上に見えるようにする
            var splat = Instantiate(splatPrefab, hit.point + n * offset * 2f, rot);
            splat.transform.localScale = Vector3.one * scale;
            Destroy(splat, splatLifetime);
        }

        if (withStain && stainPrefab)
            StartCoroutine(SpawnStain(hit.point + n * offset, rot, scale));
    }

    IEnumerator SpawnStain(Vector3 pos, Quaternion rot, float scale)
    {
        yield return new WaitForSeconds(stainDelay);

        while (stains.Count >= maxStains)
        {
            var old = stains.Dequeue();
            if (old) Destroy(old);
        }

        var stain = Instantiate(stainPrefab, pos, rot);
        stain.transform.localScale = Vector3.one * scale;
        stains.Enqueue(stain);
    }

    // 壁:世界の上を「上」にして垂れが下へ向くようにする
    // 床・天井:向きをランダムにする
    static Quaternion GetRotation(Vector3 n)
    {
        Vector3 up = Mathf.Abs(n.y) > 0.9f
            ? Quaternion.AngleAxis(Random.Range(0f, 360f), Vector3.up) * Vector3.forward
            : Vector3.up;
        return Quaternion.LookRotation(-n, up);
    }
}
