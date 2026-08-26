Shader "ShaderDev/16Lighting_basicLightning"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _NormalMap ("Normal map", 2D) = "white" {}
        [KeywordEnum(Off, On)] _UseNormal("Use Normal Map?", Float) = 0.0
        _Diffuse("Diffuse %", Range(0.0, 1.0)) = 1.0
        [KeywordEnum(Off, Vert, Frag)] _Lighting("Lighting Mode", Float) = 0
        _SpecularMap ("Specular Map", 2D) = "black" {}
        _SpecularFactor ("Specular %", Range(0,1)) = 1
        _SpecularPower ("Specular Power", Float) = 100
        [Toggle] _AmbientMode ("Ambient Light?", Float) = 0
        _AmbientFactor ("Ambient %", Range(0,1)) = 1
    }
    
    Subshader
    {
        Tags { "Queue" = "Transparent" "IgnoreProjector" = "True" "RenderType" = "Transparent" "RenderPipeline" = "UniversalPipeline" }
        
        Pass
        {
            Tags { "LightMode" = "UniversalForward" }
            
            Blend SrcAlpha OneMinusSrcAlpha
            
            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature _USENORMAL_OFF _USENORMAL_ON
            #pragma shader_feature _LIGHTING_OFF _LIGHTING_VERT _LIGHTING_FRAG
            #pragma shader_feature _AMBIENTMODE_OFF _AMBIENTMODE_ON
            
            #include "CVGLighting.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl" 
            
            TEXTURE2D(_MainTex);
            SAMPLER(sampler_MainTex);
            TEXTURE2D(_NormalMap);
            SAMPLER(sampler_NormalMap);
            TEXTURE2D(_SpecularMap);
            SAMPLER(sampler_SpecularMap);
            
            CBUFFER_START(UnityPerMaterial)
                half4 _Color;
                float4 _MainTex_ST;
                float4 _NormalMap_ST;
                float _Diffuse;
                float _SpecularFactor;
                float _SpecularPower;
            
                #if _AMBIENTMODE_ON
                    float _AmbientFactor;
                #endif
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
                float4 posWorld : TEXCOORD2;
                #if _USENORMAL_ON
                    float4 tangentWorld : TEXCOORD3;
                    float3 binormalWorld : TEXCOORD4;
                    float4 normalTexCoord : TEXCOORD5;
                #endif
                #if _LIGHTING_VERT
                    float4 surfaceColor : COLOR0;
                #endif
            };
            
            vertexOutput vert(vertexInput v)
            {
                vertexOutput o;
                o.pos = TransformObjectToHClip(v.vertex);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                o.normalWorld = float4(normalize(mul(normalize(v.normal.xyz), (float3x3)GetWorldToObjectMatrix())),v.normal.w);
                o.posWorld = mul(GetObjectToWorldMatrix(), v.vertex);
                
                #if _USENORMAL_ON
                    // World Space T, B, N values
                    o.normalTexCoord.xy = (v.texcoord.xy * _NormalMap_ST.xy + _NormalMap_ST.zw);
                    o.tangentWorld = float4(normalize(mul((float3x3)GetObjectToWorldMatrix(), v.tangent.xyz)),v.tangent.w);
                    o.binormalWorld = normalize(cross(o.normalWorld, o.tangentWorld) * v.tangent.w);
                #endif
                
                #if _LIGHTING_VERT
                    Light mainLight = GetMainLight();
                    float3 lightDir = normalize(mainLight.direction);
                    float3 lightColor = mainLight.color;
                    float attenuation = 1;
                    float3 diffuseColor = DiffuseLambert(o.normalWorld, lightDir, lightColor, _Diffuse, attenuation);
                
                    float4 specularMap = SAMPLE_TEXTURE2D_LOD(_SpecularMap, sampler_SpecularMap, float4(o.texcoord.xy,0.0,0.0), 0);
                    float3 worldSpaceViewDir = normalize(_WorldSpaceCameraPos - o.posWorld);
                    float3 specularColor = SpecularBlinnPhong(o.normalWorld.xyz, lightDir, worldSpaceViewDir, specularMap.rgb, _SpecularFactor, attenuation, _SpecularPower);
                    float3 mainTexColor = SAMPLE_TEXTURE2D_LOD(_MainTex, sampler_MainTex, float4(o.texcoord.xy,0.0,0.0), 0);
                    o.surfaceColor = float4(mainTexColor * _Color * diffuseColor + specularColor, 1.0);
                    #if _AMBIENTMODE_ON
                        float3 ambientColor = _AmbientFactor * SampleSH(o.normalWorld);
                        o.surfaceColor = float4(o.surfaceColor + ambientColor, 1.0);
                    #endif
                #endif
                
                return o;
            }
            
            half4 frag(vertexOutput i) : COLOR
            {
                #if _USENORMAL_ON
                    float3 worldNormalAtPixel = WorldNormalFromNormalMap(_NormalMap, sampler_NormalMap, i.normalTexCoord.xy, i.tangentWorld.xyz, i.binormalWorld.xyz, i.normalWorld.xyz);
                #else
                    float3 worldNormalAtPixel = i.normalWorld.xyz;
                #endif
                
                #if _LIGHTING_FRAG
                    Light mainLight = GetMainLight();
                    float3 lightDir = normalize(mainLight.direction);
                    float3 lightColor = mainLight.color;
                    float attenuation = 1;
                    float3 diffuseColor = DiffuseLambert(worldNormalAtPixel, lightDir, lightColor, _Diffuse, attenuation);
                
                    float4 specularMap = SAMPLE_TEXTURE2D(_SpecularMap, sampler_SpecularMap, i.texcoord.xy);
                    float3 worldSpaceViewDir = normalize(_WorldSpaceCameraPos - i.posWorld);
                    float3 specularColor = SpecularBlinnPhong(worldNormalAtPixel, lightDir, worldSpaceViewDir, specularMap.rgb, _SpecularFactor, attenuation, _SpecularPower);
                    float3 mainTexColor = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, i.texcoord.xy);
                    #if _AMBIENTMODE_ON
                        float3 ambientColor = _AmbientFactor * SampleSH(i.normalWorld);
                        return float4(mainTexColor * _Color * diffuseColor + specularColor + ambientColor, 1.0);
                    #else
                        return float4(mainTexColor * _Color * diffuseColor + specularColor, 1.0);
                    #endif
                    
                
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
