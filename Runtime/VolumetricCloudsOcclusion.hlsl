// The vertex depth handles global clouds with ordinary early depth testing.
Varyings VertCloudOcclusion(Attributes input)
{
    Varyings output = Vert(input);
    output.positionCS.z = UNITY_RAW_FAR_CLIP_VALUE * output.positionCS.w;
    return output;
}

#if defined(_LOCAL_VOLUMETRIC_CLOUDS)
TEXTURE2D_X_FLOAT(_CloudInternalDepthTexture);

float CloudOcclusionDepth(float2 uv)
{
    // The trace stores eye depth in units of 1024 m; empty samples have zero depth.
    float eyeDepth = SAMPLE_TEXTURE2D_X_LOD(_CloudInternalDepthTexture, sampler_PointClamp, uv, 0).x;
    if (eyeDepth <= 0.0)
    {
        // A bilinear cloud can cover the edge of a clear texel. Find a contributing depth.
        float2 texel = _VolumetricCloudsLightingTexture_TexelSize.xy;
        float2 pixel = uv * _VolumetricCloudsLightingTexture_TexelSize.zw - 0.5;
        float2 baseUV = (floor(pixel) + 0.5) * texel;
        float2 fraction = frac(pixel);
        float4 depths = float4(
            SAMPLE_TEXTURE2D_X_LOD(_CloudInternalDepthTexture, sampler_PointClamp, baseUV, 0).x,
            SAMPLE_TEXTURE2D_X_LOD(_CloudInternalDepthTexture, sampler_PointClamp, baseUV + float2(texel.x, 0.0), 0).x,
            SAMPLE_TEXTURE2D_X_LOD(_CloudInternalDepthTexture, sampler_PointClamp, baseUV + float2(0.0, texel.y), 0).x,
            SAMPLE_TEXTURE2D_X_LOD(_CloudInternalDepthTexture, sampler_PointClamp, baseUV + texel, 0).x);
        float4 weights = float4((1.0 - fraction.x) * (1.0 - fraction.y), fraction.x * (1.0 - fraction.y),
            (1.0 - fraction.x) * fraction.y, fraction.x * fraction.y);
        weights *= step(1e-6, depths);
        float sum = weights.x + weights.y + weights.z + weights.w;
        eyeDepth = dot(weights, depths) * rcp(max(sum, 1e-6));
    }

    float result = UNITY_RAW_FAR_CLIP_VALUE;
    if (eyeDepth > 0.0)
    {
        float3 direction = normalize(ComputeWorldSpacePosition(uv, UNITY_RAW_FAR_CLIP_VALUE, UNITY_MATRIX_I_VP)
            - GetCameraPositionWS());
        float distance = eyeDepth * 1024.0 * rcp(max(1e-4, dot(direction, -UNITY_MATRIX_V[2].xyz)));
        float4 clip = TransformWorldToHClip(GetCameraPositionWS() + direction * distance);
        float deviceDepth = clip.z * rcp(clip.w);
    #if !UNITY_REVERSED_Z
        deviceDepth = (deviceDepth - UNITY_NEAR_CLIP_VALUE) / (1.0 - UNITY_NEAR_CLIP_VALUE);
    #endif
        result = saturate(deviceDepth);
    }
    return result;
}
#endif
