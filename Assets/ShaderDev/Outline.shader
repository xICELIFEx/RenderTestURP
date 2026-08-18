// Upgrade NOTE: replaced 'mul(UNITY_MATRIX_MVP,*)' with 'UnityObjectToClipPos(*)'

Shader "ShaderDev/12Outline"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _Outline ("Outline", Float) = 0.1
        _OutlineColor ("Outline Color", Color) = (1,1,1,1)
    }
    
    Subshader
    {
        Tags { "Queue" = "Transparent" "IgnoreProjector" = "True" "RenderType" = "Transparent" "RenderPipeline" = "UniversalPipeline" }
        
        Cull Front
        ZWrite false
        
        Pass
        {
            Tags { "LightMode" = "SRPDefaultUnlit" }
            
            Blend SrcAlpha OneMinusSrcAlpha
            
            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            
            CBUFFER_START(UnityPerMaterial)
                half _Outline;
                half4 _OutlineColor;
                half4 _Color;
                float4 _MainTex_ST;
            CBUFFER_END
            
            struct vertexInput
            {
                float4 vertex : POSITION;
            };

            struct vertexOutput
            {
                float4 pos : SV_POSITION;
            };

            float4 Outline(float4 vertPos, float outline)
            {
                float4x4 scaleMat;
                scaleMat[0][0] = 1.0 + outline;
                scaleMat[0][1] = 0.0;
                scaleMat[0][2] = 0.0;
                scaleMat[0][3] = 0.0;
                scaleMat[1][0] = 0.0;
                scaleMat[1][1] = 1.0 + outline;
                scaleMat[1][2] = 0.0;
                scaleMat[1][3] = 0.0;
                scaleMat[2][0] = 0.0;
                scaleMat[2][1] = 0.0;
                scaleMat[2][2] = 1.0 + outline;
                scaleMat[2][3] = 0.0;
                scaleMat[3][0] = 0.0;
                scaleMat[3][1] = 0.0;
                scaleMat[3][2] = 0.0;
                scaleMat[3][3] = 1.0;
                
                return mul(scaleMat, vertPos);
            }
            
            vertexOutput vert(vertexInput v)
            {
                vertexOutput o;
                o.pos = TransformObjectToHClip(Outline(v.vertex, _Outline).xyz);
                return o;
            }

            half4 frag(vertexOutput i) : SV_Target
            {
                return _OutlineColor;
            }
            
            ENDHLSL
        }
        
        Pass
        {
            Tags { "LightMode" = "UniversalForward" }
            
            Blend SrcAlpha OneMinusSrcAlpha
            
            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            
            CBUFFER_START(UnityPerMaterial)
                half _Outline;
                half4 _OutlineColor;
                half4 _Color;
                float4 _MainTex_ST;
            CBUFFER_END
            
            TEXTURE2D(_MainTex);
            SAMPLER(sampler_MainTex);
            
            struct vertexInput
            {
                float4 vertex : POSITION;
                float4 texcoord : TEXCOORD0;
            };

            struct vertexOutput
            {
                float4 pos : SV_POSITION;
                float4 texcoord : TEXCOORD0;
            };

            vertexOutput vert(vertexInput v)
            {
                vertexOutput o;
                o.pos = TransformObjectToHClip(v.vertex.xyz);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                return o;
            }

            half4 frag(vertexOutput i) : SV_Target
            {
                return SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, i.texcoord.xy)*_Color;
            }
            
            ENDHLSL
        }
    }
}
