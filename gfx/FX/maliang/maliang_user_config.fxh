Code
[[
	#define ML_CFG_VANILLA_MAP_FAST_PBR 1

	static const float ML_CFG_GLOBAL_SPEED         = 1.00f;
	static const float ML_CFG_GLOBAL_SCALE         = 1.00f;
	static const float ML_CFG_GLOBAL_OPACITY       = 1.00f;
	static const float ML_CFG_GLOBAL_TURBULENCE    = 1.00f;
	static const float ML_CFG_GLOBAL_VORTEX        = 1.00f;
	static const float ML_CFG_GLOBAL_SPIN          = 1.00f;
	static const float ML_CFG_GLOBAL_GLOW          = 1.00f;
	static const float ML_CFG_FACE_AVOID_STRENGTH  = 0.68f;
	static const float ML_CFG_SDF_SOFTNESS         = 0.85f;

	static const float ML_CFG_SILK_SHEEN           = 1.00f;
	static const float ML_CFG_SILK_GLINT           = 1.00f;
	static const float ML_CFG_JADE_SSS             = 1.00f;
	static const float ML_CFG_JADE_PARALLAX        = 1.00f;
	static const float ML_CFG_BRONZE_PATINA        = 1.00f;
	static const float ML_CFG_SCALE_IRID           = 1.00f;
	static const float ML_CFG_HAIR_SHEEN           = 1.00f;
	static const float ML_CFG_SKIN_SSS             = 1.00f;
	static const float ML_CFG_SKIN_PORE_SHEEN      = 1.00f;
	static const float ML_CFG_EYE_OPTICS           = 1.00f;
	static const float ML_CFG_TONEGUARD_KNEE       = 0.72f;
	static const float ML_CFG_TONEGUARD_CEIL       = 1.35f;

	static const float ML_CFG_VANILLA_PORTRAIT     = 1.00f;
	static const float ML_CFG_VANILLA_HAIR_FIX     = 1.00f;
	static const float ML_CFG_VANILLA_CLOTH_PBR    = 1.00f;
	static const float ML_CFG_VANILLA_TONEGUARD    = 1.00f;
	static const float ML_CFG_WATER_DEPTH_OPTICS   = 1.00f;
	static const float ML_CFG_WATER_MICRO_GLINT    = 1.00f;

	static const float ML_CFG_DYN_WIND_AMP         = 1.00f;
	static const float ML_CFG_DYN_BEAD_SWAY        = 1.00f;

	static const int   ML_CFG_VORTEX_SHAPE_MODE     = 0;
	static const float ML_CFG_VORTEX_STRETCH        = 0.22f;
	static const float ML_CFG_VORTEX_STAR_SHARPNESS = 0.65f;
	static const float ML_CFG_VORTEX_PUFF_SOFTNESS  = 0.72f;

	static const float ML_CFG_VORTEX_GALAXY_SPEED   = 0.26f;
	static const float ML_CFG_VORTEX_TORNADO_SPEED  = 0.30f;
	static const float ML_CFG_VORTEX_CONVERGE_SPEED = 0.36f;
	static const float ML_CFG_VORTEX_SWIRL_TWIST    = 3.35f;
	static const float ML_CFG_VORTEX_KEPLER_SHEAR   = 2.65f;
	static const float ML_CFG_VORTEX_FUNNEL_DEPTH   = 18.0f;

	static const float ML_CFG_VORTEX_SIZE_START     = 0.48f;
	static const float ML_CFG_VORTEX_SIZE_PEAK      = 1.28f;
	static const float ML_CFG_VORTEX_SIZE_END       = 0.40f;
	static const float ML_CFG_VORTEX_BREATHE_AMP    = 0.18f;

	static const float ML_CFG_VORTEX_SPIN_SPEED     = 1.45f;
	static const float ML_CFG_VORTEX_FADE_IN        = 0.18f;
	static const float ML_CFG_VORTEX_FADE_OUT       = 0.66f;
	static const float ML_CFG_VORTEX_ALPHA          = 0.84f;

	static const float ML_CFG_VORTEX_TURB_AMP       = 5.20f;
	static const float ML_CFG_VORTEX_TURB_FREQ      = 0.42f;
	static const float ML_CFG_VORTEX_BUOYANCY       = 1.00f;
	static const float ML_CFG_VORTEX_RADIAL_PULL    = 1.00f;
	static const float ML_CFG_VORTEX_DRAG           = 0.18f;

	static const float ML_CFG_TURB_FLOW_RATE        = 0.26f;
	static const float ML_CFG_TURB_CURL_WARP        = 0.22f;
	static const float ML_CFG_TURB_SPIRAL_ARMS      = 3.00f;
	static const float ML_CFG_TURB_OPACITY          = 0.84f;
	static const float ML_CFG_TURB_CONTRAST         = 1.00f;

	static const float ML_CFG_MIST_SPEED            = 1.00f;
	static const float ML_CFG_MIST_SCALE            = 1.00f;
	static const float ML_CFG_MIST_OPACITY          = 0.58f;
	static const float ML_CFG_MIST_TURB             = 1.00f;

	static const float ML_CFG_SPARK_SPEED           = 1.00f;
	static const float ML_CFG_SPARK_SCALE           = 1.00f;
	static const float ML_CFG_SPARK_OPACITY         = 0.94f;

	static const float ML_CFG_COMET_SPEED           = 1.00f;
	static const float ML_CFG_COMET_TAIL_STRETCH    = 0.72f;

	static const float ML_CFG_FLAME_SPEED           = 1.00f;
	static const float ML_CFG_FLAME_INTENSITY       = 1.00f;

	static const float ML_CFG_BLOOM_STRENGTH        = 0.85f;
	static const float ML_CFG_BLOOM_THRESHOLD       = 0.72f;
	static const float ML_CFG_BLOOM_SATURATION      = 1.85f;
	static const float ML_CFG_BLOOM_CHROMA_GATE     = 0.78f;
	static const float ML_CFG_BLOOM_RADIUS          = 1.00f;
	static const float ML_CFG_BLOOM_ANAMORPHIC      = 0.22f;

	static const float ML_CFG_PLEXUS_LINE_DIST      = 34.0f;
	static const float ML_CFG_PLEXUS_FACET_DIST     = 31.5f;
	static const float ML_CFG_PLEXUS_LINE_WIDTH     = 0.52f;
	static const float ML_CFG_PLEXUS_FACET_ALPHA    = 0.34f;

	static const float ML_CFG_PHYS_WIND_X           = 6.00f;
	static const float ML_CFG_PHYS_WIND_Y           = 0.00f;
	static const float ML_CFG_PHYS_GRAVITY          = 52.0f;
	static const float ML_CFG_PHYS_ATTRACTOR        = 0.35f;
	static const float ML_CFG_PHYS_BOUNCE_ENABLE    = 1.00f;
	static const float ML_CFG_PHYS_RESTITUTION      = 0.68f;
	static const float ML_CFG_PHYS_TURB_AMP         = 12.5f;
	static const float ML_CFG_PHYS_ERRATIC          = 0.72f;

	static const float ML_CFG_AUX_BURST_SCALE       = 1.00f;
	static const float ML_CFG_TRAIL_LENGTH          = 0.24f;
	static const float ML_CFG_COLOR_LIFE_SHIFT      = 1.00f;

	static const float ML_CFG_FORM_DISPLACE         = 14.0f;
	static const float ML_CFG_FORM_FLOW_SPD         = 0.52f;
	static const float ML_CFG_FORM_TWIST            = 1.15f;
	static const float ML_CFG_FORM_DISPERSE         = 0.95f;
	static const float ML_CFG_FORM_KALEIDO_FOLDS    = 8.00f;

	static const float ML_CFG_SHIELD_RADIUS         = 33.0f;
	static const float ML_CFG_SHIELD_STRENGTH       = 1.00f;

	static const float ML_CFG_BH_PULL_SPEED         = 0.34f;
	static const float ML_CFG_BH_TWIST              = 5.40f;
	static const float ML_CFG_BH_STRETCH            = 2.40f;

	static const int   ML_CFG_PRIMITIVE_MODE        = 0;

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
