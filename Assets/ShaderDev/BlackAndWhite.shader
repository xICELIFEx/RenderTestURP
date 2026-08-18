Shader "Hidden/PostProcessing/BlackAndWhite"
{
    Properties
    {
        _Intensity ("Intensity", Range(0,1)) = 1.0
    }
    
    SubShader
    {
        Tags { "RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" }
        LOD 100
        ZTest Always ZWrite Off Cull Off

        Pass
        {
            Name "BlackAndWhitePass"
            
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
            
            float _Intensity;
            
            float4 Frag (Varyings input) : SV_Target
            {
                float2 uv = input.texcoord;
                float4 color = SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearClamp, uv);
                float luma = dot(color.rgb, float3(0.2126, 0.7152, 0.0722));
                float4 lumeCol = float4(luma, luma, luma, color.a);
                return lerp(color, lumeCol, _Intensity);
                // return float4(luma, luma, luma, color.a);
            }
            ENDHLSL
        }
    }
}
