#!/usr/bin/env python3
"""
MaLiang Shader Single-Source Tri-Game Platform Header Generator (CK3 / Victoria 3 / EU5)

Eliminates slot/macro drift across:
  - gfx/FX/maliang/maliang_platform.fxh    (CK3)
  - docs/maliang_platform_vic3.fxh         (Victoria 3)
  - docs/maliang_platform_eu5.fxh          (Europa Universalis V)

All three targets share identical MaliangNoiseLUT (Index=14) & MaliangOpticsLUT (Index=15)
bindings (<16 Vulkan/Metal/D3D11 safe), identical VertexStruct VS_OUTPUT_MALIANG layout,
and consistent multi-mod API guards.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

ENGINE_SPECS = {
    "ck3": {
        "out": ROOT / "gfx" / "FX" / "maliang" / "maliang_platform.fxh",
        "includes": [
            "cw/pdxmesh_blendshapes.fxh",
            "cw/pdxmesh.fxh",
            "cw/utility.fxh",
            "cw/pdxgui.fxh",
            "jomini/jomini_lighting.fxh",
            "jomini/portrait_accessory_variation.fxh",
            "jomini/portrait_coa.fxh",
            "jomini/portrait_decals.fxh",
            "jomini/portrait_user_data.fxh",
            "jomini/shader_utility.fxh",
        ],
        "coa_sampler": """\tTextureSampler CoaTexture
\t{
\t\tIndex = 12
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Clamp"
\t\tSampleModeV = "Clamp"
\t}""",
        "has_light_struct": False,
        "has_shadow_proj": True,
        "has_court_cb": True,
        "engine_define": None,
        "cb5_body": """\tfloat4 Light_Color_Falloff[3];
\tfloat4 Light_Position_Radius[3];
\tfloat4 Light_Direction_Type[3];
\tfloat4 Light_InnerCone_OuterCone_AffectedByShadows[3];

\tint    DecalCount;
\tint    PreSkinColorDecalCount;
\tint    TotalDecalCount;
\tint    _;

\tfloat4 PatternColorOverrides[64];
\tfloat4 CoaColor1;
\tfloat4 CoaColor2;
\tfloat4 CoaColor3;
\tfloat4 CoaOffsetAndScale;
\tfloat  HasDiffuseMapOverride;
\tfloat  HasNormalMapOverride;
\tfloat  HasPropertiesMapOverride;""",
    },
    "vic3": {
        "out": ROOT / "docs" / "maliang_platform_vic3.fxh",
        "includes": [
            "cw/pdxmesh_blendshapes.fxh",
            "cw/pdxmesh.fxh",
            "cw/utility.fxh",
            "cw/pdxgui.fxh",
            "jomini/jomini_lighting.fxh",
            "jomini/portrait_accessory_variation.fxh",
            "jomini/portrait_decals.fxh",
            "jomini/portrait_user_data.fxh",
            "sharedconstants.fxh",
        ],
        "coa_sampler": "",
        "has_light_struct": True,
        "has_shadow_proj": False,
        "has_court_cb": False,
        "engine_define": "MALIANG_ENGINE_VIC3",
        "cb5_body": """\tfloat4    Light_Color_Falloff[3];
\tfloat4    Light_Position_Radius[3];
\tLightDirT Light_Direction_Type[3];
\tfloat4    Light_InnerCone_OuterCone_AffectedByShadows[3];

\tint    DecalCount;
\tint    PreSkinColorDecalCount;
\tint    TotalDecalCount;
\tint    _;

\tfloat4 PatternColorOverrides[16];
\tfloat  HasDiffuseMapOverride;
\tfloat  HasNormalMapOverride;
\tfloat  HasPropertiesMapOverride;""",
    },
    "eu5": {
        "out": ROOT / "docs" / "maliang_platform_eu5.fxh",
        "includes": [
            "cw/pdxmesh_blendshapes.fxh",
            "cw/pdxmesh.fxh",
            "cw/utility.fxh",
            "cw/pdxgui.fxh",
            "jomini/jomini_lighting.fxh",
            "jomini/portrait_accessory_variation.fxh",
            "jomini/portrait_decals.fxh",
            "jomini/portrait_user_data.fxh",
            "standardfuncsgfx.fxh",
        ],
        "coa_sampler": """\tTextureSampler CoatOfArms
\t{
\t\tIndex = 12
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}""",
        "has_light_struct": True,
        "has_shadow_proj": False,
        "has_court_cb": False,
        "engine_define": "MALIANG_ENGINE_EU5",
        "cb5_body": """\tfloat4    Light_Color_Falloff[3];
