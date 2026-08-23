Shader "ShaderDev/11NormalMap"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _NormalMap ("Normal map", 2D) = "white" {}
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
                float4 tangent: TANGENT;
                float4 texcoord : TEXCOORD0;
            };

            struct vertexOutput
            {
                float4 pos : SV_POSITION;
                float4 texcoord : TEXCOORD0;
                float4 normalWorld : TEXCOORD1;
                float4 tangentWorld : TEXCOORD2;
                float3 binormalWorld : TEXCOORD3;
                float4 normalTexCoord : TEXCOORD4;
            };

            float3 normalFromColor(float4 colorVal)
            {
                #if defined(UNITY_NO_DTX5nm)
                    return colorVal.xyz * 2.0 - 1.0;
                #else
                    // R => x => A
                    // G => y
                    // B => z => ignored
                    float3 normalVal;
                    normalVal = float3(
                    colorVal.a * 2.0 - 1.0,
                    colorVal.g * 2.0 - 1.0,
                    0.0);
                    normalVal.z = sqrt(1 - dot(normalVal, normalVal));
                    return normalVal;
                #endif
            }
            
            vertexOutput vert(vertexInput v)
            {
                vertexOutput o;
                o.pos = TransformObjectToHClip(v.vertex);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                o.normalTexCoord.xy = (v.texcoord.xy * _NormalMap_ST.xy + _NormalMap_ST.zw);
                
                // World Space T, B, N values
                o.normalWorld = normalize(mul(v.normal, unity_WorldToObject));
                o.tangentWorld = normalize(mul(v.tangent, unity_ObjectToWorld));
                o.binormalWorld = normalize(cross(o.normalWorld, o.tangentWorld) * v.tangent.w);
                
                return o;
            }

            half4 frag(vertexOutput i) : COLOR
            {
                // Color at Pixel which we read from Tangent space normal map 
                float4 colorAtPixel = SAMPLE_TEXTURE2D(_NormalMap, sampler_NormalMap, i.normalTexCoord);
                // Normal value converted from color value 
                half3 normalAtPixel = normalFromColor(colorAtPixel);
                // Compose TBN matrix
                float3x3 TBNWorld = float3x3(i.tangentWorld.xyz, i.binormalWorld.xyz, i.normalWorld.xyz);
                float3 worldNormalAtPixel = normalize(mul(normalAtPixel, TBNWorld));
                
                return float4(worldNormalAtPixel,1.0);
            }
            
            ENDHLSL
        }
    }
}
