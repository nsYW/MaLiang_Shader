#!/usr/bin/env python3
"""
MaLiang Shader Cross-Engine Live Vanilla Patcher (CK3 / Victoria 3 / EU5)
Reads installed Paradox vanilla shaders directly from the user's game folder,
strips comments, and injects zero-comment MaLiang Track B hooks with strict
anchor verification — zero copied vanilla shaders stored in this repository.
"""

from __future__ import annotations

import os
import re
from pathlib import Path
from typing import Callable

GAME_FOLDERS = {
    "ck3": "Crusader Kings III",
    "vic3": "Victoria 3",
    "eu5": "Europa Universalis V",
}

DIRECTIVE_RE = re.compile(r"^#(if|ifdef|ifndef|elif|else|endif|define|undef|pragma|include|line|error)\b")


def strip_comments(txt: str) -> str:
    """State-machine lexer stripping /* */, //, and non-directive # comments while preserving strings & preprocessor directives."""
    out_chars: list[str] = []
    i, n = 0, len(txt)
    line_start = True
    in_directive = False
    in_str = False
    while i < n:
        ch = txt[i]
        nxt = txt[i + 1] if i + 1 < n else ""
        if in_str:
            out_chars.append(ch)
            if ch == "\\" and i + 1 < n:
                out_chars.append(nxt)
                i += 2
                continue
            if ch == '"':
                in_str = False
            elif ch == "\n":
                in_str = False
                line_start = True
                in_directive = False
            i += 1
            continue
        if ch == "\n":
            out_chars.append("\n")
            line_start = True
            in_directive = False
            i += 1
            continue
        if ch == '"':
            in_str = True
            line_start = False
            out_chars.append(ch)
            i += 1
            continue
        if ch == "/" and nxt == "*":
            i += 2
            while i < n - 1 and not (txt[i] == "*" and txt[i + 1] == "/"):
                if txt[i] == "\n":
                    out_chars.append("\n")
                    line_start = True
                    in_directive = False
                i += 1
            i = min(i + 2, n)
            continue
        if ch == "/" and nxt == "/":
            i += 2
            while i < n and txt[i] != "\n":
                i += 1
            continue
        if ch == "#":
            if line_start:
                rest_end = txt.find("\n", i)
                rest = txt[i : rest_end if rest_end != -1 else n]
                if DIRECTIVE_RE.match(rest):
                    in_directive = True
                    line_start = False
                    out_chars.append(ch)
                    i += 1
                    continue
                while i < n and txt[i] != "\n":
                    i += 1
                continue
            elif in_directive:
                out_chars.append(ch)
                i += 1
                continue
            else:
                while i < n and txt[i] != "\n":
                    i += 1
                continue
        if not ch.isspace():
            line_start = False
        out_chars.append(ch)
        i += 1

    cleaned = "".join(out_chars)
    out: list[str] = []
    for raw in cleaned.splitlines():
        line = raw.rstrip()
        if line or (out and out[-1]):
            out.append(line)
    while out and not out[-1]:
        out.pop()
    return "\n".join(out) + "\n"


def extract_brace_span(txt: str, open_end: int) -> tuple[int, int]:
    depth, i = 1, open_end
    while i < len(txt) and depth > 0:
        if txt[i] == "{":
            depth += 1
        elif txt[i] == "}":
            depth -= 1
        i += 1
    return open_end, i - 1


def replace_once(txt: str, old: str, new: str, label: str) -> str:
    cnt = txt.count(old)
    if cnt != 1:
        raise SystemExit(f"[PATCH_ANCHOR_MISS] {label}: expected 1 match for literal anchor, found {cnt}")
    return txt.replace(old, new, 1)


def sub_once(txt: str, pattern: str, repl: str | Callable[[re.Match[str]], str], label: str, flags: int = 0) -> str:
    out, n = re.subn(pattern, repl, txt, count=0, flags=flags)
    if n != 1:
        raise SystemExit(f"[PATCH_ANCHOR_MISS] {label}: expected 1 regex match, found {n}")
    return out


def add_includes(txt: str, extras: tuple[str, ...], label: str) -> str:
    m = re.search(r"Includes\s*=\s*\{", txt)
    if not m:
        raise SystemExit(f"[PATCH_ANCHOR_MISS] {label}: missing Includes block")
    s, e = extract_brace_span(txt, m.end())
    block = txt[s:e]
    add = "".join(f'\t"{inc}"\n' for inc in extras if f'"{inc}"' not in block)
    if not block.endswith("\n"):
        add = "\n" + add
    return txt[:e] + add + txt[e:]


def patch_maincode(txt: str, name: str, fn: Callable[[str], str], label: str) -> str:
    m = re.search(rf"\bMainCode\s+{re.escape(name)}\s*\{{", txt)
    if not m:
        raise SystemExit(f"[PATCH_ANCHOR_MISS] {label}: MainCode {name} not found")
    s, e = extract_brace_span(txt, m.end())
    return txt[:s] + fn(txt[s:e]) + txt[e:]


# ---------------- Shared Snippets ----------------

SNIPPET_DOWNSAMPLE = """\t\t\t\tfloat peak = max( vColor.r, max( vColor.g, vColor.b ) );
\t\t\t\tfloat valley = min( vColor.r, min( vColor.g, vColor.b ) );
\t\t\t\tfloat lum = dot( vColor.rgb, LUMINANCE_VECTOR );
\t\t\t\tfloat effThresh = max( BrightThreshold, ML_CFG_TONEGUARD_CEIL * 0.96f );
\t\t\t\tfloat vMax = max( 0.0f, peak - effThresh );
\t\t\t\tvMax /= ( 0.45f + vMax );
\t\t\t\tfloat relChroma = ( peak - valley ) / max( peak, 0.001f );
\t\t\t\tfloat chromaW = smoothstep( 0.26f, 0.64f, relChroma );
\t\t\t\tfloat cGate = lerp( 1.0f, chromaW, saturate( ML_CFG_BLOOM_CHROMA_GATE ) );
\t\t\t\tfloat ultraHot = smoothstep( effThresh + 0.35f, effThresh + 1.10f, peak );
\t\t\t\tfloat gate = max( cGate, ultraHot );
\t\t\t\tfloat3 satCol = max( lerp( vec3( lum ), vColor.rgb, max( ML_CFG_BLOOM_SATURATION, 1.0f ) ), vec3( 0.0f ) );
\t\t\t\tfloat sp = max( max( satCol.r, max( satCol.g, satCol.b ) ), 0.001f );
\t\t\t\tfloat3 vivid = lerp( vColor.rgb, satCol * ( peak / sp ), chromaW );
\t\t\t\tfloat bloomMul = clamp( ML_CFG_BLOOM_STRENGTH, 0.0f, 2.0f );
\t\t\t\tfloat logLuminance = log( max( 0.0f, lum ) + 0.0001f );
\t\t\t\treturn float4( vivid * ( vMax * gate * bloomMul ), logLuminance );"""

SNIPPET_GUI_PORTRAIT_FUNCS = """\t\t\tfloat3 MaliangExtractChromaGlow( float4 Tap, float Thresh, float SatBoost, float ChromaGate )
\t\t\t{
\t\t\t\tfloat3 rgb = max( Tap.rgb, vec3( 0.0f ) );
\t\t\t\tfloat peak = max( rgb.r, max( rgb.g, rgb.b ) );
\t\t\t\tfloat valley = min( rgb.r, min( rgb.g, rgb.b ) );
\t\t\t\tfloat chroma = peak - valley;
\t\t\t\tfloat relChroma = chroma / max( peak, 0.001f );
\t\t\t\tfloat lum = dot( rgb, float3( 0.2126f, 0.7152f, 0.0722f ) );
\t\t\t\tfloat hot = smoothstep( Thresh, min( Thresh + 0.14f, 1.02f ), peak );
\t\t\t\tfloat chromaW = smoothstep( 0.28f, 0.62f, relChroma );
\t\t\t\tfloat cGate = lerp( 1.0f, chromaW, ChromaGate );
\t\t\t\tfloat ultraHot = smoothstep( 0.96f, 1.00f, peak ) * 0.14f;
\t\t\t\tfloat gate = saturate( hot * max( cGate, ultraHot ) ) * smoothstep( 0.02f, 0.16f, Tap.a );
\t\t\t\tfloat3 satRGB = max( lerp( vec3( lum ), rgb, SatBoost ), vec3( 0.0f ) );
\t\t\t\tfloat sp = max( max( satRGB.r, max( satRGB.g, satRGB.b ) ), 0.001f );
\t\t\t\tfloat3 vivid = lerp( rgb, satRGB * ( peak / sp ), chromaW * 0.65f );
\t\t\t\treturn vivid * gate;
\t\t\t}
\t\t\tfloat3 MaliangSampleBloomTap( float2 UV, float LodVal, float Thresh, float SatBoost, float ChromaGate )
\t\t\t{
\t\t\t\tfloat inBounds = step( 0.004f, UV.x ) * step( UV.x, 0.996f ) * step( 0.004f, UV.y ) * step( UV.y, 0.996f );
\t\t\t\tif ( inBounds < 0.5f )
\t\t\t\t{
\t\t\t\t\treturn vec3( 0.0f );
\t\t\t\t}
\t\t\t\treturn MaliangExtractChromaGlow( PdxTex2DLod( Portrait, UV, LodVal ), Thresh, SatBoost, ChromaGate );
\t\t\t}
\t\t\tfloat3 MaliangComputePortraitChromaBloom( float2 PUV, float BaseLod )
\t\t\t{
\t\t\t\tfloat Str = max( ML_CFG_BLOOM_STRENGTH, 0.0f );
\t\t\t\tif ( Str < 0.01f )
\t\t\t\t{
\t\t\t\t\treturn vec3( 0.0f );
\t\t\t\t}
\t\t\t\tfloat Thresh = clamp( ML_CFG_BLOOM_THRESHOLD, 0.25f, 0.96f );
\t\t\t\tfloat SatB = max( ML_CFG_BLOOM_SATURATION, 1.0f );
\t\t\t\tfloat CGate = saturate( ML_CFG_BLOOM_CHROMA_GATE );
\t\t\t\tfloat2 InvSz = 1.0f / max( PortraitTextureSize, float2( 256.0f, 256.0f ) );
\t\t\t\tfloat Rad = max( ML_CFG_BLOOM_RADIUS, 0.20f );
\t\t\t\tfloat L0 = max( BaseLod, 0.0f ) + 0.9f;
\t\t\t\tfloat L1 = max( BaseLod, 0.0f ) + 2.1f;
\t\t\t\tfloat L2 = max( BaseLod, 0.0f ) + 3.5f;
\t\t\t\tfloat2 O0 = InvSz * ( 1.8f * Rad );
\t\t\t\tfloat2 O1 = InvSz * ( 5.8f * Rad );
\t\t\t\tfloat2 O2 = InvSz * ( 16.0f * Rad );
\t\t\t\tfloat3 Tight = (
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2(  O0.x,  O0.y ), L0, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2( -O0.x,  O0.y ), L0, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2(  O0.x, -O0.y ), L0, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2( -O0.x, -O0.y ), L0, Thresh, SatB, CGate )
\t\t\t\t) * 0.25f;
\t\t\t\tfloat3 Mid = (
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2(  O1.x, 0.0f ), L1, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2( -O1.x, 0.0f ), L1, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2( 0.0f,  O1.y ), L1, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2( 0.0f, -O1.y ), L1, Thresh, SatB, CGate )
\t\t\t\t) * 0.25f;
\t\t\t\tfloat3 Wide = (
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2(  O2.x,  O2.y ), L2, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2( -O2.x,  O2.y ), L2, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2(  O2.x, -O2.y ), L2, Thresh, SatB, CGate ) +
\t\t\t\t\tMaliangSampleBloomTap( PUV + float2( -O2.x, -O2.y ), L2, Thresh, SatB, CGate )
\t\t\t\t) * 0.25f;
\t\t\t\tfloat3 BloomSum = Tight * 0.52f + Mid * 0.30f + Wide * 0.18f;
\t\t\t\tfloat Anam = saturate( ML_CFG_BLOOM_ANAMORPHIC );
\t\t\t\tif ( Anam > 0.01f )
\t\t\t\t{
\t\t\t\t\tfloat LA = max( BaseLod, 0.0f ) + 2.4f;
\t\t\t\t\tfloat ax1 = InvSz.x * ( 18.0f * Rad );
\t\t\t\t\tfloat3 Streak = (
\t\t\t\t\t\tMaliangSampleBloomTap( PUV + float2(  ax1, 0.0f ), LA, Thresh, SatB, CGate ) +
\t\t\t\t\t\tMaliangSampleBloomTap( PUV + float2( -ax1, 0.0f ), LA, Thresh, SatB, CGate )
\t\t\t\t\t) * 0.46f;
\t\t\t\t\tBloomSum += Streak * Anam;
\t\t\t\t}
\t\t\t\treturn BloomSum * Str;
\t\t\t}"""


