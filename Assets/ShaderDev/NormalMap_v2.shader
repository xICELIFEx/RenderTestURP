Shader "ShaderDev/11NormalMap_v2"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _NormalMap ("Normal map", 2D) = "white" {}
        [KeywordEnum(On,Off)] _UseNormal("Use Normal Map?", Float) = 0.0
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
            #pragma shader_feature _USENORMAL_ON _USENORMAL_OFF
            
            #include "CVGLighting.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            TEXTURE2D(_MainTex);
            SAMPLER(sampler_MainTex);
            TEXTURE2D(_NormalMap);
            SAMPLER(sampler_NormalMap);
            
            CBUFFER_START(UnityPerMaterial)
                half4 _Color;
                float4 _MainTex_ST;
                float4 _NormalMap_ST;
            CBUFFER_END
            
            struct vertexInput
            {
                float4 vertex : POSITION;
                float4 normal : NORMAL;
                float4 texcoord : TEXCOORD0;
                #if _USENORMAL_ON
                    float4 tangent: TANGENT;
                #endif
                
            };

            struct vertexOutput
            {
                float4 pos : SV_POSITION;
                float4 texcoord : TEXCOORD0;
                float4 normalWorld : TEXCOORD1;
                #if _USENORMAL_ON
                    float4 tangentWorld : TEXCOORD2;
                    float3 binormalWorld : TEXCOORD3;
                    float4 normalTexCoord : TEXCOORD4;
                #endif
            };
            
            vertexOutput vert(vertexInput v)
            {
                vertexOutput o;
                o.pos = TransformObjectToHClip(v.vertex);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                o.normalWorld = normalize(mul(v.normal, unity_WorldToObject));
                
                #if _USENORMAL_ON
                    // World Space T, B, N values
                    o.normalTexCoord.xy = (v.texcoord.xy * _NormalMap_ST.xy + _NormalMap_ST.zw);
                    o.tangentWorld = normalize(mul(v.tangent, unity_ObjectToWorld));
                    o.binormalWorld = normalize(cross(o.normalWorld, o.tangentWorld) * v.tangent.w);
                #endif
                
                return o;
            }
            
            half4 frag(vertexOutput i) : COLOR
            {
                #if _USENORMAL_ON
                    float3 worldNormalAtPixel = WorldNormalFromNormalMap(_NormalMap, sampler_NormalMap, i.normalTexCoord, i.tangentWorld.xyz, i.binormalWorld.xyz, i.normalWorld.xyz);
                    return float4(worldNormalAtPixel,1.0);
                #else
                    return float4(i.normalWorld.xyz, 1.0);
                #endif
            }
            
            ENDHLSL
        }
    }
}
