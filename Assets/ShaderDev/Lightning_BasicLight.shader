// Upgrade NOTE: replaced 'mul(UNITY_MATRIX_MVP,*)' with 'UnityObjectToClipPos(*)'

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
        Tags { "Queue" = "Transparent" "IgnoreProjector" = "True" "RenderType" = "Transparent" }
        
        Pass
        {
            Tags { "LightMode" = "ForwardBase" }
            
            Blend SrcAlpha OneMinusSrcAlpha
            
            CGPROGRAM

            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature _USENORMAL_OFF _USENORMAL_ON
            #pragma shader_feature _LIGHTING_FRAG _LIGHTING_VERT _LIGHTING_OFF
            #pragma shader_feature _AMBIENTMODE_OFF _AMBIENTMODE_ON
            #include "CVGLighting.cginc" 
            
            uniform half4 _Color;
            uniform sampler2D _MainTex;
            uniform float4 _MainTex_ST;
            
            uniform sampler2D _NormalMap;
            uniform float4 _NormalMap_ST;
            
            uniform float _Diffuse;
            uniform float4 _LightColor0;
            
            uniform sampler2D _SpecularMap;
            
            uniform float _SpecularFactor;
            uniform float _SpecularPower;
            
            #if _AMBIENTMODE_ON
                uniform float _AmbientFactor;
            #endif
            
            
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
                o.pos = UnityObjectToClipPos(v.vertex);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                o.normalWorld = float4(normalize(mul(normalize(v.normal.xyz), (float3x3)unity_WorldToObject)),v.normal.w);
                o.posWorld = mul(unity_ObjectToWorld, v.vertex);
                
                #if _USENORMAL_ON
                    // World Space T, B, N values
                    o.normalTexCoord.xy = (v.texcoord.xy * _NormalMap_ST.xy + _NormalMap_ST.zw);
                    o.tangentWorld = float4(normalize(mul((float3x3)unity_ObjectToWorld, v.tangent.xyz)),v.tangent.w);
                    o.binormalWorld = normalize(cross(o.normalWorld, o.tangentWorld) * v.tangent.w);
                #endif
                
                #if _LIGHTING_VERT
                    float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
                    float3 lightColor = _LightColor0.xyz;
                    float attenuation = 1;
                    float3 diffuseColor = DiffuseLambert(o.normalWorld, lightDir, lightColor, _Diffuse, attenuation);
                
                    float4 specularMap = tex2Dlod(_SpecularMap, float4(o.texcoord.xy,0.0,0.0));
                    float3 worldSpaceViewDir = normalize(_WorldSpaceCameraPos - o.posWorld);
                    float3 specularColor = SpecularBlinnPhong(o.normalWorld.xyz, lightDir, worldSpaceViewDir, specularMap.rgb, _SpecularFactor, attenuation, _SpecularPower);
                    float3 mainTexColor = tex2Dlod(_MainTex, float4(o.texcoord.xy,0.0,0.0));
                    // o.surfaceColor = float4(mainTexColor * _Color * (diffuseColor + specularColor), 1.0);
                    o.surfaceColor = float4(mainTexColor * _Color * diffuseColor + specularColor, 1.0);
                #if _AMBIENTMODE_ON
                    float3 ambientColor = _AmbientFactor * UNITY_LIGHTMODEL_AMBIENT;
                    o.surfaceColor = float4(o.surfaceColor + ambientColor, 1.0);
                #endif
                #endif
                
                return o;
            }
            
            half4 frag(vertexOutput i) : COLOR
            {
                #if _USENORMAL_ON
                    float3 worldNormalAtPixel = WorldNormalFromNormalMap(_NormalMap, i.normalTexCoord.xy, i.tangentWorld.xyz, i.binormalWorld.xyz, i.normalWorld.xyz);
                #else
                    float3 worldNormalAtPixel = i.normalWorld.xyz;
                    // return float4(i.normalWorld.xyz, 1.0);
                #endif
                
                #if _LIGHTING_FRAG
                    float3 lightDir = normalize(_WorldSpaceLightPos0.xyz);
                    float3 lightColor = _LightColor0.xyz;
                    float attenuation = 1;
                    float3 diffuseColor = DiffuseLambert(worldNormalAtPixel, lightDir, lightColor, _Diffuse, attenuation);
                
                    float4 specularMap = tex2D(_SpecularMap, i.texcoord.xy);
                    float3 worldSpaceViewDir = normalize(_WorldSpaceCameraPos - i.posWorld);
                    float3 specularColor = SpecularBlinnPhong(worldNormalAtPixel, lightDir, worldSpaceViewDir, specularMap.rgb, _SpecularFactor, attenuation, _SpecularPower);
                    float3 mainTexColor = tex2D(_MainTex, i.texcoord.xy);
                #if _AMBIENTMODE_ON
                    float3 ambientColor = _AmbientFactor * UNITY_LIGHTMODEL_AMBIENT;
                    // return float4(mainTexColor * _Color * (diffuseColor + specularColor + ambientColor), 1.0);
                    return float4(mainTexColor * _Color * diffuseColor + specularColor + ambientColor, 1.0);
                #else
                    // return float4(mainTexColor * _Color * (diffuseColor + specularColor), 1.0);
                    return float4(mainTexColor * _Color * diffuseColor + specularColor, 1.0);
                #endif
                    
                
                #elif _LIGHTING_VERT
                    return i.surfaceColor;
                #else
                    return float4(worldNormalAtPixel, 1.0);
                #endif
            }
            
            ENDCG
        }
    }
}
