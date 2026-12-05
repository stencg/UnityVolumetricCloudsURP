UnityVolumetricCloudsURP
=============
 
 Volumetric Clouds and Cloud Layer for Unity URP (Universal Render Pipeline). The rendering is ported from HDRP.
 
 **Please read the Documentation and Requirements before using this repository.**
 
Screenshots
------------
**Sample Scene**
 
Global Volumetric Clouds:
 
 ![GlobalVolumetricClouds](./Documentation/Images/Showcases/GlobalClouds.jpg)
 
**Not Included**
 
Local Volumetric Clouds:
 
 ![LocalVolumetricClouds1](./Documentation~/Images/Showcases/LocalClouds1.jpg)
 
 ![LocalVolumetricClouds2](./Documentation~/Images/Showcases/LocalClouds2.jpg)
 
[Physically Based Sky](https://github.com/stencg/UnityPhysicallyBasedSkyURP):
 
 ![PhysicallyBasedSkyURP](./Documentation~/Images/Showcases/PhysicallyBasedSky.jpg)
 
Documentation
------------
- [How to setup](./Documentation~/Setup.md)

Cloud Layer setup
------------
1. Add **Cloud Layer URP** to the active Universal Renderer Data.
2. Add **Cloud Layer (URP)** to a Volume profile and enable **State**.
3. Assign a latitude-longitude cloud map to Layer A (and Layer B when using Double mode).

Cloud Layer renderer feature's **Ambient Probe**
mode follows the same rules as Volumetric Clouds: **Static** copies `RenderSettings.ambientProbe`,
including the probe published by PBR sky; with `VC_AMBIENT` enabled, **Dynamic** uses a 16x16
ambient cubemap rendered from the current skybox. Its shadow option uses the main directional-light
cookie, so **Light Cookies** must be enabled in the active URP asset.
 
Off-screen cloud shadow fade
------------
After the Volume's Fade In controls, **Off-screen Shadow Fade** optionally limits shadow
casting by each cloud sample's horizontal angle relative to the rendering camera.
It defaults off and does not migrate profiles. **Shadow Fade Start (Degrees)** defaults
to 5 (range 0–45); **Shadow Fade Width (Degrees)** defaults to 15 (range 0.1–45).
With these settings, contribution remains full until 5 degrees beyond either screen
edge, then smoothly reaches zero at 20 degrees beyond it. Behind-camera samples do
not contribute. There is no vertical cutoff or distance fade-out: visible near/far
clouds retain the existing Automatic or Manual Fade In calculation.

The non-jittered projection supplies horizontal edges, including aspect ratio and
asymmetric lens shift. Camera parameters are captured for each Render Graph pass.
Visible cloud rendering, cookie projection/filtering, opacity and fallback opacity
are unchanged. Both ordinary direct lighting and opted-in cookie-GI receivers read
the resulting cookie; GI strength/floor controls are unaffected. Cloud shadows still
require the existing `VC_SHADOWS` setup. Orthographic cameras remain unsupported.

This is an artistic tradeoff: camera rotation changes which off-screen clouds cast
shadows. A generous fade width softens transitions, especially with low sun angles.

Validation (Unity 6000.0.65f1 / URP 17.3.0, DX11): 190 GPU/default assertions,
80 isolated cookie/receiver assertions, 16 shader compilation checks, and Windows
Player script compilation passed. Disabled cookies matched the original shader in
Automatic and Manual modes; asymmetric Game/Scene View camera switching and shared
direct/GI cookie sampling passed. Metal, packaged Player, and production-scene
visual acceptance remain untested.

Requirements
------------
- Unity 6.0 and URP 17.0.4 or above.
- URP Render Graph must be enabled. Compatibility Mode is not supported.
- Shader model 3.5 or above (at leaset OpenGL ES 3.0 or equivalent)

> **Breaking support change:** Unity 2022 / URP 14 and URP Compatibility Mode are no longer
> supported. On Unity 6.0–6.3, disable Compatibility Mode in **Project Settings → Graphics**.
> Unity 6.4 and newer use Render Graph exclusively. The old Copy Texture / Blit Texture render
> mode setting was also removed; Render Graph now owns the MSAA-safe raster combine.
 
Reminders
------------
- Some settings are still WIP, such as **Custom Cloud Map** overrides.
- Orthographic camera is not supported.
- To render volumetric clouds shadows, it will override the cookie in the main directional light.
- To customize the **planet radius and center** for volumetric clouds, install [Physically Based Sky](https://github.com/stencg/UnityPhysicallyBasedSkyURP) via the package manager.
 
Cloud Occlusion Edges
---------------------
**None** keeps cloud edges unfiltered. **Depth Edge Blur** smooths cloud coverage along opaque-to-sky boundaries. **Depth Edge Blur Debug** adds a white overlay at the detected edges. **MSAA** uses the camera's active multisampled depth to preserve per-sample global cloud coverage, including with URP's Force Prepass. It requires matching MSAA color and depth attachments and an MSAA coverage mask supported at the same sample count. In other configurations it uses Depth Edge Blur. Local clouds use Depth Edge Blur and keep their depth-clipped trace to preserve cloud contributions in front of geometry.

Hardware MSAA with PBSky scattering requires Volumetric Clouds **1.0.16** and Physically Based Sky **1.0.18** or newer. The renderer checks the PBSky package version and the named shader pass. Older PBSky versions continue to apply scattering with Depth Edge Blur.

Scripting Define Symbols
------------
Some features are gated behind C# preprocessor defines. Add the ones you want to
**Project Settings → Player → Other Settings → Scripting Define Symbols** (or via an `.asmdef`
*Define Constraints* / script). After changing them, allow Unity to recompile.

### Manual defines (set by the user)

| Define | Default | Description |
| --- | --- | --- |
| `VC_SHADOWS` | Off | Enables the **VolumetricCloudsShadowsPass**, which bakes volumetric cloud shadows into the main directional light's cookie so clouds cast shadows onto the scene. Requires **Light Cookies** to be enabled in the active URP asset (the cookie of the main directional light is overridden). |
| `VC_DENOISE` | Off | Enables **temporal reprojection denoising** for single-sample cloud lighting and transmittance before they are combined with camera color. An accumulation factor of 0.01 or higher enables the per-camera ping-pong history. |
| `VC_DEPTH` | Off | Enables publishing average cloud depth to the global `_VolumetricCloudsDepthTexture` and (when *Output To Scene Depth* is on) writing cloud depth back into `_CameraDepthTexture`. Local cloud occlusion uses scene depth independently. |
| `VC_AMBIENT` | Off | Enables the dynamic 16x16 ambient cubemap path used when the Volumetric Clouds or Cloud Layer renderer feature's ambient mode is **Dynamic**. |
| `OPTIMISATION` | Off | Enables performance optimizations: `[BurstCompile]` on math jobs (when Burst is present), `NativeArray`/`GetRawTextureData` instead of managed `Color[]` arrays, and `AggressiveInlining` on hot helpers. |
| `_CONST_EARTH_RADIUS` | Off | Treats the Earth radius as a compile-time `const` (skipping the per-material `_EarthRadius` property lookup) and marks the dependent functions `static`. Use only when the Earth radius is always the default value; disable it when the radius can be changed at runtime (e.g. via Physically Based Sky). |
| `UNUSED` | Off | Keeps currently-dead/experimental code paths compiled in (e.g. `SetGlobalTextureAfterPass` calls, the `PowderEffect` function and the standalone ray-sphere intersection helper). Leave it off for normal builds to strip unused code. |

> The default column reflects the *recommended* state when you first install the package;
> none of these are set automatically, so add them explicitly.

> **`VC_AMBIENT` with Physically Based Sky URP:** The cloud renderer feature's ambient mode
> selects the cloud lighting source independently of the Visual Environment ambient mode.
> **Static** copies `RenderSettings.ambientProbe`, including the spherical-harmonics probe
> published by PBR sky. With `VC_AMBIENT` enabled, **Dynamic** always uses the 16x16 ambient
> cubemap (sampled from a filtered mip), even when the Visual Environment is Dynamic. A small
> brightness or color difference between Static and Dynamic is therefore expected. Static is the
> closest match and lower-cost option with PBR sky; Dynamic is useful when clouds should track the
> rendered skybox directly, especially with non-PBR or custom skies.

### Automatically defined (via `versionDefines` in the `.asmdef`)

These are set for you by the assembly definition based on which packages are installed, so you
normally do **not** add them yourself.

| Define | Auto-set when | Description |
| --- | --- | --- |
| `URP_PBSKY` | [Physically Based Sky URP](https://github.com/jiaozi158/UnityPhysicallyBasedSkyURP) (`com.jiaozi158.unity-physically-based-sky-urp`) ≥ 1.0.0 is installed | Integrates with Physically Based Sky: reads the planet center/radius and rendering space from `VisualEnvironment`, enables local clouds, atmospheric-scattering blending and the dynamic ambient probe from PBR sky. |
| `URP_PHYSICAL_LIGHT` | Physical Light Unit (`cn.unity.physical-light-unit`) ≥ 0.0.1 is installed | Adjusts the sun color computation so that lights using physical units (with `AdditionalLightData`) are not double-multiplied by π. |
| `ENABLE_BURST_1_0_0_OR_NEWER` | Burst (`com.unity.burst`) ≥ 1.0.0 is installed | Allows `[BurstCompile]` attributes to take effect (used together with `OPTIMISATION`). |

### Recommended combination

- **Unity 6 / URP 17 Render Graph:** add `VC_SHADOWS`, `VC_DENOISE`, `VC_DEPTH`, `VC_AMBIENT`
  and `OPTIMISATION` as needed. No define is required for the core cloud Render Graph pass.

License
------------
MIT
![MIT License](http://img.shields.io/badge/license-MIT-blue.svg?style=flat)
 
Details
------------
Please refer to [HDRP Volumetric Clouds Documentation](https://docs.unity3d.com/Packages/com.unity.render-pipelines.high-definition@14.0/manual/Override-Volumetric-Clouds.html#properties).