def _portrait_key_light_fn(use_struct_light: bool) -> str:
    lt_expr = "float( Light_Direction_Type[i].Type )" if use_struct_light else "Light_Direction_Type[i].w"
    dir_expr = "Light_Direction_Type[i].vDirection" if use_struct_light else "Light_Direction_Type[i].xyz"
    return f"""\t\tvoid MaliangExtractPortraitKeyLight( float3 WorldSpacePos, SLightingProperties LightingProps, out float3 KeyDir, out float3 KeyCol, out float KeyShadow )
\t\t{{
\t\t\tKeyDir = LightingProps._ToLightDir;
\t\t\tKeyCol = LightingProps._LightIntensity;
\t\t\tKeyShadow = LightingProps._ShadowTerm;
\t\t\tfloat BestLum = 0.0f;
\t\t\tfor ( int i = 0; i < LIGHT_COUNT; ++i )
\t\t\t{{
\t\t\t\tfloat lt = {lt_expr};
\t\t\t\tfloat3 lcol = Light_Color_Falloff[i].rgb;
\t\t\t\tfloat lsum = lcol.r + lcol.g + lcol.b;
\t\t\t\tif ( lsum <= 0.005f )
\t\t\t\t{{
\t\t\t\t\tcontinue;
\t\t\t\t}}
\t\t\t\tfloat LightShadow = ( Light_InnerCone_OuterCone_AffectedByShadows[i].z > 0.5f ) ? LightingProps._ShadowTerm : 1.0f;
\t\t\t\tfloat3 LDir = LightingProps._ToLightDir;
\t\t\t\tfloat3 LInt = vec3( 0.0f );
\t\t\t\tif ( lt == LIGHT_TYPE_DIRECTIONAL )
\t\t\t\t{{
\t\t\t\t\tLDir = MaliangCoreSafeNorm( -{dir_expr}, LightingProps._ToLightDir );
\t\t\t\t\tLInt = lcol;
\t\t\t\t}}
\t\t\t\telse if ( lt == LIGHT_TYPE_POINTLIGHT || lt == LIGHT_TYPE_SPOTLIGHT )
\t\t\t\t{{
\t\t\t\t\tfloat3 PosToLight = Light_Position_Radius[i].xyz - WorldSpacePos;
\t\t\t\t\tfloat Dist = max( length( PosToLight ), 1e-4f );
\t\t\t\t\tLDir = PosToLight / Dist;
\t\t\t\t\tfloat Atten = CalcLightFalloff( Light_Position_Radius[i].w, Dist, Light_Color_Falloff[i].w );
\t\t\t\t\tif ( lt == LIGHT_TYPE_SPOTLIGHT )
\t\t\t\t\t{{
\t\t\t\t\t\tfloat PdotL = dot( -LDir, {dir_expr} );
\t\t\t\t\t\tfloat OuterC = Light_InnerCone_OuterCone_AffectedByShadows[i].y;
\t\t\t\t\t\tfloat InnerC = max( Light_InnerCone_OuterCone_AffectedByShadows[i].x, OuterC + 1e-4f );
\t\t\t\t\t\tAtten *= smoothstep( OuterC, InnerC, PdotL );
\t\t\t\t\t}}
\t\t\t\t\tLInt = lcol * Atten;
\t\t\t\t}}
\t\t\t\tfloat Lum = LInt.r + LInt.g + LInt.b;
\t\t\t\tif ( Lum > BestLum )
\t\t\t\t{{
\t\t\t\t\tBestLum = Lum;
\t\t\t\t\tKeyDir = LDir;
\t\t\t\t\tKeyCol = LInt;
\t\t\t\t\tKeyShadow = LightShadow;
\t\t\t\t}}
\t\t\t}}
\t\t}}"""


SNIPPET_CK3_COURT_KEY_LIGHT = """\t\tvoid MaliangExtractCourtKeyLight( float3 WorldSpacePos, float ShadowTerm[ SHADOWS_COUNT ], SLightingProperties LightingProps, out float3 KeyDir, out float3 KeyCol, out float KeyShadow )
\t\t{
\t\t\tKeyDir = LightingProps._ToLightDir;
\t\t\tKeyCol = LightingProps._LightIntensity;
\t\t\tKeyShadow = 1.0f;
\t\t\tfloat BestLum = 0.0f;
\t\t\tint MaxL = min( CurrentLightCount, 6 );
\t\t\tfor ( int i = 0; i < MaxL; ++i )
\t\t\t{
\t\t\t\tfloat lt = Light_Direction_Type[i].w;
\t\t\t\tint ShadowToUse = int( Light_InnerCone_OuterCone_ShadowToUse[i].z );
\t\t\t\tfloat LightShadow = ( ShadowToUse >= 0 && ShadowToUse < SHADOWS_COUNT ) ? ShadowTerm[ ShadowToUse ] : 1.0f;
\t\t\t\tfloat3 LDir = LightingProps._ToLightDir;
\t\t\t\tfloat3 LInt = vec3( 0.0f );
\t\t\t\tif ( lt == LIGHT_TYPE_DIRECTIONAL )
\t\t\t\t{
\t\t\t\t\tLDir = MaliangCoreSafeNorm( -Light_Direction_Type[i].xyz, LightingProps._ToLightDir );
\t\t\t\t\tLInt = Light_Color_Intensity[i].rgb;
\t\t\t\t}
\t\t\t\telse if ( lt == LIGHT_TYPE_POINTLIGHT || lt == LIGHT_TYPE_SPOTLIGHT || lt == LIGHT_TYPE_DISC || lt == LIGHT_TYPE_SPHERE )
\t\t\t\t{
\t\t\t\t\tfloat3 PosToLight = Light_Position_Radius[i].xyz - WorldSpacePos;
\t\t\t\t\tfloat Dist = max( length( PosToLight ), 1e-4f );
\t\t\t\t\tLDir = PosToLight / Dist;
\t\t\t\t\tfloat Atten = CalculatePointLightAttenuation( PosToLight, max( Light_Position_Radius[i].w, 0.1f ) );
\t\t\t\t\tif ( lt == LIGHT_TYPE_SPOTLIGHT )
\t\t\t\t\t{
\t\t\t\t\t\tfloat3 SpotDir = MaliangCoreSafeNorm( Light_Direction_Type[i].xyz, float3( 0.0f, -1.0f, 0.0f ) );
\t\t\t\t\t\tfloat InnerAngle = RemapClamped( Light_InnerCone_OuterCone_ShadowToUse[i].x, 0.0f, 1.0f, 0.0f, PI / 2.0f );
\t\t\t\t\t\tfloat OuterAngle = RemapClamped( Light_InnerCone_OuterCone_ShadowToUse[i].y, 0.0f, 1.0f, 0.0f, PI / 2.0f );
\t\t\t\t\t\tAtten *= GetAngleAttenuation( LDir, -SpotDir, InnerAngle, OuterAngle );
\t\t\t\t\t}
\t\t\t\t\tfloat Scale = ( lt == LIGHT_TYPE_DISC || lt == LIGHT_TYPE_SPHERE ) ? 1.0f : 1000.0f;
\t\t\t\t\tLInt = Light_Color_Intensity[i].xyz * Light_Color_Intensity[i].w * ( Scale * Atten );
\t\t\t\t}
\t\t\t\tfloat Lum = LInt.r + LInt.g + LInt.b;
\t\t\t\tif ( Lum > BestLum )
\t\t\t\t{
\t\t\t\t\tBestLum = Lum;
\t\t\t\t\tKeyDir = LDir;
\t\t\t\t\tKeyCol = LInt;
\t\t\t\t\tKeyShadow = LightShadow;
\t\t\t\t}
\t\t\t}
\t\t}"""


