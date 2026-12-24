Includes = {
	"maliang/maliang_cfg_pbr.fxh"
}

Code
[[
	#ifndef ML_CFG_VFX_INCLUDED
	#define ML_CFG_VFX_INCLUDED 1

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
	#ifdef ML_OV_VOLUME_HG_G
		static const float ML_CFG_VOLUME_HG_G           = ML_OV_VOLUME_HG_G;
	#else
		static const float ML_CFG_VOLUME_HG_G           = 0.62f;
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
	#ifdef ML_OV_FLAME_TINT_MIX
		static const float ML_CFG_FLAME_TINT_MIX        = ML_OV_FLAME_TINT_MIX;
	#else
		static const float ML_CFG_FLAME_TINT_MIX        = 0.00f;
	#endif
	#ifdef ML_OV_FLAME_COLOR_A
		static const float3 ML_CFG_FLAME_COLOR_A        = ML_OV_FLAME_COLOR_A;
	#else
		static const float3 ML_CFG_FLAME_COLOR_A        = float3( 1.00f, 0.42f, 0.08f );
	#endif
	#ifdef ML_OV_FLAME_COLOR_B
		static const float3 ML_CFG_FLAME_COLOR_B        = ML_OV_FLAME_COLOR_B;
	#else
		static const float3 ML_CFG_FLAME_COLOR_B        = float3( 1.00f, 0.94f, 0.72f );
	#endif
	#ifdef ML_OV_VOL_CLOUD_TINT
		static const float3 ML_CFG_VOL_CLOUD_TINT       = ML_OV_VOL_CLOUD_TINT;
	#else
		static const float3 ML_CFG_VOL_CLOUD_TINT       = float3( 1.00f, 1.00f, 1.00f );
	#endif
	#ifdef ML_OV_SABER_COLOR
		static const float3 ML_CFG_SABER_COLOR          = ML_OV_SABER_COLOR;
	#else
		static const float3 ML_CFG_SABER_COLOR          = float3( 1.00f, 1.00f, 1.00f );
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
	#ifdef ML_OV_SABER_INTENSITY
		static const float ML_CFG_SABER_INTENSITY       = ML_OV_SABER_INTENSITY;
	#else
		static const float ML_CFG_SABER_INTENSITY       = 1.35f;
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
	#endif
]]
