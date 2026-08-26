Shader "ShaderDev/05UnionIntersection"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _Start ("Line Begin", Float) = 0.5
        _Width ("Line Width", Float) = 0.1
        _IsUnion ("Is Union", Range(0, 1)) = 0
    }
    
    Subshader
    {
        Tags { "Queue" = "Transparent" "IgnoreProjector" = "True" "RenderType" = "Transparent" "RenderPipeline" = "UniversalPipeline"}
        
        Pass
        {
            Blend SrcAlpha OneMinusSrcAlpha
            
            CGPROGRAM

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
                bool _IsUnion;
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

            float drawLineUnion(float2 uv, float start, float end)
            {
                if ((uv.x > start && uv.x < end) || (uv.y > start && uv.y < end))
                {
                    return 1.0;
                }
                return 0.0;
            }

            float drawLineIntersection(float2 uv, float start, float end)
            {
                if ((uv.x > start && uv.x < end) && (uv.y > start && uv.y < end))
                {
                    return 1.0;
                }
                return 0.0;
            }
            
            half4 frag(vertexOutput i) : COLOR
            {
                float4 col = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, i.texcoord)*_Color;
                if (_IsUnion)
                {
                    col.a = drawLineUnion(i.texcoord, _Start, _Start + _Width);    
                }
                else
                {
                    col.a = drawLineIntersection(i.texcoord, _Start, _Start + _Width);
                }
                
                return col;
            }

            
            
            ENDCG
        }
    }
}