def _hair_hack_block(uv_expr: str) -> str:
    return (
        "\t\t\t\t\t#ifdef HAIR_TRANSPARENCY_HACK\n"
        "\t\t\t\t\t\tif ( ML_CFG_VANILLA_HAIR_FIX > 0.01f )\n"
        "\t\t\t\t\t\t{\n"
        f"\t\t\t\t\t\t\tDiffuse.a = RescaleAlphaByMipLevel( Diffuse.a, {uv_expr}, DiffuseMap );\n"
        "\t\t\t\t\t\t\tDiffuse.a = SharpenAlpha( Diffuse.a, lerp( 0.50f, 0.36f, saturate( ML_CFG_VANILLA_HAIR_FIX ) ) );\n"
        "\t\t\t\t\t\t\tclip( Diffuse.a - lerp( 0.50f, 0.24f, saturate( ML_CFG_VANILLA_HAIR_FIX ) ) );\n"
        "\t\t\t\t\t\t}\n"
        "\t\t\t\t\t\telse\n"
        "\t\t\t\t\t\t{\n"
        "\t\t\t\t\t\t\tclip( Diffuse.a - 0.5f );\n"
        "\t\t\t\t\t\t}\n"
        "\t\t\t\t\t#endif"
    )


def patch_restorescene(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "restorescene")
    return patch_maincode(
        txt,
        "PixelShader",
        lambda b: sub_once(
            b,
            r"(#ifdef\s+ALPHA\s+(\w+)\.rgb\s*=\s*RestoreScene\s*\([^;]+;\s*#else\s+\2\s*=\s*RestoreScene\s*\([^;]+;\s*#endif)",
            (
                r"\1" + "\n"
                "\t\t\t#ifdef ALPHA\n"
                r"\t\t\t\t\2.rgb = MaliangCoreColorGrade( \2.rgb, Input.uv, 0.0f );" + "\n"
                "\t\t\t#else\n"
                r"\t\t\t\t\2.rgb = MaliangCoreColorGrade( \2.rgb, Input.uv, 1.0f );" + "\n"
                "\t\t\t#endif"
            ),
            "restorescene::ColorGrade",
            flags=re.S,
        ),
        "restorescene",
    )


# ---------------- B4 Shared Patchers (CK3 / Vic3 / EU5) ----------------

