Shader "Custom/HorrorFullscreen"
{
    Properties
    {
        [Header(Post Effects)]
        _Vignette   ("Vignette", Range(0,1)) = 0.4
        _Grain      ("Grain", Range(0,0.5)) = 0.06
        _Aberration ("Aberration", Range(0,0.05)) = 0.004

        [Header(Flashlight)]
        _Ambient    ("Ambient (周囲の明るさ)", Range(0,0.2)) = 0.01
        _LightColor ("Light Color", Color) = (1, 0.95, 0.8, 1)
        _Intensity  ("Intensity", Range(0,3)) = 1.2
        _Range      ("Range", Float) = 15
        [HideInInspector] _LightPos ("Light Pos", Vector) = (0,0,0,0)
        [HideInInspector] _LightDir ("Light Dir", Vector) = (0,0,1,0)
        [HideInInspector] _InnerCos ("Inner Cos", Float) = 0.95
        [HideInInspector] _OuterCos ("Outer Cos", Float) = 0.8
        [HideInInspector] _Flicker  ("Flicker", Float) = 1
    }
    SubShader
    {
        Tags { "RenderPipeline"="UniversalPipeline" }
        ZTest Always ZWrite Off Cull Off

        Pass
        {
            Name "HorrorFullscreen"
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            float  _Vignette, _Grain, _Aberration;
            float  _Ambient, _Intensity, _Range;
            float  _InnerCos, _OuterCos, _Flicker;
            float4 _LightColor, _LightPos, _LightDir;

            float Rand(float2 p)
            {
                return frac(sin(dot(p, float2(12.9898, 78.233))) * 43758.5453);
            }

            half4 Frag(Varyings i) : SV_Target
            {
                float2 uv = i.texcoord;

                // 1. 色収差(画面の端ほどずれる)
                float2 off = (uv - 0.5) * _Aberration;
                half3 col;
                col.r = SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, uv + off).r;
                col.g = SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, uv).g;
                col.b = SAMPLE_TEXTURE2D_X(_BlitTexture, sampler_LinearClamp, uv - off).b;

                // 2. 懐中電灯(深度 → ワールド座標 → 円錐ライト)
            #if UNITY_REVERSED_Z
                float depth = SampleSceneDepth(uv);
            #else
                float depth = lerp(UNITY_NEAR_CLIP_VALUE, 1, SampleSceneDepth(uv));
            #endif
                float3 posWS = ComputeWorldSpacePosition(uv, depth, UNITY_MATRIX_I_VP);

                float3 v    = posWS - _LightPos.xyz;
                float  dist = length(v);
                float  cosA = dot(v / max(dist, 1e-4), _LightDir.xyz);
                float  spot = smoothstep(_OuterCos, _InnerCos, cosA);

                float atten = saturate(1.0 - dist / _Range);
                atten *= atten;

                float light = spot * atten * _Intensity * _Flicker;
                col *= _Ambient + light * _LightColor.rgb;

                // 3. ビネット
                float vig = smoothstep(0.85, 0.25, length(uv - 0.5));
                col *= lerp(1.0, vig, _Vignette);

                // 4. グレイン(暗い所でも見えるよう最後に加算)
                col += (Rand(uv * 1000.0 + _Time.y) - 0.5) * _Grain;

                return half4(col, 1);
            }
            ENDHLSL
        }
    }
}
