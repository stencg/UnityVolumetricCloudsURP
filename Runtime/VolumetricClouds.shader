Shader "Hidden/Sky/VolumetricClouds"
{
    Properties
    {
        [HideInInspector][NoScaleOffset] _CloudLutTexture("Cloud LUT Texture", 2D) = "white" {}
        [HideInInspector][NoScaleOffset] _CloudCurveTexture("Cloud LUT Curve Texture", 2D) = "white" {}
        [NoScaleOffset] _ErosionNoise("Erosion Noise Texture", 3D) = "white" {}
        [NoScaleOffset] _Worley128RGBA("Worley Noise Texture", 3D) = "white" {}
        [HideInInspector] _CloudEnvironmentCameraPosition("Cloud Environment Camera Position", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] _VolumetricCloudsSunDirection("Cloud Sun Direction", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] _VolumetricCloudsSunColor("Cloud Sun Color", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] _Seed("Private: Random Seed", Float) = 0.0
        [HideInInspector] _VolumetricCloudsAmbientProbe("Ambient Probe", CUBE) = "grey" {}
        [HideInInspector] _NumPrimarySteps("Ray Steps", Float) = 32.0
        [HideInInspector] _NumLightSteps("Light Steps", Float) = 1.0
        [HideInInspector] _MaxStepSize("Maximum Step Size", Float) = 250.0
        [HideInInspector] _HighestCloudAltitude("Highest Cloud Altitude", Float) = 3200.0
        [HideInInspector] _LowestCloudAltitude("Lowest Cloud Altitude", Float) = 1200.0
        [HideInInspector] _ShapeNoiseOffset("Shape Offset", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] _VerticalShapeNoiseOffset("Vertical Shape Offset", Float) = 0.0
        [HideInInspector] _WindDirection("Wind Direction", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] _WindVector("Wind Vector", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] _VerticalShapeWindDisplacement("Vertical Shape Wind Speed", Float) = 0.0
        [HideInInspector] _VerticalErosionWindDisplacement("Vertical Erosion Wind Speed", Float) = 0.0
        [HideInInspector] _MediumWindSpeed("Shape Speed Multiplier", Float) = 0.0
        [HideInInspector] _SmallWindSpeed("Erosion Speed Multiplier", Float) = 0.0
        [HideInInspector] _AltitudeDistortion("Altitude Distortion", Float) = 0.0
        [HideInInspector] _DensityMultiplier("Density Multiplier", Float) = 0.4
        [HideInInspector] _PowderEffectIntensity("Powder Effect Intensity", Float) = 0.25
        [HideInInspector] _ShapeScale("Shape Scale", Float) = 5.0
        [HideInInspector] _ShapeFactor("Shape Factor", Float) = 0.7
        [HideInInspector] _ErosionScale("Erosion Scale", Float) = 57.0
        [HideInInspector] _ErosionFactor("Erosion Factor", Float) = 0.8
        [HideInInspector] _ErosionOcclusion("Erosion Occlusion", Float) = 0.1
        [HideInInspector] _MicroErosionScale("Micro Erosion Scale", Float) = 122.0
        [HideInInspector] _MicroErosionFactor("Erosion Factor", Float) = 0.7
        [HideInInspector] _FadeInStart("Fade In Start", Float) = 0.0
        [HideInInspector] _FadeInDistance("Fade In Distance", Float) = 5000.0
        [HideInInspector] _MultiScattering("Multi Scattering", Float) = 0.5
        [HideInInspector] _ScatteringTint("Scattering Tint", Color) = (0.0, 0.0, 0.0, 1.0)
        [HideInInspector] _AmbientProbeDimmer("Ambient Light Probe Dimmer", Float) = 1.0
        [HideInInspector] _SunLightDimmer("Sun Light Dimmer", Float) = 1.0
        [HideInInspector] _EarthRadius("Earth Radius", Float) = 6378100.0
        [HideInInspector] _NormalizationFactor("Normalization Factor", Float) = 0.7854
        [HideInInspector] _AccumulationFactor("Accumulation Factor", Float) = 0.95
        [HideInInspector] _CloudNearPlane("Cloud Near Plane", Float) = 0.3
        [HideInInspector] clouds_SHAr("Cloud Ambient SH Ar", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] clouds_SHAg("Cloud Ambient SH Ag", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] clouds_SHAb("Cloud Ambient SH Ab", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] clouds_SHBr("Cloud Ambient SH Br", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] clouds_SHBg("Cloud Ambient SH Bg", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] clouds_SHBb("Cloud Ambient SH Bb", Vector) = (0.0, 0.0, 0.0, 0.0)
        [HideInInspector] clouds_SHC("Cloud Ambient SH C", Vector) = (0.0, 0.0, 0.0, 0.0)
    }

    SubShader
    {
        Cull Off ZWrite Off
        ZTest Less  // Required for XR occlusion mesh optimization

        // Pass 0: Trace low-resolution cloud lighting, transmittance, and optional depth
        // Pass 1: Upscale and combine clouds with camera color
        // Pass 2: Copy cloud lighting and transmittance
        // Pass 3: Accumulate low-resolution cloud history
        // Pass 4: Trace the cloud shadow cookie
        // Pass 5: Filter the cloud shadow cookie
        // Pass 6: Update the camera depth texture with cloud depth
        // Pass 7: Upscale and combine clouds with PBSky scattering
        // Pass 8: Update the PBSky environment cubemap

        Pass
        {
            Name "Volumetric Clouds - Trace"
            // Disable material preview to avoid render graph warning of accessing textures outside the render pass
            Tags { "LightMode" = "Volumetric Clouds" "PreviewType" = "None" }

            Blend One Zero
			
            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // The Blit.hlsl file provides the output structure (Varyings)
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
			
            #pragma vertex Vert
            #pragma fragment frag

            #pragma target 3.5
            
            TEXTURE2D(_CloudLutTexture);
            TEXTURE2D(_CloudCurveTexture);
            TEXTURE3D(_Worley128RGBA);
            TEXTURE3D(_ErosionNoise);
            TEXTURECUBE(_VolumetricCloudsAmbientProbe);

            SAMPLER(s_point_clamp_sampler);
            SAMPLER(s_linear_repeat_sampler);
            SAMPLER(s_trilinear_repeat_sampler);
            SAMPLER(sampler_VolumetricCloudsAmbientProbe);

            #pragma multi_compile_local_fragment _ _CLOUDS_MICRO_EROSION
            #pragma multi_compile_local_fragment _ _CLOUDS_AMBIENT_PROBE
            #pragma multi_compile_local_fragment _ _LOCAL_VOLUMETRIC_CLOUDS
            #pragma multi_compile_local_fragment _ _OUTPUT_CLOUDS_DEPTH
            #pragma multi_compile_local_fragment _ _CLOUDS_INTERNAL_DEPTH
            #pragma multi_compile_local_fragment _ _CLOUDS_MSAA_TRACE
            #pragma multi_compile_local_fragment _ _PHYSICALLY_BASED_SUN
            #pragma multi_compile_local_fragment _ _PERCEPTUAL_BLENDING

            #include "./VolumetricClouds.hlsl"

            #define RAW_FAR_CLIP_THRESHOLD 1e-6
            
            float4 _CloudTraceParameters;

        #if defined(_CLOUDS_MSAA_TRACE)
            float FarthestCloudFootprintDepth(float2 uv, float centerDepth)
            {
                if (abs(centerDepth - UNITY_RAW_FAR_CLIP_VALUE) <= RAW_FAR_CLIP_THRESHOLD)
                    return centerDepth;

                float2 cloudSize = _CloudTraceParameters.xy;
                float2 sceneSize = _CameraDepthTexture_TexelSize.zw;
                float2 pixel = floor(uv * cloudSize);
                float2 ratio = sceneSize / cloudSize;
                int2 first = max(0, int2(floor(pixel * ratio)));
                int2 last = min(int2(sceneSize), int2(ceil((pixel + 1.0) * ratio)));
                float depth = centerDepth;
                [loop]
                for (int y = first.y; y < last.y; y++)
                {
                    [loop]
                    for (int x = first.x; x < last.x; x++)
                    {
                        float sampleDepth = LoadSceneDepth(uint2(x, y));
                    #if UNITY_REVERSED_Z
                        depth = min(depth, sampleDepth);
                    #else
                        depth = max(depth, sampleDepth);
                    #endif
                        if (abs(depth - UNITY_RAW_FAR_CLIP_VALUE) <= RAW_FAR_CLIP_THRESHOLD)
                            return depth;
                    }
                }
                return depth;
            }
        #endif

            void frag(Varyings input, out half4 cloudsColor : SV_Target0
            #if defined(_OUTPUT_CLOUDS_DEPTH)
                , out float cloudsDepth : SV_Target1
            #endif
            #if defined(_CLOUDS_INTERNAL_DEPTH)
                #if defined(_OUTPUT_CLOUDS_DEPTH)
                , out float internalDepth : SV_Target2
                #else
                , out float internalDepth : SV_Target1
                #endif
            #endif
            )
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float2 screenUV = input.texcoord;

                cloudsColor = half4(0.0, 0.0, 0.0, 1.0);
            #if defined(_OUTPUT_CLOUDS_DEPTH)
                cloudsDepth = UNITY_RAW_FAR_CLIP_VALUE;
            #endif

            #if defined(_CLOUDS_INTERNAL_DEPTH)
                internalDepth = 0.0;
            #endif

                // If the current pixel is sky
                float depth = SAMPLE_TEXTURE2D_X_LOD(_CameraDepthTexture, s_point_clamp_sampler, screenUV, 0).r;

            #if defined(_CLOUDS_MSAA_TRACE)
                depth = FarthestCloudFootprintDepth(screenUV, depth);
            #endif

                // It seems that some developers use shader graph to create the skybox, but cannot disable depth write due to Unity (shader graph) issue
                // For better compatibility with different skybox shaders, we add a depth comparision threshold
                bool isOccluded = abs(depth - UNITY_RAW_FAR_CLIP_VALUE) > RAW_FAR_CLIP_THRESHOLD;
                //bool isOccluded = depth != UNITY_RAW_FAR_CLIP_VALUE;

            #ifndef _LOCAL_VOLUMETRIC_CLOUDS
                // Exit if object is in front of the global cloud.
                if (isOccluded)
                    return;
            #endif

            #if !UNITY_REVERSED_Z
                depth = lerp(UNITY_NEAR_CLIP_VALUE, 1, depth);
            #endif

                // Calculate the virtual position of skybox for view direction calculation
                float3 positionWS = ComputeWorldSpacePosition(screenUV, UNITY_RAW_FAR_CLIP_VALUE, UNITY_MATRIX_I_VP);
                float3 invViewDirWS = normalize(positionWS - GetCameraPositionWS());

                CloudRay cloudRay = BuildCloudsRay(screenUV, depth, invViewDirWS, isOccluded);

                // Evaluate the cloud transmittance
                VolumetricRayResult result = TraceVolumetricRay(cloudRay);

                if (result.invalidRay)
                    return;

                cloudsColor = half4(result.scattering.xyz, result.transmittance);

            #if defined(_CLOUDS_INTERNAL_DEPTH)
                internalDepth = result.meanDistance * dot(invViewDirWS, -UNITY_MATRIX_V[2].xyz) * (1.0 / 1024.0);
            #endif

                // Perceptual Blending
            #if defined(_PERCEPTUAL_BLENDING)
                float3 sceneColor = SAMPLE_TEXTURE2D_X_LOD(_BlitTexture, s_point_clamp_sampler, screenUV, 0).rgb;
                cloudsColor.a = EvaluateFinalTransmittance(sceneColor.rgb, cloudsColor.a);
            #endif

            #if defined(_OUTPUT_CLOUDS_DEPTH)
                float3 cloudPosWS = GetCameraPositionWS() + result.meanDistance * invViewDirWS;
                float4 cloudPosCS = TransformWorldToHClip(cloudPosWS);
                cloudPosCS.z /= cloudPosCS.w;
                cloudsDepth = result.invalidRay ? UNITY_RAW_FAR_CLIP_VALUE : cloudPosCS.z;

                //float cloudDepth = result.meanDistance * dot(cloudRay.direction, -UNITY_MATRIX_V[2].xyz); // Distance to depth
                //cloudsDepth = result.invalidRay ? UNITY_RAW_FAR_CLIP_VALUE : EncodeInfiniteDepth(cloudDepth, _CloudNearPlane);
            #endif

                return;
            }
            ENDHLSL
        }

        Pass
        {
            Name "Volumetric Clouds - Combine with Camera Color"
			Tags { "LightMode" = "Volumetric Clouds" }

            Blend One SrcAlpha, Zero One
			
            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // The Blit.hlsl file provides the vertex shader (Vert),
            // input structure (Attributes) and output structure (Varyings)
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
			
            #pragma vertex Vert
            #pragma fragment frag

            #pragma target 3.5

            TEXTURE2D_X(_VolumetricCloudsLightingTexture);
            float4 _VolumetricCloudsLightingTexture_TexelSize;

            // URP pre-defined the following variable on 2023.2+.
        #if UNITY_VERSION < 202320
            float4 _BlitTexture_TexelSize;
        #endif

            SAMPLER(s_linear_clamp_sampler);

            #pragma multi_compile_local_fragment _ _LOW_RESOLUTION_CLOUDS
            #pragma multi_compile_local_fragment _ _DEPTH_AWARE_CLOUD_EDGE_FILTER
            #pragma multi_compile_local_fragment _ _DEPTH_AWARE_CLOUD_EDGE_FILTER_DEBUG

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
            #include "./VolumetricCloudsUpscale.hlsl"
            #include "./VolumetricCloudsEdgeFilter.hlsl"
            
            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float2 screenUV = input.texcoord;

            #ifdef _LOW_RESOLUTION_CLOUDS
                half4 cloudsColor = BilateralUpscale(screenUV);
            #else
                half4 cloudsColor = SAMPLE_TEXTURE2D_X_LOD(_VolumetricCloudsLightingTexture, s_linear_clamp_sampler, screenUV, 0).rgba;
            #endif

            #if defined(_DEPTH_AWARE_CLOUD_EDGE_FILTER)
                bool opaqueEdge;
                cloudsColor = FilterCloudsAtOpaqueDepthEdges(cloudsColor, screenUV, opaqueEdge);
                #if defined(_DEPTH_AWARE_CLOUD_EDGE_FILTER_DEBUG)
                return half4(opaqueEdge ? 1.0 : 0.0, opaqueEdge ? 1.0 : 0.0, opaqueEdge ? 1.0 : 0.0, 1.0);
                #endif
            #endif

                return half4(cloudsColor.xyz, cloudsColor.w);
            }
            ENDHLSL
        }

        Pass
        {
            Name "Volumetric Clouds - Copy Cloud Data"
            Tags { "LightMode" = "Volumetric Clouds" }

            Blend One Zero
			
            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // The Blit.hlsl file provides the vertex shader (Vert),
            // input structure (Attributes) and output structure (Varyings)
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
			
            #pragma vertex Vert
            #pragma fragment frag

            #pragma target 3.5
            
            SAMPLER(s_linear_clamp_sampler);

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                return SAMPLE_TEXTURE2D_X_LOD(_BlitTexture, s_linear_clamp_sampler, input.texcoord, 0).rgba;
            }
            ENDHLSL
        }

        Pass
        {
            Name "Volumetric Clouds - Temporal Accumulation"
            Tags { "LightMode" = "Volumetric Clouds" }

            Blend One Zero
			
            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
            // The Blit.hlsl file provides the vertex shader (Vert),
            // input structure (Attributes) and output structure (Varyings)
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
			
            #pragma vertex Vert
            #pragma fragment frag

            #pragma target 3.5

            #include "./VolumetricCloudsDefs.hlsl"

            #pragma multi_compile_local_fragment _ _LOCAL_VOLUMETRIC_CLOUDS

            TEXTURE2D_X(_VolumetricCloudsLightingTexture);
            TEXTURE2D_X(_VolumetricCloudsHistoryTexture);
            float _VolumetricCloudsHistoryValid;

            SAMPLER(s_point_clamp_sampler);

            // URP pre-defined the following variable on 2023.2+.
        #if UNITY_VERSION < 202320
            float4 _BlitTexture_TexelSize;
        #endif

            half4 SampleColorPoint(float2 uv, float2 texelOffset)
            {
                return SAMPLE_TEXTURE2D_X_LOD(_BlitTexture, s_point_clamp_sampler, uv + _BlitTexture_TexelSize.xy * texelOffset, 0).rgba;
            }
            
            void AdjustColorBox(inout half4 boxMin, inout half4 boxMax, float2 uv, half currX, half currY)
            {
                half4 color = SampleColorPoint(uv, float2(currX, currY));
                boxMin = min(color, boxMin);
                boxMax = max(color, boxMax);
            }

            // From Playdead's TAA
            // (half version of HDRP impl)
            half3 ClipToAABBCenter(half3 history, half3 minimum, half3 maximum)
            {
                // note: only clips towards aabb center (but fast!)
                half3 center = 0.5 * (maximum + minimum);
                half3 extents = 0.5 * (maximum - minimum);

                // This is actually `distance`, however the keyword is reserved
                half3 offset = history - center;
                half3 v_unit = offset.xyz / extents.xyz;
                half3 absUnit = abs(v_unit);
                half maxUnit = Max3(absUnit.x, absUnit.y, absUnit.z);
                if (maxUnit > 1.0)
                    return center + (offset / maxUnit);
                else
                    return history;
            }

            half4 frag(Varyings input) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float2 screenUV = input.texcoord;

            #ifdef _LOCAL_VOLUMETRIC_CLOUDS
                float depth = SAMPLE_TEXTURE2D_X_LOD(_CameraDepthTexture, s_point_clamp_sampler, screenUV, 0).r;

                #if !UNITY_REVERSED_Z
                depth = lerp(UNITY_NEAR_CLIP_VALUE, 1, depth);
                #endif
            #else
                float depth = UNITY_RAW_FAR_CLIP_VALUE;
            #endif

                half4 cloudsColor = SAMPLE_TEXTURE2D_X_LOD(_BlitTexture, s_point_clamp_sampler, screenUV, 0).rgba;

                if (_VolumetricCloudsHistoryValid < 0.5)
                    return cloudsColor;

                if (cloudsColor.a == 1.0)
                    return cloudsColor;

                // Color Variance
                half4 colorCenter = cloudsColor;

                half4 boxMax = colorCenter;
                half4 boxMin = colorCenter;

                // adjacent pixels
                AdjustColorBox(boxMin, boxMax, screenUV, 0.0, -1.0);
                AdjustColorBox(boxMin, boxMax, screenUV, -1.0, 0.0);
                AdjustColorBox(boxMin, boxMax, screenUV, 1.0, 0.0);
                AdjustColorBox(boxMin, boxMax, screenUV, 0.0, 1.0);

                // Reconstruct world position
                float4 posWS = float4(ComputeWorldSpacePosition(screenUV, depth, UNITY_MATRIX_I_VP), 1.0);

                float4 prevClipPos = mul(_PrevViewProjMatrix, posWS);
                float4 curClipPos = mul(_NonJitteredViewProjMatrix, posWS);

                half2 prevPosCS = prevClipPos.xy / prevClipPos.w;
                half2 curPosCS = curClipPos.xy / curClipPos.w;

                // Backwards camera motion vectors
                half2 velocity = (prevPosCS - curPosCS) * 0.5h;
            #if UNITY_UV_STARTS_AT_TOP
                velocity.y = -velocity.y;
            #endif

                float2 prevUV = screenUV + velocity;

                if (prevUV.x > 1.0 || prevUV.x < 0.0 || prevUV.y > 1.0 || prevUV.y < 0.0)
                {
                    return cloudsColor;
                }

                // Re-projected color from last frame.
                half4 previous = SAMPLE_TEXTURE2D_X_LOD(_VolumetricCloudsHistoryTexture, s_point_clamp_sampler, prevUV, 0).rgba;

                // Can be replace by clamp() to reduce performance cost.
                //previous.rgb = ClipToAABBCenter(previous.rgb, boxMin.rgb, boxMax.rgb);
                previous = clamp(previous, boxMin, boxMax);

                half intensity = saturate(min(_AccumulationFactor - (abs(velocity.x)) * _AccumulationFactor, _AccumulationFactor - (abs(velocity.y)) * _AccumulationFactor));

                return lerp(cloudsColor, previous, intensity);
            }
            ENDHLSL
        }

        Pass
        {
            Name "Volumetric Clouds - Shadow Trace"
            Tags { "LightMode" = "Volumetric Clouds" }

            Blend One Zero

            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // The Blit.hlsl file provides the vertex shader (Vert),
            // input structure (Attributes) and output structure (Varyings)
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            #pragma vertex Vert
            #pragma fragment TraceVolumetricCloudsShadows

            #pragma target 3.5

            TEXTURE2D(_CloudLutTexture);
            TEXTURE2D(_CloudCurveTexture);
            TEXTURE3D(_Worley128RGBA);
            TEXTURE3D(_ErosionNoise);
            TEXTURECUBE(_VolumetricCloudsAmbientProbe);

            SAMPLER(s_linear_repeat_sampler);
            SAMPLER(s_trilinear_repeat_sampler);
            SAMPLER(sampler_VolumetricCloudsAmbientProbe);

            TEXTURE2D_X(_VolumetricCloudsLightingTexture);
            float4 _VolumetricCloudsLightingTexture_TexelSize;

            SAMPLER(s_linear_clamp_sampler);

            // URP pre-defined the following variable on 2023.2+.
        #if UNITY_VERSION < 202320
            float4 _BlitTexture_TexelSize;
        #endif

            #include "./VolumetricCloudsShadows.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "Volumetric Clouds - Shadow Filter"
            Tags { "LightMode" = "Volumetric Clouds" }

            Blend One Zero
			
            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // The Blit.hlsl file provides the vertex shader (Vert),
            // input structure (Attributes) and output structure (Varyings)
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
			
            #pragma vertex Vert
            #pragma fragment FilterVolumetricCloudsShadow

            #pragma target 3.5

            TEXTURE2D(_CloudLutTexture);
            TEXTURE2D(_CloudCurveTexture);
            TEXTURE3D(_Worley128RGBA);
            TEXTURE3D(_ErosionNoise);
            TEXTURECUBE(_VolumetricCloudsAmbientProbe);

            SAMPLER(s_linear_repeat_sampler);
            SAMPLER(s_trilinear_repeat_sampler);
            SAMPLER(sampler_VolumetricCloudsAmbientProbe);
            
            TEXTURE2D_X(_VolumetricCloudsLightingTexture);
            float4 _VolumetricCloudsLightingTexture_TexelSize;

            SAMPLER(s_linear_clamp_sampler);

            // URP pre-defined the following variable on 2023.2+.
        #if UNITY_VERSION < 202320
            float4 _BlitTexture_TexelSize;
        #endif

            #include "./VolumetricCloudsShadows.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "Volumetric Clouds - Update Camera Depth"
            Tags { "LightMode" = "Volumetric Clouds" }

            ZWrite On
            ZTest Always
            ColorMask R
            Blend One Zero
			
            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // The Blit.hlsl file provides the vertex shader (Vert),
            // input structure (Attributes) and output structure (Varyings)
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
			
            #pragma vertex Vert
            #pragma fragment frag

            #pragma target 3.5

            TEXTURE2D_X_FLOAT(_VolumetricCloudsDepthTexture);
            float4 _VolumetricCloudsDepthTexture_TexelSize;

            // URP pre-defined the following variable on 2023.2+.
        #if UNITY_VERSION < 202320
            float4 _BlitTexture_TexelSize;
        #endif

            SAMPLER(s_point_clamp_sampler);

            //#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"
            
            float frag(Varyings input, out float depth : SV_Depth) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float2 screenUV = input.texcoord;

                float sceneDepth = SAMPLE_TEXTURE2D_X_LOD(_BlitTexture, s_point_clamp_sampler, screenUV, 0).r;

                float cloudsDepth = SAMPLE_TEXTURE2D_X_LOD(_VolumetricCloudsDepthTexture, s_point_clamp_sampler, screenUV, 0).r;

            #if !UNITY_REVERSED_Z
                depth = min(cloudsDepth, sceneDepth);
            #else
                depth = max(cloudsDepth, sceneDepth);
            #endif
                return depth;
            }
            ENDHLSL
        }

        Pass
        {
            // This self-contained pass is available for optional environment capture on every target.

            Name "Volumetric Clouds - Update PBSky Environment"
            Tags { "LightMode" = "Volumetric Clouds" "CloudEnvironmentDistance" = "1" }

            Blend 0 One SrcAlpha, One Zero
            Blend 1 One Zero
			
            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
			
            #pragma vertex vert
            #pragma fragment frag

            #pragma target 3.5
            
            TEXTURE2D(_CloudLutTexture);
            TEXTURE2D(_CloudCurveTexture);
            TEXTURE3D(_Worley128RGBA);
            TEXTURE3D(_ErosionNoise);
            TEXTURECUBE(_VolumetricCloudsAmbientProbe);

            SAMPLER(s_point_clamp_sampler);
            SAMPLER(s_linear_repeat_sampler);
            SAMPLER(s_trilinear_repeat_sampler);
            SAMPLER(sampler_VolumetricCloudsAmbientProbe);

            // Note: This pass doesn't need to support dynamic resolution
            //float4 _ScreenResolution;

            #pragma multi_compile_local_fragment _ _CLOUDS_MICRO_EROSION
            #pragma multi_compile_local_fragment _ _LOCAL_VOLUMETRIC_CLOUDS
            #pragma multi_compile_local_fragment _ _PHYSICALLY_BASED_SUN

            #pragma multi_compile_fragment _ PHYSICALLY_BASED_SKY

            #define OPAQUE_FOG_PASS

            #include "./VolumetricClouds.hlsl"



            #define RAW_FAR_CLIP_THRESHOLD 1e-6

            // Offset the clouds virtual z-depth for atmospheric scattering calculation
            #define CLOUDS_RAW_FAR_CLIP_VALUE  UNITY_RAW_FAR_CLIP_VALUE ? (UNITY_RAW_FAR_CLIP_VALUE - RAW_FAR_CLIP_THRESHOLD) : (UNITY_RAW_FAR_CLIP_VALUE + RAW_FAR_CLIP_THRESHOLD)
            
            struct CustomVaryings
            {
                float4 positionCS : SV_POSITION;
                float2 texcoord : TEXCOORD0;
                float3 positionWS : TEXCOORD1;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            CustomVaryings vert(Attributes input)
            {
                CustomVaryings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(output);

                float4 pos = GetFullScreenTriangleVertexPosition(input.vertexID);
                float2 uv = GetFullScreenTriangleTexCoord(input.vertexID);

                output.positionCS = pos;
            #if UNITY_VERSION < 202320
                output.texcoord = uv * _BlitScaleBias.xy + _BlitScaleBias.zw;
            #else
                output.texcoord = DYNAMIC_SCALING_APPLY_SCALEBIAS(uv);
            #endif
                // Calculate the virtual position of skybox for view direction calculation
                // Note: The sky reflection probe is always located at the origin, so it should not cause jitter issues
                output.positionWS = ComputeWorldSpacePosition(output.texcoord, UNITY_RAW_FAR_CLIP_VALUE, UNITY_MATRIX_I_VP);

                return output;
            }
            
            void frag(CustomVaryings input, out half4 cloudsColor : SV_Target0, out float cloudDistance : SV_Target1)
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float2 screenUV = input.texcoord;

                cloudsColor = half4(0.0, 0.0, 0.0, 1.0);
                cloudDistance = 0.0;

                float3 invViewDirWS = normalize(input.positionWS - GetCameraPositionWS());
                
#ifdef _LOCAL_VOLUMETRIC_CLOUDS
                CloudRay cloudRay;
                cloudRay.originWS = _CloudEnvironmentCameraPosition.xyz;
                cloudRay.direction = invViewDirWS;
                cloudRay.maxRayLength = MAX_SKYBOX_VOLUMETRIC_CLOUDS_DISTANCE;
#else
                CloudRay cloudRay = BuildCloudsRay(screenUV, UNITY_RAW_FAR_CLIP_VALUE, invViewDirWS, false);
#endif // _LOCAL_VOLUMETRIC_CLOUDS
                // Camera-relative sky rays also start at the requested capture position.
                cloudRay.originWS = _CloudEnvironmentCameraPosition.xyz;
                cloudRay.integrationNoise = 0.0;

                // Evaluate the cloud transmittance
                VolumetricRayResult result = TraceVolumetricRay(cloudRay);

                if (result.invalidRay)
                    discard;

                cloudsColor = half4(result.scattering.xyz, result.transmittance);



                cloudDistance = result.meanDistance;
            }
            ENDHLSL
        }
        Pass
        {
            Name "Volumetric Clouds - Combine with MSAA"
            Tags { "LightMode" = "Volumetric Clouds" }

            ZTest LEqual
            ZWrite Off
            Blend One SrcAlpha, Zero One

            HLSLPROGRAM
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/DeclareDepthTexture.hlsl"

            #pragma vertex VertCloudOcclusion
            #pragma fragment frag
            #pragma target 3.5
            #pragma multi_compile_local_fragment _ _LOCAL_VOLUMETRIC_CLOUDS
            #pragma multi_compile_local_fragment _ _LOW_RESOLUTION_CLOUDS

            TEXTURE2D_X(_VolumetricCloudsLightingTexture);
            float4 _VolumetricCloudsLightingTexture_TexelSize;
            SAMPLER(s_linear_clamp_sampler);
            #include "./VolumetricCloudsUpscale.hlsl"
            #include "./VolumetricCloudsOcclusion.hlsl"

            half4 frag(Varyings input
            #if defined(_LOCAL_VOLUMETRIC_CLOUDS)
                , out float depth : SV_Depth
            #endif
            ) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(input);
                float2 uv = input.texcoord;
            #if defined(_LOCAL_VOLUMETRIC_CLOUDS)
                depth = CloudOcclusionDepth(uv);
            #endif
            #ifdef _LOW_RESOLUTION_CLOUDS
                return BilateralUpscale(uv);
            #else
                return SAMPLE_TEXTURE2D_X_LOD(_VolumetricCloudsLightingTexture, s_linear_clamp_sampler, uv, 0);
            #endif
            }
            ENDHLSL
        }

    }
}