def patch_downsample(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh",), "downsample")
    return patch_maincode(
        txt,
        "PixelShaderDownSampleBrightPass",
        lambda b: sub_once(
            b,
            r"float\s+vMax\s*=\s*max\s*\([^;]+;\s*vMax\s*/=\s*\([^;]+;\s*float\s+logLuminance\s*=\s*log\s*\([^;]+;\s*return\s+float4\s*\([^;]+;",
            SNIPPET_DOWNSAMPLE.lstrip(),
            "downsample::BrightPass",
            flags=re.S,
        ),
        "downsample",
    )


def patch_gui_portrait(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh",), "gui_portrait")

    def _edit(b: str) -> str:
        b = sub_once(
            b,
            r"(float4\s+BlendColorPreMultiplied\s*\([^)]*\)\s*\{[^}]*\})",
            lambda m: m.group(1) + "\n" + SNIPPET_GUI_PORTRAIT_FUNCS,
            "gui_portrait::helpers",
            flags=re.S,
        )
        b = sub_once(
            b,
            r"(float4\s+vFrame\s*=\s*SampleImageSprite\s*\(\s*Frame\s*,\s*Input\.UV0\s*\)\s*;)",
            r"\1\n\t\t\t\tfloat3 ChromaBloom = MaliangComputePortraitChromaBloom( PortraitUV, Input.Lod );",
            "gui_portrait::ChromaBloom",
        )
        b = sub_once(
            b,
            r"if\s*\(\s*Input\.UV1\.y\s*<\s*PopOutThreshold\s*\)\s*\{\s*"
            r"vColor\s*=\s*BlendColorPreMultiplied\s*\(\s*vColor\s*,\s*vFrame\s*\)\s*;\s*"
            r"vColor\s*=\s*BlendColorPreMultiplied\s*\(\s*vColor\s*,\s*vPortrait\s*\)\s*;\s*\}\s*"
            r"else\s*\{\s*"
            r"vPortrait\s*\*=\s*vMask\s*;\s*"
            r"vColor\s*=\s*BlendColorPreMultiplied\s*\(\s*vColor\s*,\s*vPortrait\s*\)\s*;\s*"
            r"vColor\s*=\s*BlendColorPreMultiplied\s*\(\s*vColor\s*,\s*vFrame\s*\)\s*;\s*\}",
            (
                "if ( Input.UV1.y < PopOutThreshold )\n"
                "\t\t\t\t{\n"
                "\t\t\t\t\tvColor = BlendColorPreMultiplied( vColor, vFrame );\n"
                "\t\t\t\t\tvColor = BlendColorPreMultiplied( vColor, vPortrait );\n"
                "\t\t\t\t\tfloat3 ScreenBloom = ChromaBloom * ( 1.0f - saturate( vColor.rgb ) * 0.52f );\n"
                "\t\t\t\t\tvColor.rgb += ScreenBloom * saturate( vColor.a + 0.35f );\n"
                "\t\t\t\t\tvColor.a = max( vColor.a, saturate( max( ScreenBloom.r, max( ScreenBloom.g, ScreenBloom.b ) ) * 0.65f ) );\n"
                "\t\t\t\t}\n"
                "\t\t\t\telse\n"
                "\t\t\t\t{\n"
                "\t\t\t\t\tvPortrait *= vMask;\n"
                "\t\t\t\t\tvColor = BlendColorPreMultiplied( vColor, vPortrait );\n"
                "\t\t\t\t\tfloat3 ScreenBloom = ChromaBloom * ( 1.0f - saturate( vColor.rgb ) * 0.52f ) * vMask;\n"
                "\t\t\t\t\tvColor.rgb += ScreenBloom;\n"
                "\t\t\t\t\tvColor = BlendColorPreMultiplied( vColor, vFrame );\n"
                "\t\t\t\t}"
            ),
            "gui_portrait::PopOutBloom",
            flags=re.S,
        )
        return b

    return patch_maincode(txt, "PixelShader", _edit, "gui_portrait")


# ---------------- B1 Vic3 / EU5 Portrait Patchers ----------------

def _patch_jomini_portrait(txt: str, label: str, patch_coa: bool = False) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), label)
    helper = (
        "\t\tfloat3 MaliangPortraitWorldNormal( in VS_OUTPUT_PDXMESHPORTRAIT Input, float3 NormalSample )\n"
        "\t\t{\n"
        "\t\t\tfloat3x3 TBN = Create3x3( normalize( Input.Tangent ), normalize( Input.Bitangent ), normalize( Input.Normal ) );\n"
        "\t\t\treturn normalize( mul( NormalSample, TBN ) );\n"
        "\t\t}\n"
        + _portrait_key_light_fn(use_struct_light=True)
        + "\n"
    )
    txt = sub_once(
        txt,
        r"(float3\s+CommonPixelShader\s*\()",
        lambda m: helper + "\t\t" + m.group(1),
        f"{label}::helpers",
    )
    txt = sub_once(
        txt,
        r"(#ifdef\s+FAKE_SSS_EMISSIVE\s+.*?Color\s*\+=\s*SssColor\s*;\s*#endif)",
        (
            "float MlSkinMix = saturate( ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_SSS );\n"
            "\t\t\t#ifdef FAKE_SSS_EMISSIVE\n"
            "\t\t\t\tfloat3 SkinColor = RGBtoHSV( Diffuse.rgb );\n"
            "\t\t\t\tSkinColor.z = 1.0f;\n"
            "\t\t\t\tSssColor = HSVtoRGB( SkinColor ) * SssMask * 0.5f * MaterialProps._DiffuseColor;\n"
            "\t\t\t\tColor += SssColor * ( 1.0f - MlSkinMix );\n"
            "\t\t\t\tfloat3 MlKeyDir, MlKeyCol;\n"
            "\t\t\t\tfloat MlKeyShadow;\n"
            "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, LightingProps, MlKeyDir, MlKeyCol, MlKeyShadow );\n"
            "\t\t\t\tMaliangCoreSkinEnhance( Normal, LightingProps._ToCameraDir, MlKeyDir, MlKeyCol, MlKeyShadow, Diffuse.rgb, MaterialProps._PerceptualRoughness, SssMask, DiffuseIBL, ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_SSS, ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_PORE_SHEEN, Color );\n"
            "\t\t\t#endif"
        ),
        f"{label}::CommonPixelShader::SSS",
        flags=re.S,
    )
    txt = patch_maincode(
        txt,
        "PS_skin",
        lambda b: sub_once(
            b,
            r"(float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;)",
            r"\1\n\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );",
            f"{label}::PS_skin",
        ),
        label,
    )
    txt = patch_maincode(
        txt,
        "PS_eye",
        lambda b: sub_once(
            b,
            r"(float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;)",
            (
                r"\1" + "\n"
                "\t\t\t\tfloat3 EyeNormal = MaliangPortraitWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tSLightingProperties EyeLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\tfloat3 EyeKeyDir, EyeKeyCol;\n"
                "\t\t\t\tfloat EyeKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, EyeLP, EyeKeyDir, EyeKeyCol, EyeKeyShadow );\n"
                "\t\t\t\tfloat3 EyeReflDir = reflect( -EyeLP._ToCameraDir, EyeNormal );\n"
                "\t\t\t\tfloat3 EyeEnvRefl = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( EyeLP._CubemapYRotation ), EyeReflDir ), 0.5f ).rgb * EyeLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreEyeEnhance( EyeNormal, EyeLP._ToCameraDir, EyeKeyDir, EyeKeyCol, EyeKeyShadow, Diffuse.rgb, ColorMaskStrength, EyeEnvRefl, ML_CFG_VANILLA_PORTRAIT * ML_CFG_EYE_OPTICS, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.08f, ML_CFG_TONEGUARD_CEIL + 0.16f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            f"{label}::PS_eye",
        ),
        label,
    )

    def _att_patch(b: str) -> str:
        return sub_once(
            b,
            r"(float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;)",
            (
                "float3 AttNormal = MaliangPortraitWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tfloat AttMicroAO;\n"
                "\t\t\t\tfloat AttRough = saturate( Properties.a );\n"
                "\t\t\t\tMaliangCoreSpecAA( AttNormal, NormalSample, AttRough, AttMicroAO );\n"
                "\t\t\t\tProperties.a = AttRough;\n"
                "\t\t\t\t" + r"\1" + "\n"
                "\t\t\t\tSLightingProperties AttLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\tfloat3 AttKeyDir, AttKeyCol;\n"
                "\t\t\t\tfloat AttKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, AttLP, AttKeyDir, AttKeyCol, AttKeyShadow );\n"
                "\t\t\t\tfloat3 AttDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( AttLP._CubemapYRotation ), AttNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * AttLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreClothEnhance( AttNormal, AttLP._ToCameraDir, AttKeyDir, AttKeyCol, AttKeyShadow, Diffuse.rgb, AttRough, saturate( Properties.b ), AttMicroAO, AttDiffIBL, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_CLOTH_PBR, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            f"{label}::PS_attachment",
        )

    txt = patch_maincode(txt, "PS_attachment", _att_patch, label)
    if patch_coa:
        txt = patch_maincode(txt, "PS_attachment_coa", _att_patch, label)

    def _hair_patch(b: str) -> str:
        b = sub_once(
            b,
            r"(float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;)",
            (
                r"\1" + "\n"
                "\t\t\t\tfloat3 HairNormal = MaliangPortraitWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tSLightingProperties HairLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\tfloat3 HairKeyDir, HairKeyCol;\n"
                "\t\t\t\tfloat HairKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, HairLP, HairKeyDir, HairKeyCol, HairKeyShadow );\n"
                "\t\t\t\tfloat3 HairDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( HairLP._CubemapYRotation ), HairNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * HairLP._CubemapIntensity;\n"
                "\t\t\t\tfloat StrandMask = smoothstep( 0.01f, 0.25f, ColorMaskStrength );\n"
                "\t\t\t\tMaliangCoreHairEnhance( HairNormal, Input.Bitangent, HairLP._ToCameraDir, HairKeyDir, HairKeyCol, HairKeyShadow, Diffuse.rgb, saturate( Properties.a ), StrandMask, HairDiffIBL, UV0, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_HAIR_FIX * ML_CFG_HAIR_SHEEN, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            f"{label}::PS_hair",
        )
        return sub_once(
            b,
            r"#ifdef\s+HAIR_TRANSPARENCY_HACK\s+clip\s*\(\s*Diffuse\.a\s*-\s*0\.5f?\s*\)\s*;\s*#endif",
            _hair_hack_block("UV0").lstrip(),
            f"{label}::PS_hair::hack",
            flags=re.S,
        )

    txt = patch_maincode(txt, "PS_hair", _hair_patch, label)
    txt = patch_maincode(
        txt,
        "PS_hair_double_sided",
        lambda b: sub_once(
            b,
            r"(float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;)",
            (
                r"\1" + "\n"
                "\t\t\t\tfloat3 HairNormal = MaliangPortraitWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tSLightingProperties HairLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\tfloat3 HairKeyDir, HairKeyCol;\n"
                "\t\t\t\tfloat HairKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, HairLP, HairKeyDir, HairKeyCol, HairKeyShadow );\n"
                "\t\t\t\tfloat3 HairDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( HairLP._CubemapYRotation ), HairNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * HairLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreHairEnhance( HairNormal, Input.Bitangent, HairLP._ToCameraDir, HairKeyDir, HairKeyCol, HairKeyShadow, Diffuse.rgb, saturate( Properties.a ), 1.0f, HairDiffIBL, UV0, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_HAIR_FIX * ML_CFG_HAIR_SHEEN * 0.85f, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            f"{label}::PS_hair_double_sided",
        ),
        label,
    )
    return txt


def patch_vic3_portrait(txt: str) -> str:
    return _patch_jomini_portrait(txt, "vic3::portrait", patch_coa=False)


def patch_eu5_portrait(txt: str) -> str:
    return _patch_jomini_portrait(txt, "eu5::portrait", patch_coa=True)


# ---------------- B1 CK3 Portrait & Royal Court Patchers ----------------

def patch_ck3_portrait(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "ck3::portrait")
    txt = sub_once(
        txt,
        r"(float3\s+CommonPixelShaderColor\s*\()",
        lambda m: _portrait_key_light_fn(use_struct_light=False) + "\n\t\t" + m.group(1),
        "ck3::portrait::keylight",
    )
    txt = sub_once(
        txt,
        r"(float\s+ScatteringMask\s*=\s*Properties\.r\s*;)",
        r"\1\n\t\t\tfloat MlSkinMix = saturate( ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_SSS );",
        "ck3::portrait::skinmix",
    )
    txt = replace_once(txt, "Color += ScatteringColor;", "Color += ScatteringColor * ( 1.0f - MlSkinMix );", "ck3::portrait::fake_sss")
    txt = sub_once(
        txt,
        r"Color\s*\+=\s*DiffuseTranslucency\s*;\s*#endif",
        (
            "#if defined( SKIN_SCATTERING )\n"
            "\t\t\t\t\tColor += DiffuseTranslucency * lerp( 1.0f, 0.38f, MlSkinMix );\n"
            "\t\t\t\t#else\n"
            "\t\t\t\t\tColor += DiffuseTranslucency;\n"
            "\t\t\t\t#endif\n"
            "\t\t\t#endif\n"
            "\t\t\t#if defined( SKIN_SCATTERING )\n"
            "\t\t\t\tfloat3 MlKeyDir, MlKeyCol;\n"
            "\t\t\t\tfloat MlKeyShadow;\n"
            "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, LightingProps, MlKeyDir, MlKeyCol, MlKeyShadow );\n"
            "\t\t\t\tMaliangCoreSkinEnhance( Normal, LightingProps._ToCameraDir, MlKeyDir, MlKeyCol, MlKeyShadow, Diffuse.rgb, MaterialProps._PerceptualRoughness, ScatteringMask, DiffuseIBL, ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_SSS, ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_PORE_SHEEN, Color );\n"
            "\t\t\t#endif"
        ),
        "ck3::portrait::skin_enhance",
    )
    txt = patch_maincode(
        txt,
        "PS_skin",
        lambda b: sub_once(
            b,
            r"(float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;)",
            r"\1\n\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );",
            "ck3::portrait::PS_skin",
        ),
        "ck3::portrait",
    )
    txt = patch_maincode(
        txt,
        "PS_eye",
        lambda b: sub_once(
            b,
            r"float3\s+Color\s*=\s*CommonPixelShader\s*\(\s*Diffuse\s*,\s*Properties\s*,\s*NormalSample\s*,\s*Input\s*\)\s*;",
            (
                "float3 EyeNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, EyeNormal, Input );\n"
                "\t\t\t\tSLightingProperties EyeLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\tfloat3 EyeKeyDir, EyeKeyCol;\n"
                "\t\t\t\tfloat EyeKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, EyeLP, EyeKeyDir, EyeKeyCol, EyeKeyShadow );\n"
                "\t\t\t\tfloat3 EyeReflDir = reflect( -EyeLP._ToCameraDir, EyeNormal );\n"
                "\t\t\t\tfloat3 EyeEnvRefl = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( EyeLP._CubemapYRotation ), EyeReflDir ), 0.5f ).rgb * EyeLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreEyeEnhance( EyeNormal, EyeLP._ToCameraDir, EyeKeyDir, EyeKeyCol, EyeKeyShadow, Diffuse.rgb, ColorMaskStrength, EyeEnvRefl, ML_CFG_VANILLA_PORTRAIT * ML_CFG_EYE_OPTICS, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.08f, ML_CFG_TONEGUARD_CEIL + 0.16f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::portrait::PS_eye",
        ),
        "ck3::portrait",
    )
    txt = patch_maincode(
        txt,
        "PS_attachment",
        lambda b: sub_once(
            b,
            r"#ifdef\s+VARIATIONS_ENABLED\s+float3\s+Color\s*=\s*CommonPixelShaderWithTwoNormal\s*\([^;]+;\s*#else\s+float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;\s*#endif",
            (
                "#ifdef VARIATIONS_ENABLED\n"
                "\t\t\t\t\tfloat3 AttNormal = TangentSpaceToWorldNormalWithTwoNormal( Input, NormalSample, PatternNormal, NormalUVChannel );\n"
                "\t\t\t\t#else\n"
                "\t\t\t\t\tfloat3 AttNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\t#endif\n"
                "\t\t\t\tfloat AttMicroAO;\n"
                "\t\t\t\tfloat AttRough = saturate( Properties.a );\n"
                "\t\t\t\tMaliangCoreSpecAA( AttNormal, NormalSample, AttRough, AttMicroAO );\n"
                "\t\t\t\tProperties.a = AttRough;\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, AttNormal, Input );\n"
                "\t\t\t\tSLightingProperties AttLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\tfloat3 AttKeyDir, AttKeyCol;\n"
                "\t\t\t\tfloat AttKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, AttLP, AttKeyDir, AttKeyCol, AttKeyShadow );\n"
                "\t\t\t\tfloat3 AttDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( AttLP._CubemapYRotation ), AttNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * AttLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreClothEnhance( AttNormal, AttLP._ToCameraDir, AttKeyDir, AttKeyCol, AttKeyShadow, Diffuse.rgb, AttRough, saturate( Properties.b ), AttMicroAO, AttDiffIBL, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_CLOTH_PBR, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::portrait::PS_attachment",
            flags=re.S,
        ),
        "ck3::portrait",
    )

    def _ck3_hair(b: str) -> str:
        b = sub_once(
            b,
            r"float3\s+Color\s*=\s*CommonPixelShader\s*\(\s*Diffuse\s*,\s*Properties\s*,\s*NormalSample\s*,\s*Input\s*\)\s*;",
            (
                "float3 HairNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, HairNormal, Input );\n"
                "\t\t\t\tSLightingProperties HairLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\tfloat3 HairKeyDir, HairKeyCol;\n"
                "\t\t\t\tfloat HairKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, HairLP, HairKeyDir, HairKeyCol, HairKeyShadow );\n"
                "\t\t\t\tfloat3 HairDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( HairLP._CubemapYRotation ), HairNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * HairLP._CubemapIntensity;\n"
                "\t\t\t\tfloat StrandMask = smoothstep( 0.01f, 0.25f, ColorMaskStrength );\n"
                "\t\t\t\tMaliangCoreHairEnhance( HairNormal, Input.Bitangent, HairLP._ToCameraDir, HairKeyDir, HairKeyCol, HairKeyShadow, Diffuse.rgb, saturate( Properties.a ), StrandMask, HairDiffIBL, UV0, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_HAIR_FIX * ML_CFG_HAIR_SHEEN, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::portrait::PS_hair",
        )
        return sub_once(
            b,
            r"#ifdef\s+HAIR_TRANSPARENCY_HACK\s+clip\s*\(\s*Diffuse\.a\s*-\s*0\.5f?\s*\)\s*;\s*#endif",
            _hair_hack_block("UV0").lstrip(),
            "ck3::portrait::PS_hair::hack",
            flags=re.S,
        )

    txt = patch_maincode(txt, "PS_hair", _ck3_hair, "ck3::portrait")
    txt = patch_maincode(
        txt,
        "PS_hair_double_sided",
        lambda b: sub_once(
            b,
            r"float3\s+Color\s*=\s*CommonPixelShader\s*\(\s*Diffuse\s*,\s*Properties\s*,\s*NormalSample\s*,\s*Input\s*\)\s*;",
            (
                "float3 HairNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, HairNormal, Input );\n"
                "\t\t\t\tSLightingProperties HairLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\tfloat3 HairKeyDir, HairKeyCol;\n"
                "\t\t\t\tfloat HairKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, HairLP, HairKeyDir, HairKeyCol, HairKeyShadow );\n"
                "\t\t\t\tfloat3 HairDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( HairLP._CubemapYRotation ), HairNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * HairLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreHairEnhance( HairNormal, Input.Bitangent, HairLP._ToCameraDir, HairKeyDir, HairKeyCol, HairKeyShadow, Diffuse.rgb, saturate( Properties.a ), 1.0f, HairDiffIBL, UV0, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_HAIR_FIX * ML_CFG_HAIR_SHEEN * 0.85f, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::portrait::PS_hair_double_sided",
        ),
        "ck3::portrait",
    )

    def _ck3_aniso(b: str) -> str:
        b = sub_once(
            b,
            r"(float3\s+Color\s*=\s*CalculateHairLighting\s*\([^;]+;)",
            (
                r"\1" + "\n"
                "\t\t\t\tfloat3 AhKeyDir, AhKeyCol;\n"
                "\t\t\t\tfloat AhKeyShadow;\n"
                "\t\t\t\tMaliangExtractPortraitKeyLight( Input.WorldSpacePos, LightingProps, AhKeyDir, AhKeyCol, AhKeyShadow );\n"
                "\t\t\t\tfloat3 AhDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( LightingProps._CubemapYRotation ), Normal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * LightingProps._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreHairEnhance( Normal, T, LightingProps._ToCameraDir, AhKeyDir, AhKeyCol, AhKeyShadow, HairBaseDiffuse, saturate( Properties.a ), smoothstep( 0.01f, 0.25f, ColorMaskStrength ), AhDiffIBL, DIFFUSE_UV_SET, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_HAIR_FIX * ML_CFG_HAIR_SHEEN * 0.25f, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.06f, ML_CFG_TONEGUARD_CEIL + 0.12f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::portrait::PS_anisotropic_hair",
        )
        return sub_once(
            b,
            r"#ifdef\s+HAIR_TRANSPARENCY_HACK\s+clip\s*\(\s*Diffuse\.a\s*-\s*0\.5f?\s*\)\s*;\s*#endif",
            _hair_hack_block("DIFFUSE_UV_SET").lstrip(),
            "ck3::portrait::PS_anisotropic_hair::hack",
            flags=re.S,
        )

    return patch_maincode(txt, "PS_anisotropic_hair", _ck3_aniso, "ck3::portrait")


def _court_shadow_arr(var: str) -> str:
    return (
        f"\t\t\t\tfloat {var}[ SHADOWS_COUNT ] =\n"
        "\t\t\t\t#ifdef PDX_GLSL\n"
        "\t\t\t\t\tfloat[ SHADOWS_COUNT ]( 1.0f, 1.0f, 1.0f, 1.0f );\n"
        "\t\t\t\t#else\n"
        "\t\t\t\t\t{ 1.0f, 1.0f, 1.0f, 1.0f };\n"
        "\t\t\t\t#endif\n"
        f"\t\t\t\tCalculateShadowTerms( Input.WorldSpacePos, {var} );\n"
    )


def patch_ck3_court(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "ck3::court")
    txt = sub_once(
        txt,
        r"(float3\s+CommonPixelShaderColor\s*\()",
        lambda m: SNIPPET_CK3_COURT_KEY_LIGHT + "\n\t\t" + m.group(1),
        "ck3::court::keylight",
    )
    txt = sub_once(
        txt,
        r"(GetSpecularAA\s*\(\s*Normal\s*,\s*1\.0f\s*,\s*1\.0f\s*,\s*Properties\.a\s*\)\s*;)",
        r"\1\n\t\t\tDiffuse.rgb = MaliangCoreCourtAlbedoFloor( Diffuse.rgb, Properties.b, ML_CFG_COURT_AMBIENT_LIFT );",
        "ck3::court::albedo_floor",
    )
    txt = replace_once(
        txt,
        "float3 Color = DiffuseIBL + SpecularIBL + DiffuseLight + SpecularLight + DiffuseTranslucency;",
        (
            "float MlSkinMix = saturate( ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_SSS );\n"
            "\t\t\t#if defined( SKIN_SCATTERING )\n"
            "\t\t\t\tfloat3 Color = DiffuseIBL + SpecularIBL + DiffuseLight + SpecularLight + DiffuseTranslucency * lerp( 1.0f, 0.38f, MlSkinMix );\n"
            "\t\t\t\tfloat3 MlKeyDir, MlKeyCol;\n"
            "\t\t\t\tfloat MlKeyShadow;\n"
            "\t\t\t\tMaliangExtractCourtKeyLight( Input.WorldSpacePos, Shadows, LightingProps, MlKeyDir, MlKeyCol, MlKeyShadow );\n"
            "\t\t\t\tMaliangCoreSkinEnhance( Normal, LightingProps._ToCameraDir, MlKeyDir, MlKeyCol, MlKeyShadow, Diffuse.rgb, MaterialProps._PerceptualRoughness, ScatteringMask, DiffuseIBL, ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_SSS, ML_CFG_VANILLA_PORTRAIT * ML_CFG_SKIN_PORE_SHEEN, Color );\n"
            "\t\t\t#else\n"
            "\t\t\t\tfloat3 Color = DiffuseIBL + SpecularIBL + DiffuseLight + SpecularLight + DiffuseTranslucency;\n"
            "\t\t\t#endif"
        ),
        "ck3::court::skin",
    )
    txt = sub_once(
        txt,
        r"(ScatteringColor\s*=\s*HSVtoRGB\(\s*SkinColor\s*\)\s*\*\s*ScatteringMask\s*\*\s*0\.5f\s*\*\s*MaterialProps\._DiffuseColor;\s*)Color\s*\+=\s*ScatteringColor;(\s*#endif\s*)(DebugReturn\([^;]+DiffuseTranslucency)",
        r"\1Color += ScatteringColor * ( 1.0f - MlSkinMix );\2MaliangCoreCourtRelight( Normal, LightingProps._ToCameraDir, MaterialProps._DiffuseColor, MaterialProps._PerceptualRoughness, saturate( Properties.b ), DiffuseIBL, ML_CFG_COURT_AMBIENT_LIFT, Color );\n\t\t\t\3",
        "ck3::court::fake_sss_and_relight",
        flags=re.S,
    )
    txt = patch_maincode(
        txt,
        "PS_skin",
        lambda b: sub_once(
            b,
            r"(float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;)",
            r"\1\n\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, ML_CFG_VANILLA_TONEGUARD );",
            "ck3::court::PS_skin",
        ),
        "ck3::court",
    )
    txt = patch_maincode(
        txt,
        "PS_eye",
        lambda b: sub_once(
            b,
            r"float3\s+Color\s*=\s*CommonPixelShader\s*\(\s*Diffuse\s*,\s*Properties\s*,\s*NormalSample\s*,\s*Input\s*,\s*0\.f\s*\)\s*;",
            (
                "float3 EyeNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, EyeNormal, Input, 0.0f );\n"
                "\t\t\t\tSLightingProperties EyeLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                + _court_shadow_arr("EyeShadows")
                + "\t\t\t\tfloat3 EyeKeyDir, EyeKeyCol;\n"
                "\t\t\t\tfloat EyeKeyShadow;\n"
                "\t\t\t\tMaliangExtractCourtKeyLight( Input.WorldSpacePos, EyeShadows, EyeLP, EyeKeyDir, EyeKeyCol, EyeKeyShadow );\n"
                "\t\t\t\tfloat3 EyeReflDir = reflect( -EyeLP._ToCameraDir, EyeNormal );\n"
                "\t\t\t\tfloat3 EyeEnvRefl = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( EyeLP._CubemapYRotation ), EyeReflDir ), 0.5f ).rgb * EyeLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreEyeEnhance( EyeNormal, EyeLP._ToCameraDir, EyeKeyDir, EyeKeyCol, EyeKeyShadow, Diffuse.rgb, ColorMaskStrength, EyeEnvRefl, ML_CFG_VANILLA_PORTRAIT * ML_CFG_EYE_OPTICS, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::court::PS_eye",
        ),
        "ck3::court",
    )

    def _court_att(b: str) -> str:
        b = sub_once(
            b,
            r"#ifdef\s+VARIATIONS_ENABLED\s+float3\s+Color\s*=\s*CommonPixelShaderWithTwoNormal\s*\([^;]+;\s*#else\s+float3\s+Color\s*=\s*CommonPixelShader\s*\([^;]+;\s*#endif",
            (
                "#ifdef VARIATIONS_ENABLED\n"
                "\t\t\t\t\tfloat3 AttNormal = TangentSpaceToWorldNormalWithTwoNormal( Input, NormalSample, PatternNormal, NormalUVChannel );\n"
                "\t\t\t\t#else\n"
                "\t\t\t\t\tfloat3 AttNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\t#endif\n"
                "\t\t\t\tfloat AttMicroAO;\n"
                "\t\t\t\tfloat AttRough = saturate( Properties.a );\n"
                "\t\t\t\tMaliangCoreSpecAA( AttNormal, NormalSample, AttRough, AttMicroAO );\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, AttNormal, Input, AppliedHover );\n"
                "\t\t\t\tSLightingProperties AttLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                + _court_shadow_arr("AttShadows")
                + "\t\t\t\tfloat3 AttKeyDir, AttKeyCol;\n"
                "\t\t\t\tfloat AttKeyShadow;\n"
                "\t\t\t\tMaliangExtractCourtKeyLight( Input.WorldSpacePos, AttShadows, AttLP, AttKeyDir, AttKeyCol, AttKeyShadow );\n"
                "\t\t\t\tfloat3 AttDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( AttLP._CubemapYRotation ), AttNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * AttLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreClothEnhance( AttNormal, AttLP._ToCameraDir, AttKeyDir, AttKeyCol, AttKeyShadow, Diffuse.rgb, AttRough, saturate( Properties.b ), AttMicroAO, AttDiffIBL, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_CLOTH_PBR, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::court::PS_attachment",
            flags=re.S,
        )
        return sub_once(
            b,
            r"Out\.SSAOColor\s*=\s*float4\s*\(\s*vec3\s*\(\s*0\.0f?\s*\)\s*,\s*1\.0f?\s*\)\s*;",
            "Out.SSAOColor = float4( MaliangCoreCourtSSAOColor( Diffuse.rgb, ML_CFG_COURT_AMBIENT_LIFT ), 1.0f );",
            "ck3::court::PS_attachment::ssao",
        )

    txt = patch_maincode(txt, "PS_attachment", _court_att, "ck3::court")

    def _court_hair(b: str) -> str:
        b = sub_once(
            b,
            r"float3\s+Color\s*=\s*CommonPixelShader\s*\(\s*Diffuse\s*,\s*Properties\s*,\s*NormalSample\s*,\s*Input\s*,\s*HoverMult\s*\)\s*;",
            (
                "float3 HairNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, HairNormal, Input, HoverMult );\n"
                "\t\t\t\tSLightingProperties HairLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                + _court_shadow_arr("HairShadows")
                + "\t\t\t\tfloat3 HairKeyDir, HairKeyCol;\n"
                "\t\t\t\tfloat HairKeyShadow;\n"
                "\t\t\t\tMaliangExtractCourtKeyLight( Input.WorldSpacePos, HairShadows, HairLP, HairKeyDir, HairKeyCol, HairKeyShadow );\n"
                "\t\t\t\tfloat3 HairDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( HairLP._CubemapYRotation ), HairNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * HairLP._CubemapIntensity;\n"
                "\t\t\t\tfloat StrandMask = smoothstep( 0.01f, 0.25f, ColorMaskStrength );\n"
                "\t\t\t\tMaliangCoreHairEnhance( HairNormal, Input.Bitangent, HairLP._ToCameraDir, HairKeyDir, HairKeyCol, HairKeyShadow, Diffuse.rgb, saturate( Properties.a ), StrandMask, HairDiffIBL, UV0, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_HAIR_FIX * ML_CFG_HAIR_SHEEN, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::court::PS_hair",
        )
        return sub_once(
            b,
            r"#ifdef\s+HAIR_TRANSPARENCY_HACK\s+clip\s*\(\s*Diffuse\.a\s*-\s*0\.5f?\s*\)\s*;\s*#endif",
            _hair_hack_block("UV0").lstrip(),
            "ck3::court::PS_hair::hack",
            flags=re.S,
        )

    txt = patch_maincode(txt, "PS_hair", _court_hair, "ck3::court")
    txt = patch_maincode(
        txt,
        "PS_hair_double_sided",
        lambda b: sub_once(
            b,
            r"float3\s+Color\s*=\s*CommonPixelShader\s*\(\s*Diffuse\s*,\s*Properties\s*,\s*NormalSample\s*,\s*Input\s*,\s*HoverMult\s*\)\s*;",
            (
                "float3 HairNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, HairNormal, Input, HoverMult );\n"
                "\t\t\t\tSLightingProperties HairLP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                + _court_shadow_arr("HairShadows")
                + "\t\t\t\tfloat3 HairKeyDir, HairKeyCol;\n"
                "\t\t\t\tfloat HairKeyShadow;\n"
                "\t\t\t\tMaliangExtractCourtKeyLight( Input.WorldSpacePos, HairShadows, HairLP, HairKeyDir, HairKeyCol, HairKeyShadow );\n"
                "\t\t\t\tfloat3 HairDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( HairLP._CubemapYRotation ), HairNormal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * HairLP._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreHairEnhance( HairNormal, Input.Bitangent, HairLP._ToCameraDir, HairKeyDir, HairKeyCol, HairKeyShadow, Diffuse.rgb, saturate( Properties.a ), 1.0f, HairDiffIBL, UV0, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_HAIR_FIX * ML_CFG_HAIR_SHEEN * 0.85f, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::court::PS_hair_double_sided",
        ),
        "ck3::court",
    )

    def _court_aniso(b: str) -> str:
        b = sub_once(
            b,
            r"(float3\s+Color\s*=\s*CalculateHairLighting\s*\([^;]+;)",
            (
                r"\1" + "\n"
                "\t\t\t\tfloat3 AhKeyDir, AhKeyCol;\n"
                "\t\t\t\tfloat AhKeyShadow;\n"
                "\t\t\t\tMaliangExtractCourtKeyLight( Input.WorldSpacePos, Shadows, LightingProps, AhKeyDir, AhKeyCol, AhKeyShadow );\n"
                "\t\t\t\tfloat3 AhDiffIBL = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( LightingProps._CubemapYRotation ), Normal ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * LightingProps._CubemapIntensity;\n"
                "\t\t\t\tMaliangCoreHairEnhance( Normal, T, LightingProps._ToCameraDir, AhKeyDir, AhKeyCol, AhKeyShadow, HairBaseDiffuse, saturate( Properties.a ), smoothstep( 0.01f, 0.25f, ColorMaskStrength ), AhDiffIBL, DIFFUSE_UV_SET, ML_CFG_VANILLA_PORTRAIT * ML_CFG_VANILLA_HAIR_FIX * ML_CFG_HAIR_SHEEN * 0.25f, Color );\n"
                "\t\t\t\tMaliangCoreCourtRelight( Normal, LightingProps._ToCameraDir, HairBaseDiffuse, saturate( Properties.a ), 0.0f, AhDiffIBL * HairBaseDiffuse, ML_CFG_COURT_AMBIENT_LIFT * 0.75f, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::court::PS_anisotropic_hair",
        )
        return sub_once(
            b,
            r"#ifdef\s+HAIR_TRANSPARENCY_HACK\s+clip\s*\(\s*Diffuse\.a\s*-\s*0\.5f?\s*\)\s*;\s*#endif",
            _hair_hack_block("DIFFUSE_UV_SET").lstrip(),
            "ck3::court::PS_anisotropic_hair::hack",
            flags=re.S,
        )

    txt = patch_maincode(txt, "PS_anisotropic_hair", _court_aniso, "ck3::court")

    def _court_rgb_blend(b: str) -> str:
        b = sub_once(
            b,
            r"(SMaterialProperties\s+MaterialProps\s*=\s*GetMaterialProperties\s*\()",
            "Diffuse.rgb = MaliangCoreCourtAlbedoFloor( Diffuse.rgb, Properties.b, ML_CFG_COURT_AMBIENT_LIFT );\n\t\t\t\t" + r"\1",
            "ck3::court::PS_rgb_mask_blend::albedo_floor",
        )
        b = sub_once(
            b,
            r"(float3\s+Color\s*=\s*DiffuseIBL\s*\+\s*SpecularIBL\s*\+\s*DiffuseLight\s*\+\s*SpecularLight\s*;)",
            (
                r"\1" + "\n"
                "\t\t\t\tMaliangCoreCourtRelight( Normal, LightingProps._ToCameraDir, MaterialProps._DiffuseColor, MaterialProps._PerceptualRoughness, saturate( Properties.b ), DiffuseIBL, ML_CFG_COURT_AMBIENT_LIFT, Color );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::court::PS_rgb_mask_blend",
        )
        return sub_once(
            b,
            r"Out\.SSAOColor\s*=\s*float4\s*\(\s*0\.0f?\s*,\s*0\.0f?\s*,\s*0\.0f?\s*,\s*Diffuse\.a\s*\)\s*;",
            "Out.SSAOColor = float4( MaliangCoreCourtSSAOColor( Diffuse.rgb, ML_CFG_COURT_AMBIENT_LIFT ), Diffuse.a );",
            "ck3::court::PS_rgb_mask_blend::ssao",
        )

    txt = patch_maincode(txt, "PS_rgb_mask_blend", _court_rgb_blend, "ck3::court")

    def _court_prop(b: str) -> str:
        b = sub_once(
            b,
            r"(Properties\.g\s*=\s*0\.16f;\s*float\s+HoverMult\s*=\s*GetUserData\([^;]+;\s*)float3\s+Color\s*=\s*CommonPixelShader\s*\(\s*Diffuse\s*,\s*Properties\s*,\s*NormalSample\s*,\s*Input\s*,\s*HoverMult\s*\)\s*;",
            (
                r"\1"
                "float3 CourtNormal = TangentSpaceToWorldNormal( Input, NormalSample );\n"
                "\t\t\t\tfloat CourtMicroAO;\n"
                "\t\t\t\tfloat CourtRough = saturate( Properties.a );\n"
                "\t\t\t\tMaliangCoreSpecAA( CourtNormal, NormalSample, CourtRough, CourtMicroAO );\n"
                "\t\t\t\tfloat3 Color = CommonPixelShaderColor( Diffuse, Properties, CourtNormal, Input, HoverMult );\n"
                "\t\t\t\tColor *= lerp( 1.0f, CourtMicroAO, 0.16f * ML_CFG_VANILLA_PORTRAIT );\n"
                "\t\t\t\tColor = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 2.80f, ML_CFG_TONEGUARD_CEIL + 7.20f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "ck3::court::PS_court_prop",
            flags=re.S,
        )
        return sub_once(
            b,
            r"Out\.SSAOColor\s*=\s*float4\s*\(\s*0\.0f?\s*,\s*0\.0f?\s*,\s*0\.0f?\s*,\s*Diffuse\.a\s*\)\s*;",
            "Out.SSAOColor = float4( MaliangCoreCourtSSAOColor( Diffuse.rgb, ML_CFG_COURT_AMBIENT_LIFT ), Diffuse.a );",
            "ck3::court::PS_court::ssao",
        )

    return patch_maincode(txt, "PS_court", _court_prop, "ck3::court")


# ---------------- B2 CK3 Map Fast-PBR Patcher ----------------

def patch_ck3_pdxmesh(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "ck3::pdxmesh")

    def _ps_std(b: str) -> str:
        b = sub_once(
            b,
            r"(float4\s+Properties\s*=\s*PdxTex2D\s*\(\s*PropertiesMap\s*,\s*PROPERTIES_UV_SET\s*\)\s*;)",
            r"\1\n\t\t\t\tfloat MlMicroAO = 1.0f;",
            "ck3::pdxmesh::MlMicroAO",
        )
        b = sub_once(
            b,
            r"(float3\s+Normal\s*=\s*normalize\s*\(\s*mul\s*\(\s*NormalSample\s*,\s*TBN\s*\)\s*\)\s*;)",
            (
                r"\1" + "\n"
                "\t\t\t\t\tfloat MlRough = saturate( Properties.a );\n"
                "\t\t\t\t\tMaliangCoreSpecAA( Normal, NormalSample, MlRough, MlMicroAO );\n"
                "\t\t\t\t\tProperties.a = MlRough;\n"
                "\t\t\t\t\tfloat MlBronzeMask = smoothstep( 0.34f, 0.72f, Properties.b );\n"
                "\t\t\t\t\tfloat MlGroove = saturate( ( 1.0f - MlMicroAO ) * 2.2f ) * MlBronzeMask;\n"
                "\t\t\t\t\tDiffuse.rgb = lerp( Diffuse.rgb, Diffuse.rgb * float3( 0.78f, 0.89f, 0.83f ), MlGroove * ( 0.24f * ML_CFG_BRONZE_PATINA ) );"
            ),
            "ck3::pdxmesh::SpecAA",
        )
        b = sub_once(
            b,
            r"SLightingProperties\s+LightingProps\s*=\s*GetMapLightingProperties\s*\(\s*Input\.WorldSpacePos\s*,\s*ShadowTexture\s*\)\s*;\s*"
            r"#ifdef\s+MAP_LIGHTING_HACK\s+.*?"
            r"#else\s+float3\s+Color\s*=\s*CalculateSunLighting\s*\(\s*MaterialProps\s*,\s*LightingProps\s*,\s*EnvironmentMap\s*\)\s*;\s*#endif",
            lambda m: (
                "#if defined( MAP_LIGHTING_HACK ) && !defined( MAP_LIGHTING_TERRAIN_DECAL ) && ( ML_CFG_VANILLA_MAP_FAST_PBR == 1 )\n"
                "\t\t\t\t\t\tSLightingProperties LightingProps = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );\n"
                "\t\t\t\t\t\tLightingProps._LightIntensity *= lerp( 0.35f, 1.0f, FogOfWarAlphaValue );\n"
                "\t\t\t\t\t\tLightingProps._CubemapIntensity *= lerp( 0.25f, 1.0f, FogOfWarAlphaValue );\n"
                "\t\t\t\t\t\tfloat3 Color = CalculateSunLighting( MaterialProps, LightingProps, EnvironmentMap );\n"
                "\t\t\t\t\t\tColor *= lerp( 1.0f, MlMicroAO, 0.42f );\n"
                "\t\t\t\t\t#else\n"
                "\t\t\t\t\t\t" + m.group(0) + "\n"
                "\t\t\t\t\t\tColor *= lerp( 1.0f, MlMicroAO, 0.30f );\n"
                "\t\t\t\t\t#endif"
            ),
            "ck3::pdxmesh::FastPBR",
            flags=re.S,
        )
        return sub_once(
            b,
            r"(#if\s+!defined\s*\(\s*UNDERWATER\s*\)\s*&&\s*!defined\s*\(\s*NO_FOG\s*\))",
            "Color = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.14f, ML_CFG_TONEGUARD_CEIL + 0.22f, ML_CFG_VANILLA_TONEGUARD );\n\t\t\t\t" + r"\1",
            "ck3::pdxmesh::ToneGuard1",
        )

    txt = patch_maincode(txt, "PS_standard", _ps_std, "ck3::pdxmesh")
    return patch_maincode(
        txt,
        "PS_map_floor",
        lambda b: sub_once(
            b,
            r"(#if\s+!defined\s*\(\s*UNDERWATER\s*\)\s*&&\s*!defined\s*\(\s*NO_FOG\s*\))",
            "Color = MaliangCoreToneGuard( Color, ML_CFG_TONEGUARD_KNEE + 0.14f, ML_CFG_TONEGUARD_CEIL + 0.22f, ML_CFG_VANILLA_TONEGUARD );\n\t\t\t\t" + r"\1",
            "ck3::pdxmesh::ToneGuard2",
        ),
        "ck3::pdxmesh",
    )


# ---------------- B3 Water & River Optics Patchers (CK3 / Vic3 / EU5) ----------------

def patch_ck3_water(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "ck3::pdxwater")
    return sub_once(
        txt,
        r"float4\s+Water\s*=\s*CalcWater\s*\(\s*Input\s*,\s*ShadowTerm\s*\)\._Color\s*;",
        (
            "SWaterOutput WOut = CalcWater( Input, ShadowTerm );\n"
            "\t\t\t\tfloat4 Water = WOut._Color;\n"
            "\t\t\t\tfloat3 ToCam = normalize( CameraPosition.xyz - Input.WorldSpacePos );\n"
            "\t\t\t\tMaliangCoreWaterEnhance( Input.WorldSpacePos, WOut._Depth, WOut._Normal, ToCam, _WaterToSunDir, ShadowTerm, _WaterZoomedInZoomedOutFactor, JOMINIWATER_GlobalTime, 0.0f, ML_CFG_WATER_DEPTH_OPTICS, ML_CFG_WATER_MICRO_GLINT, Water.rgb );\n"
            "\t\t\t\tWater.rgb = MaliangCoreToneGuard( Water.rgb, ML_CFG_TONEGUARD_KNEE + 0.22f, ML_CFG_TONEGUARD_CEIL + 0.35f, ML_CFG_VANILLA_TONEGUARD );"
        ),
        "ck3::pdxwater::CalcWater",
    )


def patch_ck3_river(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "ck3::river")
    txt = sub_once(
        txt,
        r"float4\s+Color\s*=\s*CalcRiverAdvanced\s*\(\s*Input\s*\)\._Color\s*;",
        "SWaterOutput ROut = CalcRiverAdvanced( Input );\n\t\t\t\tfloat4 Color = ROut._Color;",
        "ck3::river::ROut",
    )
    return sub_once(
        txt,
        r"(clip\s*\(\s*Color\.a\s*-\s*1e-5f?\s*\)\s*;)",
        (
            r"\1" + "\n"
            "\t\t\t\tfloat3 ToCam = normalize( CameraPosition.xyz - Input.WorldSpacePos );\n"
            "\t\t\t\tMaliangCoreWaterEnhance( Input.WorldSpacePos, ROut._Depth, ROut._Normal, ToCam, _WaterToSunDir, 1.0f, _WaterZoomedInZoomedOutFactor, JOMINIWATER_GlobalTime, 1.0f, ML_CFG_WATER_DEPTH_OPTICS, ML_CFG_WATER_MICRO_GLINT, Color.rgb );\n"
            "\t\t\t\tColor.rgb = MaliangCoreToneGuard( Color.rgb, ML_CFG_TONEGUARD_KNEE + 0.22f, ML_CFG_TONEGUARD_CEIL + 0.35f, ML_CFG_VANILLA_TONEGUARD );"
        ),
        "ck3::river::WaterEnhance",
    )


def patch_vic3_water(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "vic3::pdxwater")

    def _edit(b: str) -> str:
        b = sub_once(
            b,
            r"(float4\s+Water\s*=\s*float4\s*\([^;]+;)",
            r"\1\n\t\t\t\tfloat MlDepth = 1.5f;\n\t\t\t\tfloat3 MlNorm = float3( 0.0f, 1.0f, 0.0f );",
            "vic3::pdxwater::vars",
        )
        b = sub_once(
            b,
            r"(SWaterParameters\s+Params\s*=\s*SetWaterParameters\s*\(\s*Input\s*\)\s*;)",
            r"\1\n\t\t\t\t\tMlDepth = Params._Depth;\n\t\t\t\t\tMlNorm = Params._FlowNormal;",
            "vic3::pdxwater::capture",
        )
        return sub_once(
            b,
            r"(Water\.rgb\s*=\s*Water\.rgb\s*\*\s*saturate\s*\(\s*ShadowTerm\s*\+\s*_WaterShadowMultiplier\s*\)\s*;)",
            (
                r"\1" + "\n"
                "\t\t\t\t\t#ifndef WATER_UI\n"
                "\t\t\t\t\t\tfloat3 MlToCam = normalize( CameraPosition.xyz - Input.WorldSpacePos );\n"
                "\t\t\t\t\t\tMaliangCoreWaterEnhance( Input.WorldSpacePos, MlDepth, MlNorm, MlToCam, _WaterToSunDir, ShadowTerm, _WaterZoomedInZoomedOutFactor, JOMINIWATER_GlobalTime, 0.0f, ML_CFG_WATER_DEPTH_OPTICS, ML_CFG_WATER_MICRO_GLINT, Water.rgb );\n"
                "\t\t\t\t\t\tWater.rgb = MaliangCoreToneGuard( Water.rgb, ML_CFG_TONEGUARD_KNEE + 0.22f, ML_CFG_TONEGUARD_CEIL + 0.35f, ML_CFG_VANILLA_TONEGUARD );\n"
                "\t\t\t\t\t#endif"
            ),
            "vic3::pdxwater::enhance",
        )

    return patch_maincode(txt, "GameWaterPixelShader", _edit, "vic3::pdxwater")


def patch_vic3_river(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "vic3::river")
    return patch_maincode(
        txt,
        "PS_surface",
        lambda b: sub_once(
            b,
            r"(float4\s+Color\s*=\s*GameCalcRiver\s*\(\s*Input\s*\)\s*;)",
            (
                r"\1" + "\n"
                "\t\t\t\t\tfloat MlDepth = CalcDepth( Input.UV ) * Input.Width + 0.1f;\n"
                "\t\t\t\t\tfloat3 MlToCam = normalize( CameraPosition.xyz - Input.WorldSpacePos );\n"
                "\t\t\t\t\tMaliangCoreWaterEnhance( Input.WorldSpacePos, MlDepth, float3( 0.0f, 1.0f, 0.0f ), MlToCam, _WaterToSunDir, 1.0f, _WaterZoomedInZoomedOutFactor, JOMINIWATER_GlobalTime, 1.0f, ML_CFG_WATER_DEPTH_OPTICS, ML_CFG_WATER_MICRO_GLINT, Color.rgb );\n"
                "\t\t\t\t\tColor.rgb = MaliangCoreToneGuard( Color.rgb, ML_CFG_TONEGUARD_KNEE + 0.22f, ML_CFG_TONEGUARD_CEIL + 0.35f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "vic3::river::enhance",
        ),
        "vic3::river",
    )


def patch_eu5_water(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "eu5::pdxwater")
    return patch_maincode(
        txt,
        "WaterPixelShader",
        lambda b: sub_once(
            b,
            r"(SWaterOutput\s+Water\s*=\s*CalcWater\s*\(\s*Params\s*\)\s*;)",
            (
                r"\1" + "\n"
                "\t\t\t\tfloat3 MlToCam = normalize( CameraPosition.xyz - Input.WorldSpacePos );\n"
                "\t\t\t\tMaliangCoreWaterEnhance( Input.WorldSpacePos, Water._Depth, Water._Normal, MlToCam, _WaterToSunDir, 1.0f, _WaterZoomedInZoomedOutFactor, JOMINIWATER_GlobalTime, 0.0f, ML_CFG_WATER_DEPTH_OPTICS, ML_CFG_WATER_MICRO_GLINT, Water._Color.rgb );\n"
                "\t\t\t\tWater._Color.rgb = MaliangCoreToneGuard( Water._Color.rgb, ML_CFG_TONEGUARD_KNEE + 0.22f, ML_CFG_TONEGUARD_CEIL + 0.35f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "eu5::pdxwater::enhance",
        ),
        "eu5::pdxwater",
    )


def patch_eu5_river(txt: str) -> str:
    txt = strip_comments(txt)
    txt = add_includes(txt, ("maliang/maliang_user_config.fxh", "maliang/maliang_vanilla_core.fxh"), "eu5::river")
    return patch_maincode(
        txt,
        "PS_surface",
        lambda b: sub_once(
            b,
            r"(SWaterOutput\s+Water\s*=\s*CalcRiverAdvanced\s*\(\s*Input\s*\)\s*;)",
            (
                r"\1" + "\n"
                "\t\t\t\t\tfloat3 MlToCam = normalize( CameraPosition.xyz - Input.WorldSpacePos );\n"
                "\t\t\t\t\tMaliangCoreWaterEnhance( Input.WorldSpacePos, Water._Depth, Water._Normal, MlToCam, _WaterToSunDir, 1.0f, _WaterZoomedInZoomedOutFactor, JOMINIWATER_GlobalTime, 1.0f, ML_CFG_WATER_DEPTH_OPTICS, ML_CFG_WATER_MICRO_GLINT, Water._Color.rgb );\n"
                "\t\t\t\t\tWater._Color.rgb = MaliangCoreToneGuard( Water._Color.rgb, ML_CFG_TONEGUARD_KNEE + 0.22f, ML_CFG_TONEGUARD_CEIL + 0.35f, ML_CFG_VANILLA_TONEGUARD );"
            ),
            "eu5::river::enhance",
        ),
        "eu5::river",
    )


# ---------------- Cross-Engine Patch Registry ----------------

ENGINE_PATCHES: dict[str, dict[str, tuple[str, tuple[tuple[str, str, Callable[[str], str]], ...]]]] = {
    "ck3": {
        "B1": (
            "Portrait & Royal Court PBR (portrait.shader, court_scene.shader)",
            (
                ("jomini/gfx/FX/jomini/portrait.shader", "gfx/FX/jomini/portrait.shader", patch_ck3_portrait),
                ("game/gfx/FX/court_scene.shader", "gfx/FX/court_scene.shader", patch_ck3_court),
            ),
        ),
        "B2": (
            "Map Fast-PBR ~50% ALU cut (pdxmesh.shader)",
            (("game/gfx/FX/pdxmesh.shader", "gfx/FX/pdxmesh.shader", patch_ck3_pdxmesh),),
        ),
        "B3": (
            "Water & River Beer-Lambert Optics (pdxwater.shader, river_surface.shader)",
            (
                ("game/gfx/FX/pdxwater.shader", "gfx/FX/pdxwater.shader", patch_ck3_water),
                ("game/gfx/FX/river_surface.shader", "gfx/FX/river_surface.shader", patch_ck3_river),
            ),
        ),
        "B4": (
            "Chromatic Portrait & HDR Bloom (gui_portrait.shader, downsample.shader)",
            (
                ("jomini/gfx/FX/jomini/gui_portrait.shader", "gfx/FX/jomini/gui_portrait.shader", patch_gui_portrait),
                ("jomini/gfx/FX/jomini/downsample.shader", "gfx/FX/jomini/downsample.shader", patch_downsample),
            ),
        ),
        "B5": (
            "3D-Only Global Color Grading (jomini/restorescene.shader, zero 2D UI impact)",
            (("jomini/gfx/FX/jomini/restorescene.shader", "gfx/FX/jomini/restorescene.shader", patch_restorescene),),
        ),
    },
    "vic3": {
        "B1": (
            "Portrait PBR (jomini/portrait.shader)",
            (("jomini/gfx/FX/jomini/portrait.shader", "gfx/FX/jomini/portrait.shader", patch_vic3_portrait),),
        ),
        "B3": (
            "Water & River Beer-Lambert Optics (pdxwater.shader, river_surface.shader)",
            (
                ("game/gfx/FX/pdxwater.shader", "gfx/FX/pdxwater.shader", patch_vic3_water),
                ("game/gfx/FX/river_surface.shader", "gfx/FX/river_surface.shader", patch_vic3_river),
            ),
        ),
        "B4": (
            "Chromatic Portrait & HDR Bloom (gui_portrait.shader, downsample.shader)",
            (
                ("jomini/gfx/FX/jomini/gui_portrait.shader", "gfx/FX/jomini/gui_portrait.shader", patch_gui_portrait),
                ("jomini/gfx/FX/jomini/downsample.shader", "gfx/FX/jomini/downsample.shader", patch_downsample),
            ),
        ),
        "B5": (
            "3D-Only Global Color Grading (jomini/restorescene.shader, zero 2D UI impact)",
            (("jomini/gfx/FX/jomini/restorescene.shader", "gfx/FX/jomini/restorescene.shader", patch_restorescene),),
        ),
    },
    "eu5": {
        "B1": (
            "Portrait PBR + CoA (loading_screen/gfx/FX/jomini/portrait.shader)",
            (("jomini/loading_screen/gfx/FX/jomini/portrait.shader", "loading_screen/gfx/FX/jomini/portrait.shader", patch_eu5_portrait),),
        ),
        "B3": (
            "Water & River Optics (main_menu/gfx/FX/pdxwater.shader, river_surface.shader)",
            (
                ("game/main_menu/gfx/FX/pdxwater.shader", "main_menu/gfx/FX/pdxwater.shader", patch_eu5_water),
                ("game/main_menu/gfx/FX/river_surface.shader", "main_menu/gfx/FX/river_surface.shader", patch_eu5_river),
            ),
        ),
        "B4": (
            "Chromatic Portrait & HDR Bloom (loading_screen/gfx/FX/jomini/{gui_portrait,downsample}.shader)",
            (
                ("jomini/loading_screen/gfx/FX/jomini/gui_portrait.shader", "loading_screen/gfx/FX/jomini/gui_portrait.shader", patch_gui_portrait),
                ("jomini/loading_screen/gfx/FX/jomini/downsample.shader", "loading_screen/gfx/FX/jomini/downsample.shader", patch_downsample),
            ),
        ),
        "B5": (
            "3D-Only Global Color Grading (loading_screen/gfx/FX/jomini/restorescene.shader, zero 2D UI impact)",
            (("jomini/loading_screen/gfx/FX/jomini/restorescene.shader", "loading_screen/gfx/FX/jomini/restorescene.shader", patch_restorescene),),
        ),
    },
}


def find_game_dir(engine: str, explicit: str | None = None) -> Path:
    if explicit:
        p = Path(explicit).resolve()
        if p.exists():
            return p
        raise SystemExit(f"Error: --game-dir not found: {p}")

    folder = GAME_FOLDERS[engine]
    steam_roots: list[Path] = []
    if os.name == "nt":
        try:
            import winreg
            for hive, subkey, val_name in (
                (winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam", "SteamPath"),
                (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath"),
                (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Valve\Steam", "InstallPath"),
            ):
                try:
                    with winreg.OpenKey(hive, subkey) as k:
                        sp, _ = winreg.QueryValueEx(k, val_name)
                        if sp:
                            steam_roots.append(Path(sp))
                except OSError:
                    pass
        except ImportError:
            pass
        for base in (Path(r"C:\Program Files (x86)\Steam"), Path(r"C:\Program Files\Steam")):
            steam_roots.append(base)
        for drv in "CDEFGH":
            steam_roots.extend((Path(f"{drv}:\\SteamLibrary"), Path(f"{drv}:\\Steam")))
    else:
        home = Path.home()
        steam_roots.extend((
            home / ".local/share/Steam",
            home / ".steam/steam",
            home / "Library/Application Support/Steam",
        ))

    extra_libs: list[Path] = []
    for sr in list(steam_roots):
        vdf = sr / "steamapps" / "libraryfolders.vdf"
        if vdf.exists():
            for m in re.finditer(r'"path"\s+"([^"]+)"', vdf.read_text(encoding="utf-8", errors="ignore")):
                extra_libs.append(Path(m.group(1).replace("\\\\", "\\")))
    for lib in dict.fromkeys(steam_roots + extra_libs):
        cand = lib / "steamapps" / "common" / folder
        if cand.exists():
            return cand
    raise SystemExit(f"Error: could not auto-detect '{folder}'. Pass --game-dir \"path/to/{folder}\".")


def parse_modules(engine: str, spec: str) -> list[str]:
    avail = ENGINE_PATCHES[engine]
    selected: list[str] = []
    for part in spec.split(","):
        tok = part.strip().upper()
        if not tok:
            continue
        if tok == "ALL":
            selected.extend(avail.keys())
        elif tok == "B1-B3":
            selected.extend(k for k in ("B1", "B2", "B3") if k in avail)
        elif tok in avail:
            selected.append(tok)
        else:
            valid = ", ".join(list(avail.keys()) + ["all"])
            raise SystemExit(f"Error: module '{part}' not available for {engine.upper()}. Valid: {valid}")
    return list(dict.fromkeys(selected))


def build_patches(engine: str, modules: list[str], game_dir: Path) -> list[tuple[str, str, str]]:
    results: list[tuple[str, str, str]] = []
    avail = ENGINE_PATCHES[engine]
    for key in modules:
        _, files = avail[key]
        for src_rel, dst_rel, fn in files:
            src = game_dir / src_rel
            if not src.exists():
                raise SystemExit(f"Error: vanilla shader not found: {src}")
            patched = fn(src.read_text(encoding="utf-8", errors="replace"))
            if "//" in patched or "/*" in patched:
                raise SystemExit(f"Error: generated {dst_rel} still contains comments")
            results.append((key, dst_rel, patched))
    return results
