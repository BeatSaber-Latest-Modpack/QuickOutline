//
//  Outline.shader
//  QuickOutline
//
//  Created by Chris Nolet on 5/7/18.
//  Copyright © 2018 Chris Nolet. All rights reserved.
//

Shader "Custom/Outline" {
  Properties {
    [Enum(UnityEngine.Rendering.CompareFunction)] _ZTestMask("ZTest Mask", Float) = 0
    [Enum(UnityEngine.Rendering.CompareFunction)] _ZTestFill("ZTest Fill", Float) = 0

    _OutlineColor("Outline Color", Color) = (1, 1, 1, 1)
    _OutlineWidth("Outline Width", Range(0, 10)) = 2
    _OutlineVisibility("Outline Visibility", Int) = 0
    _OutlineScale("Outline Scale", Float) = 1
  }

  SubShader {
    Tags {
      "Queue" = "Transparent+100"
      "RenderType" = "Transparent"
      "DisableBatching" = "True"
    }

    // Writes the depth of the unscaled mesh (both faces, no color) so the fill pass only shows outside the
    // silhouette, even where the object itself does not hide it (e.g. meshes that are open or culled at the back).
    Pass {
      Name "Mask"
      // URP draws only one untagged pass per shader; tag both so they run, mask (SRPDefaultUnlit) first.
      Tags { "LightMode" = "SRPDefaultUnlit" }
      Cull Off
      ZTest LEqual
      ZWrite On
      ColorMask 0

      CGPROGRAM
      #include "UnityCG.cginc"

      #pragma vertex vert
      #pragma fragment frag

      struct appdata {
        float4 vertex : POSITION;
        UNITY_VERTEX_INPUT_INSTANCE_ID
      };

      struct v2f {
        float4 position : SV_POSITION;
        UNITY_VERTEX_OUTPUT_STEREO
      };

      uniform int _OutlineVisibility;

      bool is_stereo() {
        return unity_CameraProjection[0][2] != 0;
      }

      v2f vert(appdata input) {
        v2f output;

        UNITY_SETUP_INSTANCE_ID(input);
        UNITY_INITIALIZE_OUTPUT(v2f, output);
        UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);

        float3 viewPosition = UnityObjectToViewPos(input.vertex);

        if (_OutlineVisibility == 1) {
          viewPosition *= is_stereo();
        } else if (_OutlineVisibility == 2) {
          viewPosition *= !is_stereo();
        }

        output.position = UnityViewToClipPos(viewPosition);
        return output;
      }

      fixed4 frag(v2f input) : SV_Target {
        return 0;
      }
      ENDCG
    }

    Pass {
      Name "Fill"
      Tags { "LightMode" = "UniversalForward" }
      Cull Front
      ZTest LEqual
      ZWrite Off
      Blend SrcAlpha OneMinusSrcAlpha
      ColorMask RGB

      CGPROGRAM
      #include "UnityCG.cginc"

      #pragma vertex vert
      #pragma fragment frag

      struct appdata {
        float4 vertex : POSITION;
        float3 normal : NORMAL;
        float3 smoothNormal : TEXCOORD3;
        UNITY_VERTEX_INPUT_INSTANCE_ID
      };

      struct v2f {
        float4 position : SV_POSITION;
        fixed4 color : COLOR;
        UNITY_VERTEX_OUTPUT_STEREO
      };

      uniform fixed4 _OutlineColor;
      uniform float _OutlineWidth;
      uniform int _OutlineVisibility;
      uniform float _OutlineScale;

      bool is_stereo() {
        return unity_CameraProjection[0][2] != 0;
      }

      v2f vert(appdata input) {
        v2f output;

        UNITY_SETUP_INSTANCE_ID(input);
        UNITY_INITIALIZE_OUTPUT(v2f, output);
        UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);

        input.vertex.xyz *= _OutlineScale;
        float3 normal = any(input.smoothNormal) ? input.smoothNormal : normalize(input.vertex.xyz);
        float3 viewPosition = UnityObjectToViewPos(input.vertex);
        float3 viewNormal = normalize(mul((float3x3)UNITY_MATRIX_IT_MV, normal));

        if (_OutlineVisibility == 1) {
          output.position = UnityViewToClipPos((viewPosition + viewNormal * -viewPosition.z * _OutlineWidth / 1000.0) * is_stereo());
        } else if (_OutlineVisibility == 2) {
          output.position = UnityViewToClipPos((viewPosition + viewNormal * -viewPosition.z * _OutlineWidth / 1000.0) * !is_stereo());
        } else {
          output.position = UnityViewToClipPos(viewPosition + viewNormal * -viewPosition.z * _OutlineWidth / 1000.0);
        }

        output.color = _OutlineColor;

        return output;
      }

      fixed4 frag(v2f input) : SV_Target {
        return input.color;
      }
      ENDCG
    }

  }
}
