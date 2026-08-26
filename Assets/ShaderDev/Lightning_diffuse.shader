Shader "ShaderDev/13Lighting_diffuse"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _NormalMap ("Normal map", 2D) = "white" {}
        [KeywordEnum(Off, On)] _UseNormal("Use Normal Map?", Float) = 0.0
        _Diffuse("Diffuse %", Range(0.0, 1.0)) = 1.0
        [KeywordEnum(Off, Vert, Frag)] _Lighting("Lighting Mode", Float) = 0
    }
    
    Subshader
    {
        Tags { "LightMode" = "UniversalForward" "Queue" = "Transparent" "IgnoreProjector" = "True" "RenderType" = "Transparent" "RenderPipeline" = "UniversalPipeline" }
        
        Pass
        {
            Blend SrcAlpha OneMinusSrcAlpha
            
            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature _USENORMAL_OFF _USENORMAL_ON
            #pragma shader_feature _LIGHTING_OFF _LIGHTING_VERT _LIGHTING_FRAG
            
            #include "CVGLighting.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            
            TEXTURE2D(_MainTex);
            SAMPLER(sampler_MainTex);
            
            TEXTURE2D(_NormalMap);
            SAMPLER(sampler_NormalMap);
            
            CBUFFER_START(UnityPerMaterial)
                half4 _Color;
                float4 _MainTex_ST;
                float4 _NormalMap_ST;
                float _Diffuse;
                // float4 _LightColor0;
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
                #if _LIGHTING_VERT
                    float4 surfaceColor : COLOR0;
                #endif
            };
            
            // Function is moved to CVGLightning.cginc
            // float3 DiffuseLambert(float3 normalVal, float3 lightDir, float3 lightColor, float diffuseFactor, float attenuation)
            // {
            //     return lightColor * diffuseFactor * attenuation * max(0.0, dot(normalVal,lightDir));
            // }
            
            vertexOutput vert(vertexInput v)
            {
                vertexOutput o;
                o.pos = TransformObjectToHClip(v.vertex);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                o.normalWorld = float4(normalize(mul(normalize(v.normal.xyz), (float3x3)GetWorldToObjectMatrix())), v.normal.w);
                
                #if _USENORMAL_ON
                    // World Space T, B, N values
                    o.normalTexCoord.xy = (v.texcoord.xy * _NormalMap_ST.xy + _NormalMap_ST.zw);
                    o.tangentWorld = float4(normalize(mul((float3x3)GetObjectToWorldMatrix(), v.tangent.xyz)), v.tangent.w);
                    o.binormalWorld = normalize(cross(o.normalWorld.xyz, o.tangentWorld.xyz) * v.tangent.w);
                #endif
                
                #if _LIGHTING_VERT
                    Light mainLight = GetMainLight();
                    float3 lightDir = normalize(mainLight.direction);
                    float3 lightColor = mainLight.color;
                    float attenuation = 1;
                    o.surfaceColor = float4(DiffuseLambert(o.normalWorld, lightDir, lightColor, _Diffuse, attenuation), 1.0);
                #endif
                
                return o;
            }
            
            half4 frag(vertexOutput i) : SV_Target
            {
                #if _USENORMAL_ON
                    float3 worldNormalAtPixel = WorldNormalFromNormalMap(_NormalMap, sampler_NormalMap, i.normalTexCoord, i.tangentWorld.xyz, i.binormalWorld.xyz, i.normalWorld.xyz);
                #else
                    float3 worldNormalAtPixel = i.normalWorld.xyz;
                #endif
                
                #if _LIGHTING_FRAG
                    Light mainLight = GetMainLight();
                    float3 lightDir = normalize(mainLight.direction);
                    float3 lightColor = mainLight.color;
                    float attenuation = 1;
                    return float4(DiffuseLambert(worldNormalAtPixel, lightDir, lightColor, _Diffuse, attenuation), 1.0);
                #elif _LIGHTING_VERT
                    return i.surfaceColor;
                #else
                    return float4(worldNormalAtPixel, 1.0);
                #endif
            }
            
            ENDHLSL
        }
    }
}