\tfloat4    Light_Position_Radius[3];
\tLightDirT Light_Direction_Type[3];
\tfloat4    Light_InnerCone_OuterCone_AffectedByShadows[3];

\tint    DecalCount;
\tint    PreSkinColorDecalCount;
\tint    TotalDecalCount;
\tint    _;

\tfloat4 PatternColorOverrides[16];
\tfloat  HasDiffuseMapOverride;
\tfloat  HasNormalMapOverride;
\tfloat  HasPropertiesMapOverride;
\tfloat  _2;
\tfloat4 vCoaOffsetAndScale;""",
    },
}

COURT_CBS = """
ConstantBuffer( SceneLightConstants )
{
\tfloat4 CourtLight_Color_Intensity[20];
\tfloat4 CourtLight_Position_Radius[20];
\tfloat4 CourtLight_Direction_Type[20];
\tfloat4 CourtLight_InnerCone_OuterCone_ShadowToUse[20];
\tint    CourtCurrentLightCount;
\tfloat  CourtEmissiveStrength;
\tfloat  CourtGemCubeStrength;
\tfloat  CourtSecondaryShadowStrength;
\tfloat  CourtShadowDepthFactor;
\tfloat  CourtPad1;
\tfloat  CourtPad2;
\tfloat  CourtPad3;
};

ConstantBuffer( SceneShadowConstants )
{
\tfloat4x4 CourtShadowMatrices[4];
\tfloat4   CourtShadowProjType[4];
\tfloat4   CourtShadowAtlas[24];
\tfloat4   CourtShadowFade;
\tuint     CourtNumShadows;
\tint      CourtShadowPad2;
\tint      CourtShadowPad3;
\tint      CourtShadowPad4;
};"""

COURT_SHADOW_CODE = """
\t\t#if defined( MALIANG_COURT_PBR ) && !defined( MALIANG_ENGINE_VIC3 ) && !defined( MALIANG_ENGINE_EU5 )
\t\t\tfloat MaliangSampleCourtAtlasPCF( float2 UV, float Depth, float4 OffScale )
\t\t\t{
\t\t\t\tfloat bias = 0.0008f;
\t\t\t\tfloat2 stepUV = float2( 0.00065f, 0.00065f );
\t\t\t\tfloat s0 = PdxTex2DCmpLod0( ShadowTexture, saturate( UV + float2( -stepUV.x, -stepUV.y ) ) * OffScale.zw + OffScale.xy, Depth - bias );
\t\t\t\tfloat s1 = PdxTex2DCmpLod0( ShadowTexture, saturate( UV + float2(  stepUV.x, -stepUV.y ) ) * OffScale.zw + OffScale.xy, Depth - bias );
\t\t\t\tfloat s2 = PdxTex2DCmpLod0( ShadowTexture, saturate( UV + float2( -stepUV.x,  stepUV.y ) ) * OffScale.zw + OffScale.xy, Depth - bias );
\t\t\t\tfloat s3 = PdxTex2DCmpLod0( ShadowTexture, saturate( UV + float2(  stepUV.x,  stepUV.y ) ) * OffScale.zw + OffScale.xy, Depth - bias );
\t\t\t\treturn ( s0 + s1 + s2 + s3 ) * 0.25f;
\t\t\t}

