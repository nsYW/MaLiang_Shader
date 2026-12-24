Includes = {
	"maliang/maliang_cfg_pbr.fxh"
	"maliang/maliang_vanilla_core.fxh"
	"maliang/maliang_platform.fxh"
	"maliang/maliang_states.fxh"
	"maliang/maliang_math.fxh"
	"maliang/maliang_atoms.fxh"
	"maliang/maliang_skinning.fxh"
	"maliang/maliang_dynamics.fxh"
	"maliang/maliang_lighting.fxh"
	"maliang/maliang_materials.fxh"
}

Effect maliang_silk
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silkShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_dyn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_dynShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_jade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_jadeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_jade_dyn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_jade_dynShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_bronze_lacquer
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_bronze_lacquerShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_bronze_lacquer_dyn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_bronze_lacquer_dynShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_mythic_scale
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_MYTHIC_SCALE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_mythic_scaleShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_mythic_scale_dyn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_MYTHIC_SCALE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_mythic_scale_dynShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_MYTHIC_SCALE" "MALIANG_CLOTH_DYN" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_hair
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_HAIR" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_hairShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_feather_fur
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_FEATHER_FUR" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_feather_furShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_court_pbr
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_COURT_PBR" }
}

Effect maliang_court_pbrShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_court_pbr_selection
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_court_selection"
}

Effect maliang_skin
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SKIN" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_skinShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_skin_face
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SKIN" "MALIANG_SKIP_CURVATURE" "ENABLE_TEXTURE_OVERRIDE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_skin_faceShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_eye
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_EYE" "MALIANG_SKIP_CURVATURE" }
}

Effect maliang_eyeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_hair_opaque
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_HAIR" "MALIANG_HAIR_OPAQUE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_hair_opaqueShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_varied
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "VARIATIONS_ENABLED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_variedShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_varied_a2c
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "VARIATIONS_ENABLED" "MALIANG_A2C_SHARPEN" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_varied_a2cShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_coa
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "COA_ENABLED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_coaShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_coa_varied
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "COA_ENABLED" "VARIATIONS_ENABLED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_coa_variedShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_neural_brocade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_NEURAL_BROCADE" "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_neural_brocadeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_gauze
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_IGN_GAUZE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_gauzeShadow
{
	VertexShader = "VS_maliang_shadow_clip"
	PixelShader = "PS_maliang_shadow_clip"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_IGN_GAUZE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_dissolve_burn
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_BURN_DISSOLVE" "MALIANG_DISSOLVE_ANIM" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_dissolve_burnShadow
{
	VertexShader = "VS_maliang_shadow_clip"
	PixelShader = "PS_maliang_shadow_clip"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_BURN_DISSOLVE" "MALIANG_DISSOLVE_ANIM" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_dissolve_jade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_JADE" "MALIANG_BURN_DISSOLVE" "MALIANG_DISSOLVE_ANIM" "MALIANG_DISSOLVE_JADE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_dissolve_jadeShadow
{
	VertexShader = "VS_maliang_shadow_clip"
	PixelShader = "PS_maliang_shadow_clip"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_BURN_DISSOLVE" "MALIANG_DISSOLVE_ANIM" "MALIANG_DISSOLVE_JADE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_gold
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "ML_OV_MORPH_MODE 1" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_goldShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_jade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "ML_OV_MORPH_MODE 2" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_jadeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_terracotta
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "ML_OV_MORPH_MODE 3" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_statue_terracottaShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_frost_body
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "ML_OV_MORPH_MODE 4" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_frost_bodyShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_ember_body
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "ML_OV_MORPH_MODE 5" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_ember_bodyShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_vat_cloth
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_VAT_DEFORM" "MALIANG_VAT_PBR" "MALIANG_SILK" "MALIANG_SKIP_CURVATURE" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_vat_clothShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_VAT_DEFORM" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_relief_pom
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_RELIEF_POM" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_relief_pomShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_court_hex_pbr
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_COURT_PBR" "MALIANG_HEX_TILE" }
}

Effect maliang_court_hex_pbrShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_silk_dqs
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_DQS_SKIN" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_silk_dqsShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_DQS_SKIN" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_ink_outline
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_INK_OUTLINE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_ink_outlineShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_scroll_unroll
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_SCROLL_UNROLL" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_scroll_unrollShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_SCROLL_UNROLL" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_shatter
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_SHATTER_FX" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_shatterShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_SHATTER_FX" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_shatter_reassemble
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_JADE" "MALIANG_SHATTER_FX" "MALIANG_SHATTER_REVERSE" "MALIANG_UV1_EMBED" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_vfx_shatter_reassembleShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_SHATTER_FX" "MALIANG_SHATTER_REVERSE" "MALIANG_UV1_EMBED" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_wet_bronze
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_WET_SURFACE" "ML_OV_WETNESS 0.85f" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_wet_bronzeShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_wet_silk
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_WET_SURFACE" "ML_OV_WETNESS 0.78f" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_wet_silkShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_court_masonry_aa
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_COURT_PBR" "MALIANG_HEX_TILE" "MALIANG_SEAM_AA" }
}

Effect maliang_court_masonry_aaShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_porcelain_ge
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_PORCELAIN_CRACKLE" "MALIANG_BURLEY_SSS" "MALIANG_WEINGARTEN_AA" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_porcelain_geShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_yohen_tenmoku
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_DIFFRACTION" "MALIANG_ANALYTIC_THINFILM" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_yohen_tenmokuShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_lantern_thin
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_THIN_WALLED" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_lantern_thinShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_guofeng_ink
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_GUOFENG_INK" "MALIANG_INK_OUTLINE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_guofeng_inkShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_cel_toon
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_CEL_TOON" "MALIANG_INK_OUTLINE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_cel_toonShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_cel_hair
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_HAIR" "MALIANG_CEL_TOON" "MALIANG_CEL_HAIR" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_cel_hairShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_snow_armor
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_BRONZE_LACQUER" "MALIANG_TOPCOAT_ACCUM" "MALIANG_BODY_AO_SHADOW" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_snow_armorShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_dust_statue
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_COURT_PBR" "MALIANG_TOPCOAT_ACCUM" "MALIANG_TOPCOAT_DUST" }
}

