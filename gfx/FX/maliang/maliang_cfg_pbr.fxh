Code
[[
	#ifndef ML_CFG_PBR_INCLUDED
	#define ML_CFG_PBR_INCLUDED 1
	#define MALIANG_API_VERSION 100

	#ifdef ML_OV_GLOBAL_SPEED
		static const float ML_CFG_GLOBAL_SPEED          = ML_OV_GLOBAL_SPEED;
	#else
		static const float ML_CFG_GLOBAL_SPEED          = 1.00f;
	#endif
	#ifdef ML_OV_GLOBAL_SCALE
		static const float ML_CFG_GLOBAL_SCALE          = ML_OV_GLOBAL_SCALE;
	#else
		static const float ML_CFG_GLOBAL_SCALE          = 1.00f;
	#endif
	#ifdef ML_OV_GLOBAL_OPACITY
		static const float ML_CFG_GLOBAL_OPACITY        = ML_OV_GLOBAL_OPACITY;
	#else
		static const float ML_CFG_GLOBAL_OPACITY        = 1.00f;
	#endif
	#ifdef ML_OV_GLOBAL_GLOW
		static const float ML_CFG_GLOBAL_GLOW           = ML_OV_GLOBAL_GLOW;
	#else
		static const float ML_CFG_GLOBAL_GLOW           = 1.00f;
	#endif
	#ifdef ML_OV_BODY_SCALE
		static const float ML_CFG_BODY_SCALE            = ML_OV_BODY_SCALE;
	#else
		static const float ML_CFG_BODY_SCALE            = 1.00f;
	#endif
	#ifdef ML_OV_SILK_SHEEN
		static const float ML_CFG_SILK_SHEEN            = ML_OV_SILK_SHEEN;
	#else
		static const float ML_CFG_SILK_SHEEN            = 1.00f;
	#endif
	#ifdef ML_OV_SILK_GLINT
		static const float ML_CFG_SILK_GLINT            = ML_OV_SILK_GLINT;
	#else
		static const float ML_CFG_SILK_GLINT            = 1.00f;
	#endif
	#ifdef ML_OV_BRONZE_GLINT
		static const float ML_CFG_BRONZE_GLINT          = ML_OV_BRONZE_GLINT;
	#else
		static const float ML_CFG_BRONZE_GLINT          = 1.00f;
	#endif
	#ifdef ML_OV_CLEARCOAT
		static const float ML_CFG_CLEARCOAT             = ML_OV_CLEARCOAT;
	#else
		static const float ML_CFG_CLEARCOAT             = 1.00f;
	#endif
	#ifdef ML_OV_ANISO_IBL
		static const float ML_CFG_ANISO_IBL             = ML_OV_ANISO_IBL;
	#else
		static const float ML_CFG_ANISO_IBL             = 0.72f;
	#endif
	#ifdef ML_OV_NEURAL_BROCADE
		static const float ML_CFG_NEURAL_BROCADE        = ML_OV_NEURAL_BROCADE;
	#else
		static const float ML_CFG_NEURAL_BROCADE        = 0.85f;
	#endif
	#ifdef ML_OV_DIFFUSE_EON
		static const float ML_CFG_DIFFUSE_EON           = ML_OV_DIFFUSE_EON;
	#else
		static const float ML_CFG_DIFFUSE_EON           = 1.00f;
	#endif
	#ifdef ML_OV_POM_DEPTH
		static const float ML_CFG_POM_DEPTH             = ML_OV_POM_DEPTH;
	#else
		static const float ML_CFG_POM_DEPTH             = 0.032f;
	#endif
	#ifdef ML_OV_INK_OUTLINE
		static const float ML_CFG_INK_OUTLINE           = ML_OV_INK_OUTLINE;
	#else
		static const float ML_CFG_INK_OUTLINE           = 0.78f;
	#endif
	#ifdef ML_OV_METAL_EDGE_TINT
		static const float ML_CFG_METAL_EDGE_TINT       = ML_OV_METAL_EDGE_TINT;
	#else
		static const float ML_CFG_METAL_EDGE_TINT       = 0.82f;
	#endif
	#ifdef ML_OV_WETNESS
		static const float ML_CFG_WETNESS               = ML_OV_WETNESS;
	#else
		static const float ML_CFG_WETNESS               = 0.00f;
	#endif
	#ifdef ML_OV_HAIR_TT_SCATTER
		static const float ML_CFG_HAIR_TT_SCATTER       = ML_OV_HAIR_TT_SCATTER;
	#else
		static const float ML_CFG_HAIR_TT_SCATTER       = 0.65f;
	#endif
	#ifdef ML_OV_JADE_SSS
		static const float ML_CFG_JADE_SSS              = ML_OV_JADE_SSS;
	#else
		static const float ML_CFG_JADE_SSS              = 1.00f;
	#endif
	#ifdef ML_OV_JADE_PARALLAX
		static const float ML_CFG_JADE_PARALLAX         = ML_OV_JADE_PARALLAX;
	#else
		static const float ML_CFG_JADE_PARALLAX         = 1.00f;
	#endif
	#ifdef ML_OV_BRONZE_PATINA
		static const float ML_CFG_BRONZE_PATINA         = ML_OV_BRONZE_PATINA;
	#else
		static const float ML_CFG_BRONZE_PATINA         = 1.00f;
	#endif
	#ifdef ML_OV_SCALE_IRID
		static const float ML_CFG_SCALE_IRID            = ML_OV_SCALE_IRID;
	#else
		static const float ML_CFG_SCALE_IRID            = 1.00f;
	#endif
	#ifdef ML_OV_DIFFRACTION_STRENGTH
		static const float ML_CFG_DIFFRACTION_STRENGTH  = ML_OV_DIFFRACTION_STRENGTH;
	#else
		static const float ML_CFG_DIFFRACTION_STRENGTH  = 1.00f;
	#endif
	#ifdef ML_OV_HAIR_SHEEN
		static const float ML_CFG_HAIR_SHEEN            = ML_OV_HAIR_SHEEN;
	#else
		static const float ML_CFG_HAIR_SHEEN            = 1.00f;
	#endif
	#ifdef ML_OV_SKIN_SSS
		static const float ML_CFG_SKIN_SSS              = ML_OV_SKIN_SSS;
	#else
		static const float ML_CFG_SKIN_SSS              = 1.00f;
	#endif
	#ifdef ML_OV_PORCELAIN_SSS
		static const float ML_CFG_PORCELAIN_SSS         = ML_OV_PORCELAIN_SSS;
	#else
		static const float ML_CFG_PORCELAIN_SSS         = 1.00f;
	#endif
	#ifdef ML_OV_SKIN_PORE_SHEEN
		static const float ML_CFG_SKIN_PORE_SHEEN       = ML_OV_SKIN_PORE_SHEEN;
	#else
		static const float ML_CFG_SKIN_PORE_SHEEN       = 1.00f;
	#endif
	#ifdef ML_OV_EYE_OPTICS
		static const float ML_CFG_EYE_OPTICS            = ML_OV_EYE_OPTICS;
	#else
		static const float ML_CFG_EYE_OPTICS            = 1.00f;
	#endif
	#ifdef ML_OV_TONEGUARD_KNEE
		static const float ML_CFG_TONEGUARD_KNEE        = ML_OV_TONEGUARD_KNEE;
	#else
		static const float ML_CFG_TONEGUARD_KNEE        = 3.50f;
	#endif
	#ifdef ML_OV_TONEGUARD_CEIL
		static const float ML_CFG_TONEGUARD_CEIL        = ML_OV_TONEGUARD_CEIL;
	#else
		static const float ML_CFG_TONEGUARD_CEIL        = 10.00f;
	#endif
	#ifdef ML_OV_COURT_AMBIENT_LIFT
		static const float ML_CFG_COURT_AMBIENT_LIFT    = ML_OV_COURT_AMBIENT_LIFT;
	#else
		static const float ML_CFG_COURT_AMBIENT_LIFT    = 1.00f;
	#endif
	#ifdef ML_OV_DYN_WIND_AMP
		static const float ML_CFG_DYN_WIND_AMP          = ML_OV_DYN_WIND_AMP;
	#else
		static const float ML_CFG_DYN_WIND_AMP          = 1.00f;
	#endif
	#ifdef ML_OV_DYN_BEAD_SWAY
		static const float ML_CFG_DYN_BEAD_SWAY         = ML_OV_DYN_BEAD_SWAY;
	#else
		static const float ML_CFG_DYN_BEAD_SWAY         = 1.00f;
	#endif
	#ifdef ML_OV_DISSOLVE_AMOUNT
		static const float ML_CFG_DISSOLVE_AMOUNT       = ML_OV_DISSOLVE_AMOUNT;
	#else
		static const float ML_CFG_DISSOLVE_AMOUNT       = 0.00f;
	#endif
	#ifdef ML_OV_DISSOLVE_EDGE
		static const float ML_CFG_DISSOLVE_EDGE         = ML_OV_DISSOLVE_EDGE;
	#else
		static const float ML_CFG_DISSOLVE_EDGE         = 0.09f;
	#endif
	#ifdef ML_OV_MORPH_MODE
		static const int   ML_CFG_MORPH_MODE            = ML_OV_MORPH_MODE;
	#else
		static const int   ML_CFG_MORPH_MODE            = 0;
	#endif
	#ifdef ML_OV_MORPH_STRENGTH
		static const float ML_CFG_MORPH_STRENGTH        = ML_OV_MORPH_STRENGTH;
	#else
		static const float ML_CFG_MORPH_STRENGTH        = 1.00f;
	#endif
	#ifdef ML_OV_VAT_AMP
		static const float ML_CFG_VAT_AMP               = ML_OV_VAT_AMP;
	#else
		static const float ML_CFG_VAT_AMP               = 12.0f;
	#endif
	#ifdef ML_OV_VAT_FPS
		static const float ML_CFG_VAT_FPS               = ML_OV_VAT_FPS;
	#else
		static const float ML_CFG_VAT_FPS               = 1.00f;
	#endif
	#ifdef ML_OV_SCROLL_PROGRESS
		static const float ML_CFG_SCROLL_PROGRESS       = ML_OV_SCROLL_PROGRESS;
	#else
		static const float ML_CFG_SCROLL_PROGRESS       = 0.68f;
	#endif
	#ifdef ML_OV_SHATTER_PROGRESS
		static const float ML_CFG_SHATTER_PROGRESS      = ML_OV_SHATTER_PROGRESS;
	#else
		static const float ML_CFG_SHATTER_PROGRESS      = 0.55f;
	#endif
	#ifdef ML_OV_SHADOW_TERMINATOR
		static const float ML_CFG_SHADOW_TERMINATOR     = ML_OV_SHADOW_TERMINATOR;
	#else
		static const float ML_CFG_SHADOW_TERMINATOR     = 0.85f;
	#endif
	#ifdef ML_OV_EYE_REFRACT
		static const float ML_CFG_EYE_REFRACT           = ML_OV_EYE_REFRACT;
	#else
		static const float ML_CFG_EYE_REFRACT           = 0.032f;
	#endif
	#ifdef ML_OV_SHARPEN_CAS
		static const float ML_CFG_SHARPEN_CAS           = ML_OV_SHARPEN_CAS;
	#else
		static const float ML_CFG_SHARPEN_CAS           = 0.65f;
	#endif
	#ifdef ML_OV_CRACKLE_SCALE
		static const float ML_CFG_CRACKLE_SCALE         = ML_OV_CRACKLE_SCALE;
	#else
		static const float ML_CFG_CRACKLE_SCALE         = 7.50f;
	#endif
	#ifdef ML_OV_DIFFRACTION_PITCH
		static const float ML_CFG_DIFFRACTION_PITCH     = ML_OV_DIFFRACTION_PITCH;
	#else
		static const float ML_CFG_DIFFRACTION_PITCH     = 1.65f;
	#endif
	#ifdef ML_OV_TOPCOAT_COVERAGE
		static const float ML_CFG_TOPCOAT_COVERAGE      = ML_OV_TOPCOAT_COVERAGE;
	#else
		static const float ML_CFG_TOPCOAT_COVERAGE      = 0.72f;
	#endif
	#ifdef ML_OV_CEL_THRESH
		static const float ML_CFG_CEL_THRESH            = ML_OV_CEL_THRESH;
	#else
		static const float ML_CFG_CEL_THRESH            = 0.48f;
	#endif
	#ifdef ML_OV_LIQUID_FILL
		static const float ML_CFG_LIQUID_FILL           = ML_OV_LIQUID_FILL;
	#else
		static const float ML_CFG_LIQUID_FILL           = 0.42f;
	#endif
	#ifdef ML_OV_GLOBAL_TURBULENCE
		static const float ML_CFG_GLOBAL_TURBULENCE     = ML_OV_GLOBAL_TURBULENCE;
	#else
		static const float ML_CFG_GLOBAL_TURBULENCE     = 1.00f;
	#endif
	#ifdef ML_OV_BEZIER_P1
		static const float ML_CFG_BEZIER_P1             = ML_OV_BEZIER_P1;
	#else
		static const float ML_CFG_BEZIER_P1             = 0.14f;
	#endif
	#ifdef ML_OV_BEZIER_P2
		static const float ML_CFG_BEZIER_P2             = ML_OV_BEZIER_P2;
	#else
		static const float ML_CFG_BEZIER_P2             = 0.92f;
	#endif
	#ifdef ML_OV_DELAY_STEP
		static const float ML_CFG_DELAY_STEP            = ML_OV_DELAY_STEP;
	#else
		static const float ML_CFG_DELAY_STEP            = 0.18f;
	#endif
	#ifdef ML_OV_TWIST_RATE
		static const float ML_CFG_TWIST_RATE            = ML_OV_TWIST_RATE;
	#else
		static const float ML_CFG_TWIST_RATE            = 0.028f;
	#endif
	#ifdef ML_OV_SLICER_SPREAD
		static const float ML_CFG_SLICER_SPREAD         = ML_OV_SLICER_SPREAD;
	#else
		static const float ML_CFG_SLICER_SPREAD         = 8.50f;
	#endif
	#endif
]]