\t\t\tfloat MaliangCalcCourtShadow( float3 WorldSpacePos, float3 LightPos, int ShadowIdx )
\t\t\t{
\t\t\t\tif ( ShadowIdx < 0 || ShadowIdx >= 4 || uint( ShadowIdx ) >= CourtNumShadows )
\t\t\t\t{
\t\t\t\t\treturn 1.0f;
\t\t\t\t}
\t\t\t\tfloat depthFactor = ( CourtShadowFade[ShadowIdx] < 0.0f ) ? max( CourtShadowDepthFactor, 0.01f ) : CourtShadowFade[ShadowIdx];
\t\t\t\tif ( CourtShadowProjType[ShadowIdx].z > 0.5f )
\t\t\t\t{
\t\t\t\t\tfloat3 lp = WorldSpacePos - LightPos;
\t\t\t\t\tfloat3 ap = abs( lp );
\t\t\t\t\tint faceIdx = 0;
\t\t\t\t\tfloat2 uv = float2( 0.5f, 0.5f );
\t\t\t\t\tif ( ap.z >= ap.x && ap.z >= ap.y )
\t\t\t\t\t{
\t\t\t\t\t\tfaceIdx = ( lp.z < 0.0f ) ? 5 : 4;
\t\t\t\t\t\tuv = float2( ( lp.z < 0.0f ) ? -lp.x : lp.x, -lp.y ) * ( 0.5f / max( ap.z, 1e-4f ) ) + 0.5f;
\t\t\t\t\t}
\t\t\t\t\telse if ( ap.y >= ap.x )
\t\t\t\t\t{
\t\t\t\t\t\tfaceIdx = ( lp.y < 0.0f ) ? 3 : 2;
\t\t\t\t\t\tuv = float2( lp.x, ( lp.y < 0.0f ) ? -lp.z : lp.z ) * ( 0.5f / max( ap.y, 1e-4f ) ) + 0.5f;
\t\t\t\t\t}
\t\t\t\t\telse
\t\t\t\t\t{
\t\t\t\t\t\tfaceIdx = ( lp.x < 0.0f ) ? 1 : 0;
\t\t\t\t\t\tuv = float2( ( lp.x < 0.0f ) ? lp.z : -lp.z, -lp.y ) * ( 0.5f / max( ap.x, 1e-4f ) ) + 0.5f;
\t\t\t\t\t}
\t\t\t\t\tfloat maxZ = max( ap.x, max( ap.y, max( ap.z, 1e-4f ) ) );
\t\t\t\t\tfloat depth = CourtShadowProjType[ShadowIdx].x + CourtShadowProjType[ShadowIdx].y / maxZ;
\t\t\t\t\tfloat sh = MaliangSampleCourtAtlasPCF( uv, depth, CourtShadowAtlas[ShadowIdx * 6 + faceIdx] );
\t\t\t\t\tfloat fade = saturate( ( 1.0f - depth ) * depthFactor );
\t\t\t\t\treturn lerp( 1.0f, sh, fade );
\t\t\t\t}
\t\t\t\tfloat4 sp = mul( CourtShadowMatrices[ShadowIdx], float4( WorldSpacePos, 1.0f ) );
\t\t\t\tsp.xyz /= max( abs( sp.w ), 1e-5f );
\t\t\t\tfloat sh2 = MaliangSampleCourtAtlasPCF( sp.xy, sp.z, CourtShadowAtlas[ShadowIdx * 6] );
\t\t\t\tfloat3 ff = saturate( float3( ( 1.0f - abs( 0.5f - sp.xy ) * 2.0f ) * 32.0f, ( 1.0f - sp.z ) * depthFactor ) );
\t\t\t\treturn lerp( 1.0f, sh2, min( ff.x, min( ff.y, ff.z ) ) );
\t\t\t}
\t\t#endif"""


