#ifndef URP_VOLUMETRIC_CLOUDS_OCCLUSION_HLSL
#define URP_VOLUMETRIC_CLOUDS_OCCLUSION_HLSL

#define RAW_FAR_CLIP_THRESHOLD 1e-6

float CloudSkyDepthLimit()
{
#if UNITY_REVERSED_Z
    return RAW_FAR_CLIP_THRESHOLD;
#else
    return 1.0 - RAW_FAR_CLIP_THRESHOLD;
#endif
}

bool IsCloudSkyDepth(float depth)
{
#if UNITY_REVERSED_Z
    return depth <= CloudSkyDepthLimit();
#else
    return depth >= CloudSkyDepthLimit();
#endif
}

// Put the fullscreen primitive at the same sky-depth limit used by the trace.
// The hardware test then preserves coverage for depth-writing skyboxes.
Varyings VertCloudOcclusion(Attributes input)
{
    Varyings output = Vert(input);
    float depth = CloudSkyDepthLimit();
#if !UNITY_REVERSED_Z
    depth = lerp(UNITY_NEAR_CLIP_VALUE, 1.0, depth);
#endif
    output.positionCS.z = depth * output.positionCS.w;
    return output;
}

#endif
