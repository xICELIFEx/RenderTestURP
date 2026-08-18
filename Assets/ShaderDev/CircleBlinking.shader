// Upgrade NOTE: replaced 'mul(UNITY_MATRIX_MVP,*)' with 'UnityObjectToClipPos(*)'

Shader "ShaderDev/08CircleBlinking"
{
    Properties
    {
        _Color ("Main Color", Color) = (1,1,1,1)
        _MainTex ("Main Texture", 2D) = "white" {}
        _XOffset ("X Offset", Range(0, 1)) = 0.5
        _YOffset ("Y Offset", Range(0, 1)) = 0.5
        _Radius ("Radius", Float) = 0.5
        _Feather ("Feather", Range(0.001, 0.2)) = 0.2
        _Speed ("Speed", Float) = 1.0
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

            uniform half4 _Color;
            uniform sampler2D _MainTex;
            uniform float4 _MainTex_ST;
            uniform float _XOffset;
            uniform float _YOffset;
            uniform float _Radius;
            uniform float _Feather;
            uniform float _Speed;
            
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
                o.pos = UnityObjectToClipPos(v.vertex);
                o.texcoord.xy = (v.texcoord.xy * _MainTex_ST.xy + _MainTex_ST.zw);
                return o;
            }

            float drawCircleFade(float2 uv, float3 circle, float feather)
            {
                float disSq = pow(uv.x - circle.x, 2) + pow(uv.y - circle.y, 2);
                float radiusSq = pow(circle.z, 2);
                return disSq <= radiusSq ? smoothstep(radiusSq, radiusSq - feather, disSq) : 0.0;
            }

            float drawCircleAnimate(float2 uv, float3 circle, float feather)
            {
                float disSq = pow(uv.x - circle.x, 2) + pow(uv.y - circle.y, 2);
                float radiusSq = pow(circle.z, 2);
                return disSq <= radiusSq ? smoothstep(radiusSq, radiusSq - feather, disSq) * abs(sin(_Time.y * _Speed)) : 0.0;
            }
            
            half4 frag(vertexOutput i) : COLOR
            {
                float4 col = tex2D(_MainTex, i.texcoord)*_Color;
                col.a = drawCircleAnimate(i.texcoord, float3(_XOffset, _YOffset, _Radius), _Feather);
                return col;
            }
            
            ENDCG
        }
    }
}