def render_platform(engine: str) -> str:
    spec = ENGINE_SPECS[engine]
    incs = "\n".join(f'\t"{i}"' for i in spec["includes"])
    coa_block = ("\n" + spec["coa_sampler"]) if spec["coa_sampler"] else ""
    light_struct = (
        "\nVertexStruct LightDirT\n{\n\tfloat3 vDirection : COMMENT;\n\tuint   Type       : COMMENT;\n};\n"
        if spec["has_light_struct"]
        else ""
    )
    portrait_struct_tail = (
        "\tfloat4 ShadowProj    : TEXCOORD7;\n\tuint   InstanceIndex : TEXCOORD8;"
        if spec["has_shadow_proj"]
        else "\tuint   InstanceIndex : TEXCOORD7;"
    )
    court_cb_block = COURT_CBS if spec["has_court_cb"] else ""
    eng_def = f"\t#define {spec['engine_define']}\n" if spec["engine_define"] else ""
    ldir_expr = "Light_Direction_Type[i].vDirection" if spec["has_light_struct"] else "Light_Direction_Type[i].xyz"
    ltype_expr = "float( Light_Direction_Type[i].Type )" if spec["has_light_struct"] else "Light_Direction_Type[i].w"
    court_sh_block = COURT_SHADOW_CODE if spec["has_court_cb"] else ""
    sh_proj_assign = (
        "\n\t\t\t\t#if !defined( MALIANG_ENGINE_VIC3 ) && !defined( MALIANG_ENGINE_EU5 )\n"
        "\t\t\t\t\tOut.ShadowProj = vec4( 0.0f );\n\t\t\t\t#endif"
        if spec["has_shadow_proj"]
        else ""
    )
    return f"""Includes = {{
{incs}
}}

VertexShader =
{{
\tTextureSampler DiffuseMap
\t{{
\t\tIndex = 0
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}
\tTextureSampler DiffuseMapOverride
\t{{
\t\tIndex = 9
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}
}}

PixelShader =
{{
\tTextureSampler DiffuseMap
\t{{
\t\tIndex = 0
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}
\tTextureSampler PropertiesMap
\t{{
\t\tIndex = 1
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}
\tTextureSampler NormalMap
\t{{
\t\tIndex = 2
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}
\tTextureSampler SSAOColorMap
\t{{
\t\tIndex = 3
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}
\tTextureSampler EnvironmentMap
\t{{
\t\tRef = JominiEnvironmentMap
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Clamp"
\t\tSampleModeV = "Clamp"
\t\tType = "Cube"
\t}}
\tTextureSampler DiffuseMapOverride
\t{{
\t\tIndex = 9
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}
\tTextureSampler NormalMapOverride
\t{{
\t\tIndex = 10
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}
\tTextureSampler PropertiesMapOverride
\t{{
\t\tIndex = 11
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t}}{coa_block}
\tTextureSampler ShadowTexture
\t{{
\t\tRef = PdxShadowmap
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Clamp"
\t\tSampleModeV = "Clamp"
\t\tCompareFunction = less_equal
\t\tSamplerType = "Compare"
\t}}
\tTextureSampler MaliangNoiseLUT
\t{{
\t\tIndex = 14
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Linear"
\t\tSampleModeU = "Wrap"
\t\tSampleModeV = "Wrap"
\t\tFile = "gfx/FX/maliang_noise_lut.dds"
\t\tsrgb = no
\t}}
\tTextureSampler MaliangOpticsLUT
\t{{
\t\tIndex = 15
\t\tMagFilter = "Linear"
\t\tMinFilter = "Linear"
\t\tMipFilter = "Point"
\t\tSampleModeU = "Clamp"
\t\tSampleModeV = "Clamp"
\t\tFile = "gfx/FX/maliang_optics_lut.dds"
\t\tsrgb = no
\t}}

\tVertexStruct PS_MALIANG_OUT
\t{{
\t\tfloat4 Color     : PDX_COLOR0;
\t\tfloat4 SSAOColor : PDX_COLOR1;
\t}};

\tVertexStruct PS_MALIANG_SELECTION
\t{{
\t\tuint Identifier : PDX_COLOR;
\t}};
}}
{light_struct}
VertexStruct VS_OUTPUT_MALIANG
{{
\tfloat4 Position      : PDX_POSITION;
\tfloat3 Normal        : TEXCOORD0;
\tfloat3 Tangent       : TEXCOORD1;
\tfloat3 Bitangent     : TEXCOORD2;
\tfloat2 UV0           : TEXCOORD3;
\tfloat2 UV1           : TEXCOORD4;
\tfloat2 UV2           : TEXCOORD5;
\tfloat3 WorldSpacePos : TEXCOORD6;
\tuint   InstanceIndex : TEXCOORD7;
}};

VertexStruct VS_OUTPUT_PDXMESHPORTRAIT
{{
\tfloat4 Position      : PDX_POSITION;
\tfloat3 Normal        : TEXCOORD0;
\tfloat3 Tangent       : TEXCOORD1;
\tfloat3 Bitangent     : TEXCOORD2;
\tfloat2 UV0           : TEXCOORD3;
\tfloat2 UV1           : TEXCOORD4;
\tfloat2 UV2           : TEXCOORD5;
\tfloat3 WorldSpacePos : TEXCOORD6;
{portrait_struct_tail}
}};

ConstantBuffer( 5 )
{{
\tfloat4 vPaletteColorSkin;
\tfloat4 vPaletteColorEyes;
\tfloat4 vPaletteColorHair;
\tfloat4 vSkinPropertyMult;
\tfloat4 vEyesPropertyMult;
\tfloat4 vHairPropertyMult;

{spec['cb5_body']}
}};{court_cb_block}

Code
[[
\t#ifndef MALIANG_PLATFORM_INCLUDED
\t#define MALIANG_PLATFORM_INCLUDED 1
{eng_def}\tfloat MaliangTime()
\t{{
\t\t#if defined( MALIANG_ENGINE_VIC3 )
\t\t\treturn GlobalTime;
\t\t#elif defined( MALIANG_ENGINE_EU5 )
\t\t\treturn _GCGlobalTime;
\t\t#else
\t\t\treturn GuiTime;
\t\t#endif
\t}}

\tfloat3 MaliangGetPortraitLightDir( int i )
\t{{
\t\treturn {ldir_expr};
\t}}

\tfloat MaliangGetPortraitLightType( int i )
\t{{
\t\treturn {ltype_expr};
\t}}

\tfloat3 MaliangGetHairPalette()
\t{{
\t\treturn vPaletteColorHair.rgb;
\t}}

\tfloat4 MaliangGetHairPropMult()
\t{{
\t\treturn vHairPropertyMult;
\t}}

\tfloat3 MaliangGetSkinPalette()
\t{{
\t\treturn vPaletteColorSkin.rgb;
\t}}

\tfloat3 MaliangGetEyePalette()
\t{{
\t\treturn vPaletteColorEyes.rgb;
\t}}
\t#endif
]]

PixelShader =
{{
\tCode
\t[[
\t\tPS_MALIANG_OUT MaliangPackOutput( float4 Color, float4 SsaoColor )
\t\t{{
\t\t\tPS_MALIANG_OUT Out;
\t\t\tOut.Color = Color;
\t\t\tOut.SSAOColor = SsaoColor;
\t\t\treturn Out;
\t\t}}

\t\tfloat4 MaliangGetUserData( uint InstanceIndex, int DataOffset )
\t\t{{
\t\t\treturn Data[ InstanceIndex + PDXMESH_USER_DATA_OFFSET + DataOffset ];
\t\t}}

\t\tfloat MaliangApplyOpacity( float Alpha, float2 NoiseCoord, uint InstanceIndex )
\t\t{{
\t\t\tfloat Opacity = PdxMeshGetOpacity( InstanceIndex );
\t\t\treturn PdxMeshApplyOpacity( Alpha, NoiseCoord, Opacity );
\t\t}}{court_sh_block}

\t\t#if defined( VARIATIONS_ENABLED ) || defined( COA_ENABLED )
\t\t\tVS_OUTPUT_PDXMESHPORTRAIT MaliangToPortraitVS( VS_OUTPUT_MALIANG In )
\t\t\t{{
\t\t\t\tVS_OUTPUT_PDXMESHPORTRAIT Out;
\t\t\t\tOut.Position = In.Position;
\t\t\t\tOut.Normal = In.Normal;
\t\t\t\tOut.Tangent = In.Tangent;
\t\t\t\tOut.Bitangent = In.Bitangent;
\t\t\t\tOut.UV0 = In.UV0;
\t\t\t\tOut.UV1 = In.UV1;
\t\t\t\tOut.UV2 = In.UV2;
\t\t\t\tOut.WorldSpacePos = In.WorldSpacePos;{sh_proj_assign}
\t\t\t\tOut.InstanceIndex = In.InstanceIndex;
\t\t\t\treturn Out;
\t\t\t}}
\t\t#endif

\t\t#if defined( MALIANG_SKIN ) || defined( MALIANG_EYE ) || defined( MALIANG_HAIR ) || defined( MALIANG_HAIR_OPAQUE )
\t\t\tfloat3 MaliangColorMaskBlend( float3 DiffuseColor, float3 PaletteColor, uint InstanceIndex, float ColorMaskStrength )
\t\t\t{{
\t\t\t\tif ( ColorMaskStrength <= 0.0001f )
\t\t\t\t{{
\t\t\t\t\treturn DiffuseColor;
\t\t\t\t}}
\t\t\t\tfloat2 Interval = GetColorMaskRemapInterval( InstanceIndex );
\t\t\t\tfloat LerpTarget = ( Interval.y > Interval.x + 1e-4f )
\t\t\t\t\t? ( Interval.x + saturate( ColorMaskStrength ) * ( Interval.y - Interval.x ) )
\t\t\t\t\t: saturate( ColorMaskStrength );
\t\t\t\treturn lerp( DiffuseColor, DiffuseColor * PaletteColor, saturate( LerpTarget ) );
\t\t\t}}
\t\t#endif
\t]]
}}
"""


def main() -> int:
    ap = argparse.ArgumentParser(description="Generate or verify unified tri-game MaLiang platform headers.")
    ap.add_argument("--check", action="store_true", help="Verify all three platform headers match the single-source generator.")
    args = ap.parse_args()

    drift = []
    for eng, spec in ENGINE_SPECS.items():
        rendered = render_platform(eng)
        dst: Path = spec["out"]
        if args.check:
            cur = dst.read_text(encoding="utf-8").replace("\r\n", "\n") if dst.exists() else ""
            if cur != rendered:
                drift.append(f"{eng}: {dst} out of sync with build_platforms.py")
        else:
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_text(rendered, encoding="utf-8", newline="\n")
            print(f"Generated {dst} ({len(rendered.splitlines())} lines, NoiseLUT=14, OpticsLUT=15)")
    if args.check:
        if drift:
            for d in drift:
                print("FAIL:", d, file=sys.stderr)
            return 1
        print("PLATFORM PARITY PASS: CK3 / Vic3 / EU5 platform headers match single-source generator.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
