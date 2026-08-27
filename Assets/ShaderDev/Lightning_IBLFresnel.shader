Shader "ShaderDev/19Lighting_IBLFresnel"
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
        
        [KeywordEnum(Off, Refl, Refr, Fres)] _IBLMode ("IBL Mode", Float) = 0
        _ReflectionFactor ("Reflection %", Range(0,1)) = 1
        
        _Cube("Cube Map", Cube) = "" {}
        _Detail("Reflection Detail", Range(1,9)) = 1.0
        _Exposure("HDR Exposure", float) = 1.0
        _RefractionFactor ("Reflection %", Range(0,1)) = 1
        _RefractiveIndex ("Refractive Index", Range(0,50)) = 1
        
        _FresnelWidth ("Fresnel Width", Float) = 0.3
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
            #pragma shader_feature _IBLMODE_OFF _IBLMODE_REFL _IBLMODE_REFR _IBLMODE_FRES
            
            #include "CVGLighting.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            
            TEXTURE2D(_MainTex);
            SAMPLER(sampler_MainTex);
            TEXTURE2D(_NormalMap);
            SAMPLER(sampler_NormalMap);
            TEXTURE2D(_SpecularMap);
            SAMPLER(sampler_SpecularMap);
            
            #if _IBLMODE_REFL || _IBLMODE_REFR || _IBLMODE_FRES
                TEXTURECUBE(_Cube);
                SAMPLER(sampler_Cube);
            #endif
            
            CBUFFER_START(UnityPerMaterial)
                half4 _Color;
                float4 _MainTex_ST;
                float4 _NormalMap_ST;
                float _Diffuse;
                float _SpecularFactor;
                float _SpecularPower;
                
                #if _IBLMODE_REFL || _IBLMODE_REFR || _IBLMODE_FRES
                    half _Detail;
                    float _Exposure;
                #endif
                
                #if _IBLMODE_REFL || _IBLMODE_FRES
                    float _ReflectionFactor;
                #endif
                
                #if _IBLMODE_REFR
                    float _RefractionFactor;
                    float _RefractiveIndex;
                #endif
                
                #if _IBLMODE_FRES
                    float _FresnelWidth;
                #endif
                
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
                #else 
                    #if _IBLMODE_REFL || _IBLMODE_REFR || _IBLMODE_FRES
                        float4 surfaceColor : COLOR0;
                    #endif
                #endif
            };
            
            float3 IBLRef(TEXTURECUBE_PARAM(cubeMap, samplerCubeMap), half detail, float3 worldRef, float exposure, float refFactor)
            {
                float4 cubeMapCol = SAMPLE_TEXTURECUBE_LOD(cubeMap, samplerCubeMap, float4(worldRef, detail), 0).rgba;
                return refFactor * cubeMapCol.rgb * (cubeMapCol.a * exposure);
            }
            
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
                
                    #if _IBLMODE_REFL
                        float3 worlfRefl = reflect(-worldSpaceViewDir, o.normalWorld.xyz);
                        o.surfaceColor.rgb *= IBLRef(_Cube, sampler_Cube, _Detail, worlfRefl, _Exposure, _ReflectionFactor);
                    #endif
                
                    #if _IBLMODE_REFR
                        float3 worlfRefr = refract(-worldSpaceViewDir, o.normalWorld.xyz, 1.0/_RefractiveIndex);
                        o.surfaceColor.rgb *= IBLRef(_Cube, sampler_Cube, _Detail, worlfRefr, _Exposure, _RefractionFactor);
                    #endif
                
                    #if _IBLMODE_FRES
                        float3 worlfRefl = reflect(-worldSpaceViewDir, o.normalWorld.xyz);
                        float3 reflColor = IBLRef(_Cube, sampler_Cube, _Detail, worlfRefl, _Exposure, _ReflectionFactor);
                        
                        float fresnel = 1 - saturate(dot(worldSpaceViewDir, o.normalWorld.xyz));
                        fresnel = smoothstep(1 - _FresnelWidth, 1, fresnel);
                        o.surfaceColor.rgb = lerp(o.surfaceColor.rgb, o.surfaceColor.rgb * reflColor, fresnel);
                    #endif
                
                #endif
                
                return o;
            }
            
            half4 frag(vertexOutput i) : SV_Target
            {
                float4 finalColor = float4(0.0,0.0,0.0,_Color.a);
                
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
                    finalColor.rgb = mainTexColor * _Color * diffuseColor + specularColor;
                    #if _AMBIENTMODE_ON
                        float3 ambientColor = _AmbientFactor * SampleSH(worldNormalAtPixel);
                        finalColor.rgb += ambientColor.rgb;
                    #endif
                    
                    #if _IBLMODE_REFL
                        float3 worlfRefl = reflect(-worldSpaceViewDir, worldNormalAtPixel);
                        finalColor.rgb *= IBLRef(_Cube, sampler_Cube, _Detail, worlfRefl, _Exposure, _ReflectionFactor);
                    #endif
                
                    #if _IBLMODE_REFR
                        float3 worlfRefr = refract(-worldSpaceViewDir, worldNormalAtPixel, 1.0/_RefractiveIndex);
                        finalColor.rgb *= IBLRef(_Cube, sampler_Cube, _Detail, worlfRefr, _Exposure, _RefractionFactor);
                    #endif
                
                    #if _IBLMODE_FRES
                        float3 worlfRefl = reflect(-worldSpaceViewDir, worldNormalAtPixel);
                        float3 reflColor = IBLRef(_Cube, sampler_Cube, _Detail, worlfRefl, _Exposure, _ReflectionFactor);
                        
                        float fresnel = 1 - saturate(dot(worldSpaceViewDir, worldNormalAtPixel));
                        fresnel = smoothstep(1 - _FresnelWidth, 1, fresnel);
                        finalColor.rgb = lerp(finalColor.rgb, finalColor.rgb * reflColor, fresnel);
                    #endif
                
                #elif _LIGHTING_VERT
                    finalColor.rgb = i.surfaceColor.rgb;
                #else
                    float3 worldSpaceViewDir = normalize(_WorldSpaceCameraPos - i.posWorld);
                
                    #if _IBLMODE_REFL
                        float3 worlfRefl = reflect(-worldSpaceViewDir, worldNormalAtPixel);
                        finalColor.rgb += IBLRef(_Cube, sampler_Cube, _Detail, worlfRefl, _Exposure, _ReflectionFactor);
                    #endif
                
                    #if _IBLMODE_REFR
                        float3 worlfRefr = refract(-worldSpaceViewDir, worldNormalAtPixel, 1.0/_RefractiveIndex);
                        finalColor.rgb += IBLRef(_Cube, sampler_Cube, _Detail, worlfRefr, _Exposure, _RefractionFactor);
                    #endif
                
                    #if _IBLMODE_FRES
                        float3 worlfRefl = reflect(-worldSpaceViewDir, worldNormalAtPixel);
                        float3 reflColor = IBLRef(_Cube, sampler_Cube, _Detail, worlfRefl, _Exposure, _ReflectionFactor);
                        
                        float fresnel = 1 - saturate(dot(worldSpaceViewDir, worldNormalAtPixel));
                        fresnel = smoothstep(1 - _FresnelWidth, 1, fresnel);
                        float3 mainTexColor = SAMPLE_TEXTURE2D(_MainTex, sampler_MainTex, i.texcoord.xy);
                
                        finalColor.rgb = lerp(mainTexColor * _Color.rgb, finalColor.rgb + reflColor, fresnel);
                    #endif
                
                #endif
                return finalColor;
            }
            
            ENDHLSL
        }
    }
}
