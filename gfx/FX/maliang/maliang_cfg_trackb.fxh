Code
[[
	#ifndef ML_CFG_TRACKB_INCLUDED
	#define ML_CFG_TRACKB_INCLUDED 1
	#define ML_CFG_VANILLA_MAP_FAST_PBR 1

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
	#endif
]]
