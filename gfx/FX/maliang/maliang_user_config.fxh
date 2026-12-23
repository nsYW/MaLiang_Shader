Code
[[
	#define ML_CFG_VANILLA_MAP_FAST_PBR 1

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
	#ifdef ML_OV_GLOBAL_TURBULENCE
		static const float ML_CFG_GLOBAL_TURBULENCE     = ML_OV_GLOBAL_TURBULENCE;
	#else
		static const float ML_CFG_GLOBAL_TURBULENCE     = 1.00f;
	#endif
	#ifdef ML_OV_GLOBAL_VORTEX
		static const float ML_CFG_GLOBAL_VORTEX         = ML_OV_GLOBAL_VORTEX;
	#else
		static const float ML_CFG_GLOBAL_VORTEX         = 1.00f;
	#endif
	#ifdef ML_OV_GLOBAL_SPIN
		static const float ML_CFG_GLOBAL_SPIN           = ML_OV_GLOBAL_SPIN;
	#else
		static const float ML_CFG_GLOBAL_SPIN           = 1.00f;
	#endif
	#ifdef ML_OV_GLOBAL_GLOW
		static const float ML_CFG_GLOBAL_GLOW           = ML_OV_GLOBAL_GLOW;
	#else
		static const float ML_CFG_GLOBAL_GLOW           = 1.00f;
	#endif
	#ifdef ML_OV_FACE_AVOID_STRENGTH
		static const float ML_CFG_FACE_AVOID_STRENGTH   = ML_OV_FACE_AVOID_STRENGTH;
	#else
		static const float ML_CFG_FACE_AVOID_STRENGTH   = 0.68f;
	#endif
	#ifdef ML_OV_SDF_SOFTNESS
		static const float ML_CFG_SDF_SOFTNESS          = ML_OV_SDF_SOFTNESS;
	#else
		static const float ML_CFG_SDF_SOFTNESS          = 0.85f;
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
	#ifdef ML_OV_VOLUME_HG_G
		static const float ML_CFG_VOLUME_HG_G           = ML_OV_VOLUME_HG_G;
	#else
		static const float ML_CFG_VOLUME_HG_G           = 0.62f;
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
		static const float ML_CFG_TONEGUARD_KNEE        = 0.72f;
	#endif
	#ifdef ML_OV_TONEGUARD_CEIL
		static const float ML_CFG_TONEGUARD_CEIL        = ML_OV_TONEGUARD_CEIL;
	#else
		static const float ML_CFG_TONEGUARD_CEIL        = 1.35f;
	#endif
	#ifdef ML_OV_VANILLA_PORTRAIT
		static const float ML_CFG_VANILLA_PORTRAIT      = ML_OV_VANILLA_PORTRAIT;
	#else
		static const float ML_CFG_VANILLA_PORTRAIT      = 1.00f;
	#endif
	#ifdef ML_OV_VANILLA_HAIR_FIX
		static const float ML_CFG_VANILLA_HAIR_FIX      = ML_OV_VANILLA_HAIR_FIX;
	#else
		static const float ML_CFG_VANILLA_HAIR_FIX      = 1.00f;
	#endif
	#ifdef ML_OV_VANILLA_CLOTH_PBR
		static const float ML_CFG_VANILLA_CLOTH_PBR     = ML_OV_VANILLA_CLOTH_PBR;
	#else
		static const float ML_CFG_VANILLA_CLOTH_PBR     = 1.00f;
	#endif
	#ifdef ML_OV_VANILLA_TONEGUARD
		static const float ML_CFG_VANILLA_TONEGUARD     = ML_OV_VANILLA_TONEGUARD;
	#else
		static const float ML_CFG_VANILLA_TONEGUARD     = 1.00f;
	#endif
	#ifdef ML_OV_COURT_AMBIENT_LIFT
		static const float ML_CFG_COURT_AMBIENT_LIFT    = ML_OV_COURT_AMBIENT_LIFT;
	#else
		static const float ML_CFG_COURT_AMBIENT_LIFT    = 1.00f;
	#endif
	#ifdef ML_OV_GRADE_STRENGTH
		static const float ML_CFG_GRADE_STRENGTH        = ML_OV_GRADE_STRENGTH;
	#else
		static const float ML_CFG_GRADE_STRENGTH        = 1.00f;
	#endif
	#ifdef ML_OV_GRADE_EXPOSURE
		static const float ML_CFG_GRADE_EXPOSURE        = ML_OV_GRADE_EXPOSURE;
	#else
		static const float ML_CFG_GRADE_EXPOSURE        = 0.00f;
	#endif
	#ifdef ML_OV_GRADE_CONTRAST
		static const float ML_CFG_GRADE_CONTRAST        = ML_OV_GRADE_CONTRAST;
	#else
		static const float ML_CFG_GRADE_CONTRAST        = 1.00f;
	#endif
	#ifdef ML_OV_GRADE_SHADOW_LIFT
		static const float ML_CFG_GRADE_SHADOW_LIFT     = ML_OV_GRADE_SHADOW_LIFT;
	#else
		static const float ML_CFG_GRADE_SHADOW_LIFT     = 0.00f;
	#endif
	#ifdef ML_OV_GRADE_HIGHLIGHT_ROLL
		static const float ML_CFG_GRADE_HIGHLIGHT_ROLL  = ML_OV_GRADE_HIGHLIGHT_ROLL;
	#else
		static const float ML_CFG_GRADE_HIGHLIGHT_ROLL  = 0.00f;
	#endif
	#ifdef ML_OV_GRADE_SATURATION
		static const float ML_CFG_GRADE_SATURATION      = ML_OV_GRADE_SATURATION;
	#else
		static const float ML_CFG_GRADE_SATURATION      = 1.00f;
	#endif
	#ifdef ML_OV_GRADE_VIBRANCE
		static const float ML_CFG_GRADE_VIBRANCE        = ML_OV_GRADE_VIBRANCE;
	#else
		static const float ML_CFG_GRADE_VIBRANCE        = 0.00f;
	#endif
	#ifdef ML_OV_GRADE_TEMPERATURE
		static const float ML_CFG_GRADE_TEMPERATURE     = ML_OV_GRADE_TEMPERATURE;
	#else
		static const float ML_CFG_GRADE_TEMPERATURE     = 0.00f;
	#endif
	#ifdef ML_OV_GRADE_TINT
		static const float ML_CFG_GRADE_TINT            = ML_OV_GRADE_TINT;
	#else
		static const float ML_CFG_GRADE_TINT            = 0.00f;
	#endif
	#ifdef ML_OV_GRADE_SPLIT_TONE
		static const float ML_CFG_GRADE_SPLIT_TONE      = ML_OV_GRADE_SPLIT_TONE;
	#else
		static const float ML_CFG_GRADE_SPLIT_TONE      = 0.00f;
	#endif
	#ifdef ML_OV_GRADE_VIGNETTE
		static const float ML_CFG_GRADE_VIGNETTE        = ML_OV_GRADE_VIGNETTE;
	#else
		static const float ML_CFG_GRADE_VIGNETTE        = 0.00f;
	#endif
	#ifdef ML_OV_GRADE_AGX
		static const float ML_CFG_GRADE_AGX             = ML_OV_GRADE_AGX;
	#else
		static const float ML_CFG_GRADE_AGX             = 0.00f;
	#endif
	#ifdef ML_OV_WATER_DEPTH_OPTICS
		static const float ML_CFG_WATER_DEPTH_OPTICS    = ML_OV_WATER_DEPTH_OPTICS;
	#else
		static const float ML_CFG_WATER_DEPTH_OPTICS    = 1.00f;
	#endif
	#ifdef ML_OV_WATER_MICRO_GLINT
		static const float ML_CFG_WATER_MICRO_GLINT     = ML_OV_WATER_MICRO_GLINT;
	#else
		static const float ML_CFG_WATER_MICRO_GLINT     = 1.00f;
	#endif
	#ifdef ML_OV_WATER_CAUSTICS
		static const float ML_CFG_WATER_CAUSTICS        = ML_OV_WATER_CAUSTICS;
	#else
		static const float ML_CFG_WATER_CAUSTICS        = 0.85f;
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
	#ifdef ML_OV_VORTEX_SHAPE_MODE
		static const int   ML_CFG_VORTEX_SHAPE_MODE     = ML_OV_VORTEX_SHAPE_MODE;
	#else
		static const int   ML_CFG_VORTEX_SHAPE_MODE     = 0;
	#endif
	#ifdef ML_OV_VORTEX_STRETCH
		static const float ML_CFG_VORTEX_STRETCH        = ML_OV_VORTEX_STRETCH;
	#else
		static const float ML_CFG_VORTEX_STRETCH        = 0.22f;
	#endif
	#ifdef ML_OV_VORTEX_STAR_SHARPNESS
		static const float ML_CFG_VORTEX_STAR_SHARPNESS = ML_OV_VORTEX_STAR_SHARPNESS;
	#else
		static const float ML_CFG_VORTEX_STAR_SHARPNESS = 0.65f;
	#endif
	#ifdef ML_OV_VORTEX_PUFF_SOFTNESS
		static const float ML_CFG_VORTEX_PUFF_SOFTNESS  = ML_OV_VORTEX_PUFF_SOFTNESS;
	#else
		static const float ML_CFG_VORTEX_PUFF_SOFTNESS  = 0.72f;
	#endif
	#ifdef ML_OV_VORTEX_GALAXY_SPEED
		static const float ML_CFG_VORTEX_GALAXY_SPEED   = ML_OV_VORTEX_GALAXY_SPEED;
	#else
		static const float ML_CFG_VORTEX_GALAXY_SPEED   = 0.26f;
	#endif
	#ifdef ML_OV_VORTEX_TORNADO_SPEED
		static const float ML_CFG_VORTEX_TORNADO_SPEED  = ML_OV_VORTEX_TORNADO_SPEED;
	#else
		static const float ML_CFG_VORTEX_TORNADO_SPEED  = 0.30f;
	#endif
	#ifdef ML_OV_VORTEX_CONVERGE_SPEED
		static const float ML_CFG_VORTEX_CONVERGE_SPEED = ML_OV_VORTEX_CONVERGE_SPEED;
	#else
		static const float ML_CFG_VORTEX_CONVERGE_SPEED = 0.36f;
	#endif
	#ifdef ML_OV_VORTEX_SWIRL_TWIST
		static const float ML_CFG_VORTEX_SWIRL_TWIST    = ML_OV_VORTEX_SWIRL_TWIST;
	#else
		static const float ML_CFG_VORTEX_SWIRL_TWIST    = 3.35f;
	#endif
	#ifdef ML_OV_VORTEX_KEPLER_SHEAR
		static const float ML_CFG_VORTEX_KEPLER_SHEAR   = ML_OV_VORTEX_KEPLER_SHEAR;
	#else
		static const float ML_CFG_VORTEX_KEPLER_SHEAR   = 2.65f;
	#endif
	#ifdef ML_OV_VORTEX_FUNNEL_DEPTH
		static const float ML_CFG_VORTEX_FUNNEL_DEPTH   = ML_OV_VORTEX_FUNNEL_DEPTH;
	#else
		static const float ML_CFG_VORTEX_FUNNEL_DEPTH   = 18.0f;
	#endif
	#ifdef ML_OV_VORTEX_SIZE_START
		static const float ML_CFG_VORTEX_SIZE_START     = ML_OV_VORTEX_SIZE_START;
	#else
		static const float ML_CFG_VORTEX_SIZE_START     = 0.48f;
	#endif
	#ifdef ML_OV_VORTEX_SIZE_PEAK
		static const float ML_CFG_VORTEX_SIZE_PEAK      = ML_OV_VORTEX_SIZE_PEAK;
	#else
		static const float ML_CFG_VORTEX_SIZE_PEAK      = 1.28f;
	#endif
	#ifdef ML_OV_VORTEX_SIZE_END
		static const float ML_CFG_VORTEX_SIZE_END       = ML_OV_VORTEX_SIZE_END;
	#else
		static const float ML_CFG_VORTEX_SIZE_END       = 0.40f;
	#endif
	#ifdef ML_OV_VORTEX_BREATHE_AMP
		static const float ML_CFG_VORTEX_BREATHE_AMP    = ML_OV_VORTEX_BREATHE_AMP;
	#else
		static const float ML_CFG_VORTEX_BREATHE_AMP    = 0.18f;
	#endif
	#ifdef ML_OV_VORTEX_SPIN_SPEED
		static const float ML_CFG_VORTEX_SPIN_SPEED     = ML_OV_VORTEX_SPIN_SPEED;
	#else
		static const float ML_CFG_VORTEX_SPIN_SPEED     = 1.45f;
	#endif
	#ifdef ML_OV_VORTEX_FADE_IN
		static const float ML_CFG_VORTEX_FADE_IN        = ML_OV_VORTEX_FADE_IN;
	#else
		static const float ML_CFG_VORTEX_FADE_IN        = 0.18f;
	#endif
	#ifdef ML_OV_VORTEX_FADE_OUT
		static const float ML_CFG_VORTEX_FADE_OUT       = ML_OV_VORTEX_FADE_OUT;
	#else
		static const float ML_CFG_VORTEX_FADE_OUT       = 0.66f;
	#endif
	#ifdef ML_OV_VORTEX_ALPHA
		static const float ML_CFG_VORTEX_ALPHA          = ML_OV_VORTEX_ALPHA;
	#else
		static const float ML_CFG_VORTEX_ALPHA          = 0.84f;
	#endif
	#ifdef ML_OV_VORTEX_TURB_AMP
		static const float ML_CFG_VORTEX_TURB_AMP       = ML_OV_VORTEX_TURB_AMP;
	#else
		static const float ML_CFG_VORTEX_TURB_AMP       = 5.20f;
	#endif
	#ifdef ML_OV_VORTEX_TURB_FREQ
		static const float ML_CFG_VORTEX_TURB_FREQ      = ML_OV_VORTEX_TURB_FREQ;
	#else
		static const float ML_CFG_VORTEX_TURB_FREQ      = 0.42f;
	#endif
	#ifdef ML_OV_VORTEX_BUOYANCY
		static const float ML_CFG_VORTEX_BUOYANCY       = ML_OV_VORTEX_BUOYANCY;
	#else
		static const float ML_CFG_VORTEX_BUOYANCY       = 1.00f;
	#endif
	#ifdef ML_OV_VORTEX_RADIAL_PULL
		static const float ML_CFG_VORTEX_RADIAL_PULL    = ML_OV_VORTEX_RADIAL_PULL;
	#else
		static const float ML_CFG_VORTEX_RADIAL_PULL    = 1.00f;
	#endif
	#ifdef ML_OV_VORTEX_DRAG
		static const float ML_CFG_VORTEX_DRAG           = ML_OV_VORTEX_DRAG;
	#else
		static const float ML_CFG_VORTEX_DRAG           = 0.18f;
	#endif
	#ifdef ML_OV_TURB_FLOW_RATE
		static const float ML_CFG_TURB_FLOW_RATE        = ML_OV_TURB_FLOW_RATE;
	#else
		static const float ML_CFG_TURB_FLOW_RATE        = 0.26f;
	#endif
	#ifdef ML_OV_TURB_CURL_WARP
		static const float ML_CFG_TURB_CURL_WARP        = ML_OV_TURB_CURL_WARP;
	#else
		static const float ML_CFG_TURB_CURL_WARP        = 0.22f;
	#endif
	#ifdef ML_OV_TURB_SPIRAL_ARMS
		static const float ML_CFG_TURB_SPIRAL_ARMS      = ML_OV_TURB_SPIRAL_ARMS;
	#else
		static const float ML_CFG_TURB_SPIRAL_ARMS      = 3.00f;
	#endif
	#ifdef ML_OV_TURB_OPACITY
		static const float ML_CFG_TURB_OPACITY          = ML_OV_TURB_OPACITY;
	#else
		static const float ML_CFG_TURB_OPACITY          = 0.84f;
	#endif
	#ifdef ML_OV_TURB_CONTRAST
		static const float ML_CFG_TURB_CONTRAST         = ML_OV_TURB_CONTRAST;
	#else
		static const float ML_CFG_TURB_CONTRAST         = 1.00f;
	#endif
	#ifdef ML_OV_MIST_SPEED
		static const float ML_CFG_MIST_SPEED            = ML_OV_MIST_SPEED;
	#else
		static const float ML_CFG_MIST_SPEED            = 1.00f;
	#endif
	#ifdef ML_OV_MIST_SCALE
		static const float ML_CFG_MIST_SCALE            = ML_OV_MIST_SCALE;
	#else
		static const float ML_CFG_MIST_SCALE            = 1.00f;
	#endif
	#ifdef ML_OV_MIST_OPACITY
		static const float ML_CFG_MIST_OPACITY          = ML_OV_MIST_OPACITY;
	#else
		static const float ML_CFG_MIST_OPACITY          = 0.58f;
	#endif
	#ifdef ML_OV_MIST_TURB
		static const float ML_CFG_MIST_TURB             = ML_OV_MIST_TURB;
	#else
		static const float ML_CFG_MIST_TURB             = 1.00f;
	#endif
	#ifdef ML_OV_SPARK_SPEED
		static const float ML_CFG_SPARK_SPEED           = ML_OV_SPARK_SPEED;
	#else
		static const float ML_CFG_SPARK_SPEED           = 1.00f;
	#endif
	#ifdef ML_OV_SPARK_SCALE
		static const float ML_CFG_SPARK_SCALE           = ML_OV_SPARK_SCALE;
	#else
		static const float ML_CFG_SPARK_SCALE           = 1.00f;
	#endif
	#ifdef ML_OV_SPARK_OPACITY
		static const float ML_CFG_SPARK_OPACITY         = ML_OV_SPARK_OPACITY;
	#else
		static const float ML_CFG_SPARK_OPACITY         = 0.94f;
	#endif
	#ifdef ML_OV_COMET_SPEED
		static const float ML_CFG_COMET_SPEED           = ML_OV_COMET_SPEED;
	#else
		static const float ML_CFG_COMET_SPEED           = 1.00f;
	#endif
	#ifdef ML_OV_COMET_TAIL_STRETCH
		static const float ML_CFG_COMET_TAIL_STRETCH    = ML_OV_COMET_TAIL_STRETCH;
	#else
		static const float ML_CFG_COMET_TAIL_STRETCH    = 0.72f;
	#endif
	#ifdef ML_OV_FLAME_SPEED
		static const float ML_CFG_FLAME_SPEED           = ML_OV_FLAME_SPEED;
	#else
		static const float ML_CFG_FLAME_SPEED           = 1.00f;
	#endif
	#ifdef ML_OV_FLAME_INTENSITY
		static const float ML_CFG_FLAME_INTENSITY       = ML_OV_FLAME_INTENSITY;
	#else
		static const float ML_CFG_FLAME_INTENSITY       = 1.00f;
	#endif
	#ifdef ML_OV_BLOOM_STRENGTH
		static const float ML_CFG_BLOOM_STRENGTH        = ML_OV_BLOOM_STRENGTH;
	#else
		static const float ML_CFG_BLOOM_STRENGTH        = 0.58f;
	#endif
	#ifdef ML_OV_BLOOM_THRESHOLD
		static const float ML_CFG_BLOOM_THRESHOLD       = ML_OV_BLOOM_THRESHOLD;
	#else
		static const float ML_CFG_BLOOM_THRESHOLD       = 0.88f;
	#endif
	#ifdef ML_OV_BLOOM_SATURATION
		static const float ML_CFG_BLOOM_SATURATION      = ML_OV_BLOOM_SATURATION;
	#else
		static const float ML_CFG_BLOOM_SATURATION      = 1.42f;
	#endif
	#ifdef ML_OV_BLOOM_CHROMA_GATE
		static const float ML_CFG_BLOOM_CHROMA_GATE     = ML_OV_BLOOM_CHROMA_GATE;
	#else
		static const float ML_CFG_BLOOM_CHROMA_GATE     = 0.86f;
	#endif
	#ifdef ML_OV_BLOOM_RADIUS
		static const float ML_CFG_BLOOM_RADIUS          = ML_OV_BLOOM_RADIUS;
	#else
		static const float ML_CFG_BLOOM_RADIUS          = 1.00f;
	#endif
	#ifdef ML_OV_BLOOM_ANAMORPHIC
		static const float ML_CFG_BLOOM_ANAMORPHIC      = ML_OV_BLOOM_ANAMORPHIC;
	#else
		static const float ML_CFG_BLOOM_ANAMORPHIC      = 0.12f;
	#endif
	#ifdef ML_OV_PLEXUS_LINE_DIST
		static const float ML_CFG_PLEXUS_LINE_DIST      = ML_OV_PLEXUS_LINE_DIST;
	#else
		static const float ML_CFG_PLEXUS_LINE_DIST      = 34.0f;
	#endif
	#ifdef ML_OV_PLEXUS_FACET_DIST
		static const float ML_CFG_PLEXUS_FACET_DIST     = ML_OV_PLEXUS_FACET_DIST;
	#else
		static const float ML_CFG_PLEXUS_FACET_DIST     = 31.5f;
	#endif
	#ifdef ML_OV_PLEXUS_LINE_WIDTH
		static const float ML_CFG_PLEXUS_LINE_WIDTH     = ML_OV_PLEXUS_LINE_WIDTH;
	#else
		static const float ML_CFG_PLEXUS_LINE_WIDTH     = 0.52f;
	#endif
	#ifdef ML_OV_PLEXUS_FACET_ALPHA
		static const float ML_CFG_PLEXUS_FACET_ALPHA    = ML_OV_PLEXUS_FACET_ALPHA;
	#else
		static const float ML_CFG_PLEXUS_FACET_ALPHA    = 0.34f;
	#endif
	#ifdef ML_OV_PHYS_WIND_X
		static const float ML_CFG_PHYS_WIND_X           = ML_OV_PHYS_WIND_X;
	#else
		static const float ML_CFG_PHYS_WIND_X           = 6.00f;
	#endif
	#ifdef ML_OV_PHYS_WIND_Y
		static const float ML_CFG_PHYS_WIND_Y           = ML_OV_PHYS_WIND_Y;
	#else
		static const float ML_CFG_PHYS_WIND_Y           = 0.00f;
	#endif
	#ifdef ML_OV_PHYS_GRAVITY
		static const float ML_CFG_PHYS_GRAVITY          = ML_OV_PHYS_GRAVITY;
	#else
		static const float ML_CFG_PHYS_GRAVITY          = 52.0f;
	#endif
	#ifdef ML_OV_PHYS_ATTRACTOR
		static const float ML_CFG_PHYS_ATTRACTOR        = ML_OV_PHYS_ATTRACTOR;
	#else
		static const float ML_CFG_PHYS_ATTRACTOR        = 0.35f;
	#endif
	#ifdef ML_OV_PHYS_BOUNCE_ENABLE
		static const float ML_CFG_PHYS_BOUNCE_ENABLE    = ML_OV_PHYS_BOUNCE_ENABLE;
	#else
		static const float ML_CFG_PHYS_BOUNCE_ENABLE    = 1.00f;
	#endif
	#ifdef ML_OV_PHYS_RESTITUTION
		static const float ML_CFG_PHYS_RESTITUTION      = ML_OV_PHYS_RESTITUTION;
	#else
		static const float ML_CFG_PHYS_RESTITUTION      = 0.68f;
	#endif
	#ifdef ML_OV_PHYS_TURB_AMP
		static const float ML_CFG_PHYS_TURB_AMP         = ML_OV_PHYS_TURB_AMP;
	#else
		static const float ML_CFG_PHYS_TURB_AMP         = 12.5f;
	#endif
	#ifdef ML_OV_PHYS_ERRATIC
		static const float ML_CFG_PHYS_ERRATIC          = ML_OV_PHYS_ERRATIC;
	#else
		static const float ML_CFG_PHYS_ERRATIC          = 0.72f;
	#endif
	#ifdef ML_OV_AUX_BURST_SCALE
		static const float ML_CFG_AUX_BURST_SCALE       = ML_OV_AUX_BURST_SCALE;
	#else
		static const float ML_CFG_AUX_BURST_SCALE       = 1.00f;
	#endif
	#ifdef ML_OV_TRAIL_LENGTH
		static const float ML_CFG_TRAIL_LENGTH          = ML_OV_TRAIL_LENGTH;
	#else
		static const float ML_CFG_TRAIL_LENGTH          = 0.24f;
	#endif
	#ifdef ML_OV_COLOR_LIFE_SHIFT
		static const float ML_CFG_COLOR_LIFE_SHIFT      = ML_OV_COLOR_LIFE_SHIFT;
	#else
		static const float ML_CFG_COLOR_LIFE_SHIFT      = 1.00f;
	#endif
	#ifdef ML_OV_FORM_DISPLACE
		static const float ML_CFG_FORM_DISPLACE         = ML_OV_FORM_DISPLACE;
	#else
		static const float ML_CFG_FORM_DISPLACE         = 14.0f;
	#endif
	#ifdef ML_OV_FORM_FLOW_SPD
		static const float ML_CFG_FORM_FLOW_SPD         = ML_OV_FORM_FLOW_SPD;
	#else
		static const float ML_CFG_FORM_FLOW_SPD         = 0.52f;
	#endif
	#ifdef ML_OV_FORM_TWIST
		static const float ML_CFG_FORM_TWIST            = ML_OV_FORM_TWIST;
	#else
		static const float ML_CFG_FORM_TWIST            = 1.15f;
	#endif
	#ifdef ML_OV_FORM_DISPERSE
		static const float ML_CFG_FORM_DISPERSE         = ML_OV_FORM_DISPERSE;
	#else
		static const float ML_CFG_FORM_DISPERSE         = 0.95f;
	#endif
	#ifdef ML_OV_FORM_KALEIDO_FOLDS
		static const float ML_CFG_FORM_KALEIDO_FOLDS    = ML_OV_FORM_KALEIDO_FOLDS;
	#else
		static const float ML_CFG_FORM_KALEIDO_FOLDS    = 8.00f;
	#endif
	#ifdef ML_OV_SHIELD_RADIUS
		static const float ML_CFG_SHIELD_RADIUS         = ML_OV_SHIELD_RADIUS;
	#else
		static const float ML_CFG_SHIELD_RADIUS         = 33.0f;
	#endif
	#ifdef ML_OV_SHIELD_STRENGTH
		static const float ML_CFG_SHIELD_STRENGTH       = ML_OV_SHIELD_STRENGTH;
	#else
		static const float ML_CFG_SHIELD_STRENGTH       = 1.00f;
	#endif
	#ifdef ML_OV_BH_PULL_SPEED
		static const float ML_CFG_BH_PULL_SPEED         = ML_OV_BH_PULL_SPEED;
	#else
		static const float ML_CFG_BH_PULL_SPEED         = 0.34f;
	#endif
	#ifdef ML_OV_BH_TWIST
		static const float ML_CFG_BH_TWIST              = ML_OV_BH_TWIST;
	#else
		static const float ML_CFG_BH_TWIST              = 5.40f;
	#endif
	#ifdef ML_OV_BH_STRETCH
		static const float ML_CFG_BH_STRETCH            = ML_OV_BH_STRETCH;
	#else
		static const float ML_CFG_BH_STRETCH            = 2.40f;
	#endif
	#ifdef ML_OV_PRIMITIVE_MODE
		static const int   ML_CFG_PRIMITIVE_MODE        = ML_OV_PRIMITIVE_MODE;
	#else
		static const int   ML_CFG_PRIMITIVE_MODE        = 0;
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
	#ifdef ML_OV_GETCOLOR_DEPTH
		static const float ML_CFG_GETCOLOR_DEPTH        = ML_OV_GETCOLOR_DEPTH;
	#else
		static const float ML_CFG_GETCOLOR_DEPTH        = 18.0f;
	#endif
	#ifdef ML_OV_GETCOLOR_SCATTER
		static const float ML_CFG_GETCOLOR_SCATTER      = ML_OV_GETCOLOR_SCATTER;
	#else
		static const float ML_CFG_GETCOLOR_SCATTER      = 14.0f;
	#endif
	#ifdef ML_OV_SLICER_SPREAD
		static const float ML_CFG_SLICER_SPREAD         = ML_OV_SLICER_SPREAD;
	#else
		static const float ML_CFG_SLICER_SPREAD         = 8.50f;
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
	#ifdef ML_OV_SABER_INTENSITY
		static const float ML_CFG_SABER_INTENSITY       = ML_OV_SABER_INTENSITY;
	#else
		static const float ML_CFG_SABER_INTENSITY       = 1.35f;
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

	float MaliangEvalSizeCurve( float Life, float SStart, float SPeak, float SEnd )
	{
		float Rise = smoothstep( 0.0f, 0.38f, Life );
		float Fall = smoothstep( 0.38f, 1.0f, Life );
		return lerp( lerp( SStart, SPeak, Rise ), SEnd, Fall );
	}

	float MaliangEvalAlphaCurve( float Life, float FadeIn, float FadeOut )
	{
		float fi = max( FadeIn, 0.02f );
		float fo = min( max( FadeOut, fi + 0.05f ), 0.98f );
		return smoothstep( 0.0f, fi, Life ) * ( 1.0f - smoothstep( fo, 1.0f, Life ) );
	}
]]
