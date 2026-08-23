Shader "ShaderDev/10VertAnimNormal"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _Frequency ("Frequency", FLoat) = 1.0
        _Amplitude ("Amplitude", FLoat) = 1.0
        _Speed ("Speed", FLoat) = 1.0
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
                float _Frequency;
                float _Amplitude;
                float _Speed;
            CBUFFER_END
            
            struct vertexInput
            {
                float4 vertex : POSITION;
                float4 normal : NORMAL;
                float4 texcoord : TEXCOORD0;
            };

            struct vertexOutput
            {
                float4 pos : SV_POSITION;
                float4 texcoord : TEXCOORD0;
            };

            float4 vertexFlagAnim(float4 vertPos, float2 uv)
            {
                vertPos.z = vertPos.z + (sin((uv.x - _Time.y * _Speed) * _Frequency) * _Amplitude * uv.x);
                return vertPos;
            }

            float4 vertexAnimNormal(float4 vertPos, float4 vartNormal, float2 uv)
            {
                vertPos += (sin((vartNormal - _Time.y * _Speed) * _Frequency) * _Amplitude * vartNormal);
                return vertPos;
            }
            
            vertexOutput vert(vertexInput v)
            {
                vertexOutput o;
                v.vertex = vertexAnimNormal(v.vertex, v.normal, v.texcoord);
                o.pos = TransformObjectToHClip(v.vertex);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                return o;
            }
            
            half4 frag(vertexOutput i) : COLOR
            {
                float4 col = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, i.texcoord)*_Color;
                return col;
            }
            
            ENDHLSL
        }
    }
}
