Shader "Custom/BloodStain"
{
    Properties
    {
        _Seed         ("Seed", Float) = 0
        _Size         ("Size", Range(0.2,1)) = 0.55
        _Dryness      ("Dryness (0=新鮮 1=乾燥)", Range(0,1)) = 0
        _FreshColor   ("Fresh Color", Color) = (0.6, 0.02, 0.02, 1)
        _DeepColor    ("Deep Color", Color) = (0.2, 0.0, 0.0, 1)
        _DriedColor   ("Dried Color", Color) = (0.12, 0.03, 0.02, 1)
        _NoiseScale   ("Edge Noise Scale", Range(1,30)) = 8
        _NoiseAmount  ("Edge Noise Amount", Range(0,1)) = 0.4
        _DripFreq     ("Drip Count", Range(2,20)) = 8
        _DripLength   ("Drip Length", Range(0,0.5)) = 0.35
        _DripWidth    ("Drip Width", Range(0.05,0.5)) = 0.18
        _CrackScale   ("Crack Scale", Range(2,40)) = 14
        _Sharp        ("Edge Sharpness", Range(1,50)) = 20
        _Bump         ("Bump Strength", Range(0,1)) = 0.3
        _Gloss        ("Gloss", Range(4,128)) = 48
        _SpecStrength ("Specular Strength", Range(0,2)) = 0.8
    }
    SubShader
    {
        Tags { "Queue"="Transparent" "RenderType"="Transparent" "RenderPipeline"="UniversalPipeline" }

        Pass
        {
            Tags { "LightMode"="UniversalForward" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Off
            Offset -1, -1

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float  _Seed, _Size, _Dryness, _NoiseScale, _NoiseAmount;
                float  _DripFreq, _DripLength, _DripWidth, _CrackScale;
                float  _Sharp, _Bump, _Gloss, _SpecStrength;
                half4  _FreshColor, _DeepColor, _DriedColor;
            CBUFFER_END

            struct Attributes { float4 positionOS : POSITION; float2 uv : TEXCOORD0; };
            struct Varyings   { float4 positionCS : SV_POSITION; float2 uv : TEXCOORD0; };

            Varyings vert(Attributes IN)
            {
                Varyings OUT;
                OUT.positionCS = TransformObjectToHClip(IN.positionOS.xyz);
                OUT.uv = IN.uv;
                return OUT;
            }

            float Hash(float2 p)
            {
                return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
            }

            float Noise(float2 p)
            {
                float2 i = floor(p), f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                return lerp(lerp(Hash(i), Hash(i + float2(1,0)), f.x),
                            lerp(Hash(i + float2(0,1)), Hash(i + float2(1,1)), f.x), f.y);
            }

            float FBM(float2 p)
            {
                return Noise(p) * 0.6 + Noise(p * 2.1) * 0.3 + Noise(p * 4.3) * 0.1;
            }

            // >0 なら血がある場所。値が大きいほど「厚い」
            float Height(float2 uv)
            {
                float2 p = uv - 0.5;

                // 溜まり(ノイズで縁を崩した円)
                float r = length(p) * 2.0;
                float edge = (FBM(uv * _NoiseScale + _Seed) - 0.5) * _NoiseAmount;
                float blob = _Size - r + edge;

                // 垂れ(縦の筋)。UVのyが上向きなので下へ伸びる
                float cx  = uv.x * _DripFreq + _Seed;
                float id  = floor(cx);
                float wob = (Noise(float2(uv.y * 8.0, id)) - 0.5) * 0.3;          // 少しうねらせる
                float w   = 1.0 - smoothstep(0.0, _DripWidth, abs(frac(cx + wob) - 0.5));
                float len = Hash(float2(id, _Seed)) * _DripLength;                // 筋ごとに長さを変える
                float yBottom = 0.5 - _Size * 0.5;                                // 溜まりの下端
                float lenMask = smoothstep(yBottom - len, yBottom - len + 0.08, uv.y);
                float inside  = step(abs(p.x) * 2.0, _Size * 0.8) * step(uv.y, 0.5);
                float drip = (w - 0.4 - (1.0 - lenMask) * 0.7) * 0.5 * inside;    // 先端ほど細くなる

                return max(blob, drip);
            }

            half4 frag(Varyings IN) : SV_Target
            {
                float h = Height(IN.uv);
                float alpha = saturate(h * _Sharp);
                if (alpha < 0.01) discard;

                float depth = saturate(h * 2.5);

                // 新鮮な血:薄い所は明るく、厚い所は暗く
                half3 wet = lerp(_FreshColor.rgb, _DeepColor.rgb, depth);

                // 乾いた血:まだら+縁が濃い(コーヒーリング)
                float mott = 0.75 + 0.5 * FBM(IN.uv * 25.0 + _Seed);
                float rim  = 1.0 - smoothstep(0.0, 0.15, h);
                half3 dry  = _DriedColor.rgb * mott * lerp(1.0, 0.5, rim);

                half3 col = lerp(wet, dry, _Dryness);

                // ひび割れ(乾くほど、厚い所ほど出る)
                float n = Noise(IN.uv * _CrackScale + _Seed);
                float crack = (1.0 - smoothstep(0.0, 0.03, abs(n - 0.5)))
                              * smoothstep(0.3, 0.8, _Dryness) * depth;
                col   *= 1.0 - crack * 0.6;
                alpha *= 1.0 - crack * 0.5;

                // 濡れたハイライト(乾くと消える)
                float eps = 0.005;
                float2 slope = float2(
                    Height(IN.uv + float2(eps, 0)) - Height(IN.uv - float2(eps, 0)),
                    Height(IN.uv + float2(0, eps)) - Height(IN.uv - float2(0, eps))) / (2.0 * eps);
                float3 nrm = normalize(float3(-slope * _Bump, 1.0));
                float3 L = normalize(float3(0.4, 0.6, 0.7));
                float3 H = normalize(L + float3(0, 0, 1));
                float spec = pow(saturate(dot(nrm, H)), _Gloss) * _SpecStrength * (1.0 - _Dryness * 0.9);

                col += spec;
                return half4(col, alpha);
            }
            ENDHLSL
        }
    }
}
