#ifndef CVGLIGHTING
#define CVGLIGHTING

#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

float3 normalFromColor(float4 colorVal)
{
    #if defined(UNITY_ASTC_NORMALMAP_BY_X)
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

float3 WorldNormalFromNormalMap(TEXTURE2D_PARAM(normalMap, samplerNormalMap), float2 normalTexCoord, float3 tangentWorld, float3 binormalWorld, float3 normalWorld)
{
    // Color at Pixel which we read from Tangent space normal map 
    float4 colorAtPixel = SAMPLE_TEXTURE2D(normalMap, samplerNormalMap, normalTexCoord);
    // Normal value converted from color value 
    half3 normalAtPixel = normalFromColor(colorAtPixel);
    // Compose TBN matrix
    float3x3 TBNWorld = float3x3(tangentWorld, binormalWorld, normalWorld);
    return normalize(mul(normalAtPixel, TBNWorld));
}

float3 DiffuseLambert(float3 normalVal, float3 lightDir, float3 lightColor, float diffuseFactor, float attenuation)
{
    return lightColor * diffuseFactor * attenuation * max(0.0, dot(normalVal,lightDir));
}
            
float3 SpecularBlinnPhong(float3 normalDir, float3 lightDir, float3 worldSpaceViewDir, float3 specularColor, float specularFactor, float attenuation, float specularPower)
{
    float3 halfwayDir = normalize(lightDir + worldSpaceViewDir);
    return specularColor * specularFactor * attenuation * pow(max(0, dot(normalDir,halfwayDir)), specularPower);
}

#endif
