// Upgrade NOTE: replaced 'mul(UNITY_MATRIX_MVP,*)' with 'UnityObjectToClipPos(*)'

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
        Tags { "Queue" = "Transparent" "IgnoreProjector" = "True" "RenderType" = "Transparent" }
        
        Pass
        {
            Blend SrcAlpha OneMinusSrcAlpha
            
            CGPROGRAM

            #pragma vertex vert
            #pragma fragment frag
            #pragma shader_feature _USENORMAL_OFF _USENORMAL_ON
            #include "CVGLighting.cginc" 
            
            uniform half4 _Color;
            uniform sampler2D _MainTex;
            uniform float4 _MainTex_ST;
            uniform sampler2D _NormalMap;
            uniform float4 _NormalMap_ST;
            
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
                o.pos = UnityObjectToClipPos(v.vertex);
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
                    float3 worldNormalAtPixel = WorldNormalFromNormalMap(_NormalMap, i.normalTexCoord, i.tangentWorld.xyz, i.binormalWorld.xyz, i.normalWorld.xyz);
                    return float4(worldNormalAtPixel,1.0);
                    //return tex2D(_MainTex, i.texcoord)*_Color;
                #else
                    return float4(i.normalWorld.xyz, 1.0);
                #endif
            }
            
            ENDCG
        }
    }
}
