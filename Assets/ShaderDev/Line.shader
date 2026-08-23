Shader "ShaderDev/04Line"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _Start ("Line Begin", Float) = 0.5
        _Width ("Line Width", Float) = 0.1
    }
    
    Subshader
    {
        Tags { "Queue" = "Transparent" "IgnoreProjector" = "True" "RenderType" = "Transparent" "RenderPipeline" = "UniversalPipeline"}
        
        Pass
        {
            Blend SrcAlpha OneMinusSrcAlpha
            
            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
       
            TEXTURE2D(_MainTex);
            SAMPLER(sampler_MainTex);
       
            CBUFFER_START(UnityPerMaterial)
                half4 _Color;
                float4 _MainTex_ST;
                float _Start;
                float _Width;
            CBUFFER_END
            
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
                o.pos = TransformObjectToHClip(v.vertex);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                return o;
            }

            float drawLine(float2 uv, float start, float end)
            {
                if (uv.x > start && uv.x < end)
                {
                    return 1.0;
                }
                return 0.0;
            }
            
            half4 frag(vertexOutput i) : COLOR
            {
                float4 col = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, i.texcoord)*_Color;
                col.a = drawLine(i.texcoord, _Start, _Start + _Width);
                return col;
            }
            
            ENDHLSL
        }
    }
}