Effect maliang_dust_statueShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_gyroid_jade
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_JADE" "MALIANG_GYROID_CARVE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_gyroid_jadeShadow
{
	VertexShader = "VS_maliang_shadow_clip"
	PixelShader = "PS_maliang_shadow_clip"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_GYROID_CARVE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_woodblock_print
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_HALFTONE" "MALIANG_WOODBLOCK" "MALIANG_INK_OUTLINE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_woodblock_printShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_crisp_heraldry
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_NEAREST_AA" "MALIANG_SHARPEN_CAS" "MALIANG_NORMAL_R_EMISSIVE" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_crisp_heraldryShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_flow_silk
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_SILK" "MALIANG_FLOW_UV" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_flow_silkShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_hex_shield
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_HEX_SHIELD" "MALIANG_SKIP_CURVATURE" }
}

Effect maliang_hex_shieldShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_holo_glitch
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_HOLO_GLITCH" "MALIANG_SKIP_CURVATURE" }
}

Effect maliang_holo_glitchShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" }
}

Effect maliang_page_curl
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_PAGE_CURL" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_page_curlShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_PAGE_CURL" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_barr_banner
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_SILK" "MALIANG_DEFORM_BARR" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_barr_bannerShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_DEFORM_BARR" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_pga_relic
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_JADE" "MALIANG_PGA_SCREW" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_pga_relicShadow
{
	VertexShader = "VS_maliang_shadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "MALIANG_PGA_SCREW" "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_velvet
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_VELVET" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_velvetShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_feather_irid
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	BlendState = "maliang_alpha_to_coverage"
	RasterizerState = "maliang_no_cull"
	Defines = { "MALIANG_FEATHER" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_feather_iridShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_teeth
{
	VertexShader = "VS_maliang_standard"
	PixelShader = "PS_maliang_pbr"
	Defines = { "MALIANG_TEETH" "MALIANG_SKIP_CURVATURE" "PDX_MESH_BLENDSHAPES" }
}

Effect maliang_teethShadow
{
	VertexShader = "VertexPdxMeshStandardShadow"
	PixelShader = "PixelPdxMeshStandardShadow"
	RasterizerState = "maliang_shadow_rs"
	Defines = { "PDXMESH_DISABLE_DITHERED_OPACITY" "PDX_MESH_BLENDSHAPES" }
}
