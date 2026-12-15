Shader "Custom/BloodSplat"
{
    Properties
    {
        _Progress     ("Progress (広がり)", Range(0,1)) = 1
        _Seed         ("Seed", Float) = 0
        _BloodColor   ("Blood Color (薄い部分)", Color) = (0.65, 0.02, 0.02, 1)
        _DeepColor    ("Deep Color (厚い部分)", Color) = (0.18, 0.0, 0.0, 1)
        _SpikeFreq    ("Spike Frequency", Range(1,12)) = 5
        _NoiseScale   ("Edge Noise Scale", Range(1,30)) = 12
        _NoiseAmount  ("Edge Noise Amount", Range(0,1)) = 0.35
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
            Offset -1, -1   // 壁とのZファイト対策

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float  _Progress, _Seed, _SpikeFreq, _NoiseScale, _NoiseAmount;
                float  _Sharp, _Bump, _Gloss, _SpecStrength;
                half4  _BloodColor, _DeepColor;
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
                float r = length(p) * 2.0;
                float a = atan2(p.y, p.x);

                // 角度ごとに到達半径を変えて放射状のトゲを作る(継ぎ目が出ないよう cos/sin で引く)
                float spikes = Noise(float2(cos(a), sin(a)) * _SpikeFreq + _Seed);
                float radius = _Progress * (0.3 + spikes * 0.7);

                float edge = (FBM(uv * _NoiseScale + _Seed) - 0.5) * _NoiseAmount;
                return radius - r + edge;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                float h = Height(IN.uv);
                float alpha = saturate(h * _Sharp);
                if (alpha < 0.01) discard;

                // 薄い縁は明るい赤、厚い中心は暗い赤
                half3 col = lerp(_BloodColor.rgb, _DeepColor.rgb, saturate(h * 2.5));

                // 高さの勾配から疑似法線 → 濡れたハイライト
                float eps = 0.005;
                float2 slope = float2(
                    Height(IN.uv + float2(eps, 0)) - Height(IN.uv - float2(eps, 0)),
                    Height(IN.uv + float2(0, eps)) - Height(IN.uv - float2(0, eps))) / (2.0 * eps);
                float3 n = normalize(float3(-slope * _Bump, 1.0));
                float3 L = normalize(float3(0.4, 0.6, 0.7));
                float3 H = normalize(L + float3(0, 0, 1));
                float spec = pow(saturate(dot(n, H)), _Gloss) * _SpecStrength;

                col += spec;
                return half4(col, alpha * _BloodColor.a);
            }
            ENDHLSL
        }
    }
}
