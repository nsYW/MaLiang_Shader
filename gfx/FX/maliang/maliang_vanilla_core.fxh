Code
[[
	#if defined( PDX_GLSL ) || defined( PDX_OPENGL )
		#ifndef rsqrt
			#define rsqrt inversesqrt
		#endif
		#ifndef ddx_fine
			#define ddx_fine ddx
		#endif
		#ifndef ddy_fine
			#define ddy_fine ddy
		#endif
	#endif
]]

PixelShader =
{
	Code
	[[
		float3 MaliangCoreSafeNorm( float3 V, float3 Fallback )
		{
			float len2 = dot( V, V );
			return ( len2 > 1e-10f ) ? ( V * rsqrt( len2 ) ) : Fallback;
		}

		float MaliangCoreSafePow( float x, float e )
		{
			return pow( max( x, 1e-5f ), e );
		}

		float3 MaliangCoreSrgbToLin( float3 c )
		{
			float3 lo = c / 12.92f;
			float3 hi = pow( max( ( c + vec3( 0.055f ) ) / 1.055f, vec3( 1e-5f ) ), vec3( 2.4f ) );
			return lerp( lo, hi, step( vec3( 0.04045f ), c ) );
		}

		float3 MaliangCoreLinToSrgb( float3 c )
		{
			float3 cl = saturate( c );
			float3 lo = cl * 12.92f;
			float3 hi = 1.055f * pow( max( cl, vec3( 1e-5f ) ), vec3( 0.41666667f ) ) - vec3( 0.055f );
			return lerp( lo, hi, step( vec3( 0.0031308f ), cl ) );
		}

		float3 MaliangCoreToneGuard( float3 RGB, float Knee, float Ceiling, float MixStrength )
		{
			float s = saturate( MixStrength );
			if ( s <= 0.001f )
			{
				return RGB;
			}
			float3 c = clamp( RGB, vec3( 0.0f ), vec3( 65504.0f ) );
			float peak = max( c.r, max( c.g, c.b ) );
			if ( peak <= Knee )
			{
				return c;
			}
			float d = max( Ceiling - Knee, 0.05f );
			float ex = peak - Knee;
			float newPeak = Knee + ( d * ex ) / ( d + ex );
			float3 guarded = c * ( newPeak / max( peak, 1e-5f ) );
			return lerp( c, guarded, s );
		}

		void MaliangCoreSpecAA( float3 NormalWS, float3 NormalTS, inout float Roughness, out float MicroAO )
		{
			float3 dNdx = ddx_fine( NormalWS );
			float3 dNdy = ddy_fine( NormalWS );
			float ScreenVar = dot( dNdx, dNdx ) + dot( dNdy, dNdy );
			float aBase = Roughness * Roughness;
			Roughness = sqrt( sqrt( saturate( aBase * aBase + min( 2.0f * ScreenVar, 0.16f ) ) ) );
			float Steep = saturate( 1.0f - abs( NormalTS.z ) );
			MicroAO = saturate( 1.0f - Steep * 0.28f );
		}

		void MaliangCoreSkinEnhance(
			float3 N,
			float3 V,
			float3 KeyDir,
			float3 KeyCol,
			float  ShadowTerm,
			float3 DiffuseRGB,
			float  Roughness,
			float  ScatterMask,
			float3 DiffIBL,
			float  SssWeight,
			float  SpecWeight,
			inout float3 Color )
		{
			float3 dNdxS = ddx_fine( N );
			float3 dNdyS = ddy_fine( N );
			float PennerCurv = saturate( ( sqrt( dot( dNdxS, dNdxS ) ) + sqrt( dot( dNdyS, dNdyS ) ) ) * 1.45f );
			float sw = saturate( SssWeight );
			float sp = saturate( SpecWeight );
			if ( sw <= 0.005f && sp <= 0.005f )
			{
				return;
			}
			float NdotL = dot( N, KeyDir );
			float NdotV = saturate( dot( N, V ) ) + 1e-5f;
			float KeyEnergy = KeyCol.r + KeyCol.g + KeyCol.b;
			float3 EffKeyCol = ( KeyEnergy > 0.01f ) ? KeyCol : ( DiffIBL * 1.15f );

			if ( sw > 0.005f )
			{
				float sm = saturate( 0.40f + 0.50f * ScatterMask ) * ( 0.78f + 0.28f * PennerCurv );
				float3 Wrap = float3( 0.26f, 0.16f, 0.10f ) * sm;
				float3 InvDen = 1.0f / ( ( vec3( 1.0f ) + Wrap ) * ( vec3( 1.0f ) + Wrap ) );
				float3 WrapDiff = saturate( ( vec3( NdotL ) + Wrap ) * InvDen );
				float3 BaseDiff = vec3( saturate( NdotL ) );
				float3 SssDelta = max( WrapDiff - BaseDiff, vec3( 0.0f ) );

				float TermBand = exp( -( NdotL - 0.04f ) * ( NdotL - 0.04f ) * 16.0f ) * PennerCurv;
				float3 PennerHemoglobin = float3( 1.00f, 0.62f, 0.44f ) * ( TermBand * 0.065f * saturate( 0.40f + 0.50f * ScatterMask ) );

				float3 BackH = MaliangCoreSafeNorm( KeyDir + N * 0.35f, N );
				float VdB = saturate( dot( V, -BackH ) );
				float BackTrans = VdB * VdB * VdB * saturate( ScatterMask );

				float3 BloodProfile = float3( 1.02f, 0.78f, 0.64f );
				float3 CartilageCol = float3( 1.00f, 0.54f, 0.36f );
				float3 LightFeed = EffKeyCol * lerp( 0.42f, 1.0f, ShadowTerm ) + DiffIBL * 0.14f;
				float3 SssAdd = ( SssDelta * BloodProfile + PennerHemoglobin + CartilageCol * ( BackTrans * 0.16f ) ) * DiffuseRGB * LightFeed;
				Color += SssAdd * ( 0.22f * sw );
			}

			if ( sp > 0.005f )
			{
				float3 H = MaliangCoreSafeNorm( V + KeyDir, N );
				float NoL = saturate( NdotL );
				float NoH = saturate( dot( N, H ) );
				float LoH = saturate( dot( KeyDir, H ) );
				float PoreRough = clamp( Roughness * 0.46f, 0.14f, 0.36f );
				float a = PoreRough * PoreRough;
				float a2 = a * a;
				float d = ( NoH * NoH ) * ( a2 - 1.0f ) + 1.0f;
				float D_p = a2 / ( 3.14159265f * d * d + 1e-5f );
				float V_p = 0.5f / max( lerp( 2.0f * NoL * NdotV, NoL + NdotV, a ), 1e-4f );
				float t = 1.0f - LoH;
				float t2 = t * t;
				float F_s = 0.028f + 0.972f * ( t2 * t2 * t );
				float3 PoreSpec = EffKeyCol * ( D_p * V_p * F_s * NoL * ShadowTerm * 0.18f );

				float g = 1.0f - NdotV;
				float Fuzz = ( g * g * g ) * saturate( NdotL * 0.5f + 0.5f );
				float skinLum = saturate( dot( DiffuseRGB, float3( 0.2126f, 0.7152f, 0.0722f ) ) );
				float3 PeachTint = lerp( DiffuseRGB * 1.12f, DiffuseRGB * 0.78f + vec3( 0.20f ), smoothstep( 0.08f, 0.45f, skinLum ) );
				float3 PeachRim = ( DiffIBL + EffKeyCol * 0.14f ) * PeachTint * ( Fuzz * 0.08f * smoothstep( 0.03f, 0.22f, skinLum ) );
				Color += ( PoreSpec + PeachRim ) * sp;
			}
		}

		void MaliangCoreEyeEnhance(
			float3 N,
			float3 V,
			float3 KeyDir,
			float3 KeyCol,
			float  ShadowTerm,
			float3 DiffuseRGB,
			float  IrisMask,
			float3 EnvRefl,
			float  Strength,
			inout float3 Color )
		{
			float s = saturate( Strength );
			if ( s <= 0.005f )
			{
				return;
			}
			float NdotV = saturate( dot( N, V ) ) + 1e-5f;
			float NdotL = saturate( dot( N, KeyDir ) );
			float KeyEnergy = KeyCol.r + KeyCol.g + KeyCol.b;
			float3 EffKeyCol = ( KeyEnergy > 0.01f ) ? KeyCol : ( EnvRefl * 1.15f + vec3( 0.25f ) );

			float Limbal = smoothstep( 0.03f, 0.30f, IrisMask ) * ( 1.0f - smoothstep( 0.30f, 0.78f, IrisMask ) );
			Color *= lerp( 1.0f, 0.76f, Limbal * s );

			float Caustic = saturate( dot( N, -KeyDir ) * 0.55f + 0.45f ) * smoothstep( 0.22f, 0.85f, IrisMask );
			Color += DiffuseRGB * EffKeyCol * ( Caustic * 0.24f * s * lerp( 0.40f, 1.0f, ShadowTerm ) );

			float3 H = MaliangCoreSafeNorm( V + KeyDir, N );
			float NoH = saturate( dot( N, H ) );
			float a2 = 0.000032f;
			float d = ( NoH * NoH ) * ( a2 - 1.0f ) + 1.0f;
			float D_c = min( a2 / ( 3.14159265f * d * d + 1e-6f ), 2400.0f );
			float V_c = 0.5f / max( lerp( 2.0f * NdotL * NdotV, NdotL + NdotV, 0.0056f ), 1e-4f );
			float t = 1.0f - NdotV;
			float t2 = t * t;
			float F_c = 0.025f + 0.975f * ( t2 * t2 * t );
			float WetMask = lerp( 0.58f, 1.0f, smoothstep( 0.06f, 0.58f, IrisMask ) );
			float3 Catchlight = EffKeyCol * ( D_c * V_c * F_c * saturate( NdotL + 0.12f ) * lerp( 0.35f, 1.0f, ShadowTerm ) );
			float3 CorneaIBL = EnvRefl * ( F_c * 0.52f * WetMask );
			Color += ( Catchlight * WetMask + CorneaIBL ) * s;

			float LidAO = saturate( N.y * 0.65f + 0.68f );
			Color *= lerp( 1.0f, lerp( 0.78f, 1.0f, LidAO ), s );
		}

		void MaliangCoreHairEnhance(
			float3 N,
			float3 B,
			float3 V,
			float3 KeyDir,
			float3 KeyCol,
			float  ShadowTerm,
			float3 BaseRGB,
			float  Roughness,
			float  StrandMask,
			float3 DiffIBL,
			float2 UV0,
			float  Strength,
			inout float3 Color )
		{
			float s = saturate( Strength ) * saturate( StrandMask );
			if ( s <= 0.005f )
			{
				return;
			}
			float NdotV = saturate( dot( N, V ) ) + 1e-5f;
			float KeyEnergy = KeyCol.r + KeyCol.g + KeyCol.b;
			float3 RawKey = ( KeyEnergy > 0.01f ) ? KeyCol : ( DiffIBL * 1.10f );
			float KeyPeak = max( RawKey.r, max( RawKey.g, RawKey.b ) );
			float3 SafeKey = RawKey / ( 1.0f + KeyPeak * 0.25f );

			float strandU = UV0.x * 110.0f;
			float sCell0 = floor( strandU );
			float sFrac = frac( strandU );
			float sSm = sFrac * sFrac * ( 3.0f - 2.0f * sFrac );
			float h0 = frac( ( sCell0 * 0.1031f + UV0.y * 0.31f ) );
			h0 += dot( float2( h0, sCell0 * 0.0973f ), float2( h0 + 33.33f, 19.19f ) );
			float h1 = frac( ( ( sCell0 + 1.0f ) * 0.1031f + UV0.y * 0.31f ) );
			h1 += dot( float2( h1, ( sCell0 + 1.0f ) * 0.0973f ), float2( h1 + 33.33f, 19.19f ) );
			float ShiftHash = lerp( frac( h0 * 17.31f ), frac( h1 * 17.31f ), sSm );
			float Shift = ( ShiftHash - 0.5f ) * 0.14f;
			float3 Strand = MaliangCoreSafeNorm( B, float3( 0.0f, 1.0f, 0.0f ) );
			float3 T_R   = MaliangCoreSafeNorm( Strand + N * ( -0.09f + Shift ), Strand );
			float3 T_TRT = MaliangCoreSafeNorm( Strand + N * ( 0.15f + Shift * 0.80f ), Strand );

			float3 H = MaliangCoreSafeNorm( V + KeyDir, N );
			float NoL = saturate( dot( N, KeyDir ) );
			float TdHR = dot( T_R, H );
			float TdHT = dot( T_TRT, H );
			float SinR = sqrt( saturate( 1.0f - TdHR * TdHR ) );
			float SinT = sqrt( saturate( 1.0f - TdHT * TdHT ) );

			float Smooth = saturate( 1.0f - Roughness );
			float SpecR = MaliangCoreSafePow( SinR, lerp( 56.0f, 160.0f, Smooth ) );
			float SpecTRT = MaliangCoreSafePow( SinT, lerp( 22.0f, 64.0f, Smooth ) );
			float BackScatter = saturate( 1.0f - NdotV ) * saturate( dot( -KeyDir, V ) * 0.5f + 0.5f );

			float g = 1.0f - NdotV;
			float g2 = g * g;
			float F_hair = 0.046f + 0.16f * ( g2 * g2 * g );

			float3 ColR = float3( 0.96f, 0.95f, 0.93f );
			float3 ColTRT = BaseRGB * ( 0.85f + BaseRGB * 1.60f );
			float3 Direct = ( ColR * ( SpecR * 0.24f ) + ColTRT * ( SpecTRT * 0.38f + BackScatter * 0.14f ) ) * ( F_hair * NoL * ShadowTerm ) * SafeKey;
			float3 Rim = DiffIBL * BaseRGB * ( g2 * 0.22f );
			Color += ( Direct + Rim ) * s;
		}

		void MaliangCoreClothEnhance(
			float3 N,
			float3 V,
			float3 KeyDir,
			float3 KeyCol,
			float  ShadowTerm,
			float3 DiffuseRGB,
			float  Roughness,
			float  Metalness,
			float  MicroAO,
			float3 DiffIBL,
			float  Strength,
			inout float3 Color )
		{
			float s = saturate( Strength );
			if ( s <= 0.005f )
			{
				return;
			}
			float NdotV = saturate( dot( N, V ) ) + 1e-5f;
			float NdotL = saturate( dot( N, KeyDir ) );
			float KeyEnergy = KeyCol.r + KeyCol.g + KeyCol.b;
			float3 EffKeyCol = ( KeyEnergy > 0.01f ) ? KeyCol : ( DiffIBL * 1.10f );

			float EmsApprox = saturate( Roughness * Roughness * ( 0.28f + 0.22f * ( 1.0f - NdotV ) ) );
			float3 KullaRecover = DiffIBL * lerp( DiffuseRGB * 0.26f, DiffuseRGB * 0.92f, Metalness ) * ( EmsApprox * MicroAO * 0.52f );

			float ClothMask = saturate( 1.0f - Metalness * 3.0f ) * smoothstep( 0.26f, 0.62f, Roughness );
			float3 SheenAdd = vec3( 0.0f );
			if ( ClothMask > 0.01f )
			{
				float3 H = MaliangCoreSafeNorm( V + KeyDir, N );
				float NoH = saturate( dot( N, H ) );
				float SheenR = lerp( 0.56f, 0.36f, 1.0f - smoothstep( 0.58f, 0.92f, Roughness ) );
				float InvR = 1.0f / SheenR;
				float Sin2H = max( 1.0f - NoH * NoH, 0.0078125f );
				float D_c = ( 2.0f + InvR ) * pow( Sin2H, InvR * 0.5f ) * 0.15915494f;
				float V_c = saturate( 1.0f / ( 4.0f * ( NdotL + NdotV - NdotL * NdotV ) + 1e-4f ) );
				float g = 1.0f - NdotV;
				float Grazing = g * g * g;
				float3 FabricCol = lerp( DiffuseRGB, DiffuseRGB * 1.14f + vec3( 0.025f ), 0.35f );
				SheenAdd = ( FabricCol * EffKeyCol * ( D_c * V_c * NdotL * ShadowTerm * 0.22f ) + DiffIBL * FabricCol * ( Grazing * 0.22f * MicroAO ) ) * ClothMask;
			}

			Color = Color * lerp( 1.0f, MicroAO, 0.30f * s ) + ( KullaRecover + SheenAdd ) * s;
		}

		void MaliangCoreWaterEnhance(
			float3 WorldPos,
			float  Depth,
			float3 Normal,
			float3 ToCameraDir,
			float3 SunDir,
			float  ShadowTerm,
			float  ZoomFactor,
			float  TimeSec,
			float  IsRiver,
			float  DepthStrength,
			float  GlintStrength,
			inout float3 WaterRGB )
		{
			float ds = saturate( DepthStrength );
			float gs = saturate( GlintStrength );
			if ( ds <= 0.005f && gs <= 0.005f )
			{
				return;
			}
			float d = max( Depth, 0.0f );
			if ( ds > 0.005f )
			{
				float3 Sigma = ( IsRiver > 0.5f ) ? float3( 0.42f, 0.22f, 0.16f ) : float3( 0.36f, 0.14f, 0.06f );
				float3 Trans = exp( -d * Sigma * 0.55f );
				float ShallowBand = saturate( exp( -d * 0.65f ) ) * smoothstep( 0.02f, 0.24f, d );
				float DeepBand = 1.0f - exp( -d * 0.18f );
				float3 ShallowTint = ( IsRiver > 0.5f ) ? float3( 1.06f, 1.03f, 0.94f ) : float3( 0.92f, 1.08f, 1.04f );
				float3 DeepTint = ( IsRiver > 0.5f ) ? float3( 0.84f, 0.92f, 0.90f ) : float3( 0.78f, 0.88f, 1.04f );
				float3 OptTint = lerp( vec3( 1.0f ), ShallowTint, ShallowBand * 0.44f ) * lerp( vec3( 1.0f ), DeepTint, DeepBand * 0.36f );
				float3 BeerCol = WaterRGB * OptTint + Trans * float3( 0.014f, 0.030f, 0.028f ) * ShallowBand;
				WaterRGB = lerp( WaterRGB, BeerCol, ds * 0.64f );
			}
			if ( gs > 0.005f )
			{
				float ZoomAtten = saturate( 1.0f - ZoomFactor * 0.85f );
				float2 wp = WorldPos.xz;
				float FreqScale = ( IsRiver > 0.5f ) ? 1.45f : 0.72f;
				float pA = dot( wp, float2( 0.73f, 0.41f ) * FreqScale ) + TimeSec * 1.35f;
				float pB = dot( wp, float2( -0.52f, 0.84f ) * FreqScale ) - TimeSec * 1.12f;
				float pC = dot( wp, float2( 1.28f, -0.96f ) * FreqScale ) + TimeSec * 1.85f;
				float r1 = sin( pA ) * 0.55f + sin( pC ) * 0.45f;
				float r2 = cos( pB ) * 0.55f - cos( pC * 1.13f ) * 0.45f;
				float3 RipN = normalize( Normal + float3( r1, 0.0f, r2 ) * ( 0.085f * ZoomAtten ) );
				float3 L = MaliangCoreSafeNorm( SunDir, float3( 0.0f, 1.0f, 0.0f ) );
				float3 H = MaliangCoreSafeNorm( ToCameraDir + L, RipN );
				float NoH = saturate( dot( RipN, H ) );
				float NoL = saturate( dot( RipN, L ) );
				float p2 = NoH * NoH;
				float p4 = p2 * p2;
				float p8 = p4 * p4;
				float p16 = p8 * p8;
				float p32 = p16 * p16;
				float p64 = p32 * p32;
				float Glint = ( p64 * p64 * 0.52f + p16 * 0.042f ) * NoL * ZoomAtten * lerp( 0.25f, 1.0f, ShadowTerm );
				WaterRGB += float3( 1.00f, 0.94f, 0.82f ) * ( Glint * 0.40f * gs );
			}
			#ifdef ML_CFG_TRACKB_INCLUDED
			float cs = saturate( ML_CFG_WATER_CAUSTICS );
			#else
			float cs = 0.0f;
			#endif
			if ( cs > 0.005f )
			{
				float ZoomC = saturate( 1.0f - ZoomFactor * 0.88f );
				float ShallowC = saturate( exp( -d * 0.72f ) ) * smoothstep( 0.015f, 0.18f, d );
				if ( ZoomC * ShallowC > 0.01f )
				{
					float2 cp = WorldPos.xz * ( ( IsRiver > 0.5f ) ? 1.55f : 0.78f );
					float4 ph = float4(
						dot( cp, float2(  1.31f,  0.79f ) ) + TimeSec * 1.41f,
						dot( cp, float2( -0.94f,  1.47f ) ) - TimeSec * 1.19f,
						dot( cp, float2(  1.83f, -1.24f ) ) + TimeSec * 1.77f,
						dot( cp, float2( -1.56f, -1.62f ) ) - TimeSec * 1.53f );
					float4 sw = -sin( ph ) * float4( 0.24f, 0.21f, 0.15f, 0.12f );
					float Hxx = dot( sw, float4( 1.7161f, 0.8836f, 3.3489f, 2.4336f ) );
					float Hyy = dot( sw, float4( 0.6241f, 2.1609f, 1.5376f, 2.6244f ) );
					float Hxy = dot( sw, float4( 1.0349f, -1.3818f, -2.2692f, 2.5272f ) );
					float trH = Hxx + Hyy;
					float detH = Hxx * Hyy - Hxy * Hxy;
					float3 alphaC = min( d * 1.15f + 0.18f, 1.85f ) * float3( 0.236f, 0.250f, 0.268f );
					float3 detJ = vec3( 1.0f ) + alphaC * trH + ( alphaC * alphaC ) * detH;
					float3 cFocus = max( vec3( 1.0f ) / sqrt( detJ * detJ + vec3( 0.0484f ) ) - vec3( 0.88f ), vec3( 0.0f ) );
					float3 CausticRGB = min( cFocus, vec3( 2.2f ) ) * ( ShallowC * ZoomC * lerp( 0.20f, 1.0f, ShadowTerm ) );
					float ShoreFoam = saturate( exp( -d * 2.8f ) ) * smoothstep( 0.45f, 0.92f, 0.5f - 2.1f * sw.x ) * ZoomC;
					WaterRGB += float3( 0.20f, 0.34f, 0.32f ) * CausticRGB * ( 0.36f * cs ) + float3( 0.16f, 0.19f, 0.20f ) * ( ShoreFoam * 0.18f * cs );
				}
			}
		}

		float3 MaliangCoreCourtAlbedoFloor( float3 DiffuseRGB, float Metalness, float Strength )
		{
			float s = clamp( Strength, 0.0f, 3.0f );
			if ( s <= 0.005f )
			{
				return DiffuseRGB;
			}
			float3 d = max( DiffuseRGB, vec3( 0.0f ) );
			float peak = max( d.r, max( d.g, d.b ) );
			float diel = saturate( 1.0f - saturate( Metalness ) * 2.5f );
			float mask = ( 1.0f - smoothstep( 0.0f, 0.14f, peak ) ) * diel;
			float3 minPhys = float3( 0.036f, 0.034f, 0.032f ) * saturate( s );
			return d + minPhys * mask;
		}

		void MaliangCoreCourtRelight(
			float3 N,
			float3 V,
			float3 DiffuseRGB,
			float  Roughness,
			float  Metalness,
			float3 DiffIBL,
			float  Strength,
			inout float3 Color )
		{
			float s = clamp( Strength, 0.0f, 3.0f );
			if ( s <= 0.005f )
			{
				return;
			}
			float3 CleanCol = max( Color, vec3( 0.0f ) );
			float Lum = dot( CleanCol, float3( 0.2126f, 0.7152f, 0.0722f ) );
			float DarkW = exp( -Lum * 5.0f );
			float UpBounce = saturate( -N.y * 0.5f + 0.5f );
			float3 BounceEnv = lerp( float3( 0.048f, 0.044f, 0.040f ), float3( 0.088f, 0.070f, 0.054f ), UpBounce );
			float Dielectric = saturate( 1.0f - Metalness * 2.5f );
			float3 SafeAlbedo = max( max( DiffuseRGB, vec3( 0.0f ) ), float3( 0.022f, 0.021f, 0.020f ) * Dielectric );
			float NdotV = saturate( dot( N, V ) );
			float g = 1.0f - NdotV;
			float Grazing = g * g * ( 0.35f + 0.65f * g );
			float3 SheenAlbedo = lerp( SafeAlbedo, float3( 0.18f, 0.16f, 0.14f ), 0.30f * saturate( Roughness ) );
			float3 MicroSheen = ( max( DiffIBL, vec3( 0.0f ) ) * 0.30f + BounceEnv * 0.14f ) * SheenAlbedo * ( Grazing * Dielectric );
			float3 AlbedoBounce = max( DiffIBL, vec3( 0.0f ) ) * SafeAlbedo * ( 0.46f * Dielectric * DarkW );
			Color = CleanCol * ( 1.0f + 0.20f * s * DarkW )
				+ AlbedoBounce * s
				+ BounceEnv * SafeAlbedo * ( 0.52f * s * DarkW )
				+ MicroSheen * s;
		}

		float3 MaliangCoreCourtSSAOColor( float3 DiffuseRGB, float Strength )
		{
			float s = saturate( Strength * 0.75f );
			float3 BounceTint = saturate( max( DiffuseRGB, vec3( 0.0f ) ) * 0.48f + float3( 0.14f, 0.12f, 0.105f ) );
			return lerp( vec3( 0.0f ), BounceTint, s );
		}

		#ifdef ML_CFG_TRACKB_INCLUDED
		float3 MaliangCoreColorGrade( float3 SrgbCol, float2 ScreenUV, float AllowVignette )
		{
			float str = saturate( ML_CFG_GRADE_STRENGTH );
			if ( str <= 0.001f )
			{
				return SrgbCol;
			}
			float3 baseC = saturate( SrgbCol );
			float3 lin = MaliangCoreSrgbToLin( baseC );

			float ev = clamp( ML_CFG_GRADE_EXPOSURE, -2.0f, 2.0f );
			if ( abs( ev ) > 0.001f )
			{
				lin *= exp2( ev );
			}

			float temp = clamp( ML_CFG_GRADE_TEMPERATURE, -1.0f, 1.0f ) * 0.22f;
			float tint = clamp( ML_CFG_GRADE_TINT, -1.0f, 1.0f ) * 0.16f;
			if ( abs( temp ) + abs( tint ) > 0.001f )
			{
				float3 wb = float3( 1.0f + temp + tint * 0.5f, 1.0f - tint, 1.0f - temp + tint * 0.5f );
				lin *= max( wb, vec3( 0.25f ) );
			}

			float sl = clamp( ML_CFG_GRADE_SHADOW_LIFT, -0.5f, 1.0f );
			if ( abs( sl ) > 0.001f )
			{
				float lum0 = dot( lin, float3( 0.2126f, 0.7152f, 0.0722f ) );
				float toeMask = 1.0f - smoothstep( 0.0f, 0.32f, lum0 );
				float toeExp = clamp( 1.0f - sl * 0.42f, 0.52f, 1.45f );
				float3 lifted = pow( max( lin, vec3( 1e-6f ) ), vec3( toeExp ) ) * step( vec3( 1e-6f ), lin );
				lin = lerp( lin, lifted, toeMask * 0.75f );
			}

			float con = clamp( ML_CFG_GRADE_CONTRAST, 0.5f, 1.8f );
			if ( abs( con - 1.0f ) > 0.001f )
			{
				lin = max( 0.18f * pow( max( lin * 5.5555556f, vec3( 1e-5f ) ), vec3( con ) ), vec3( 0.0f ) );
			}

			float agx = saturate( ML_CFG_GRADE_AGX );
			if ( agx > 0.001f )
			{
				float3 inset = float3(
					dot( lin, float3( 0.84247906f, 0.07843360f, 0.07922375f ) ),
					dot( lin, float3( 0.04232824f, 0.87846864f, 0.07916613f ) ),
					dot( lin, float3( 0.04237565f, 0.07843360f, 0.87914297f ) )
				);
				inset = max( inset, vec3( 1e-5f ) );
				float lumI = dot( inset, float3( 0.2126f, 0.7152f, 0.0722f ) );
				float hiDesat = smoothstep( 0.45f, 1.0f, lumI ) * 0.22f;
				float3 chromaPreserved = lerp( inset, vec3( lumI ), hiDesat );
				float3 outset = float3(
					dot( chromaPreserved, float3(  1.19687900f, -0.09802088f, -0.09902974f ) ),
					dot( chromaPreserved, float3( -0.05289685f,  1.15190313f, -0.09896118f ) ),
					dot( chromaPreserved, float3( -0.05297163f, -0.09804345f,  1.15107367f ) )
				);
				lin = lerp( lin, max( outset, vec3( 0.0f ) ), agx );
			}

			float hr = saturate( ML_CFG_GRADE_HIGHLIGHT_ROLL );
			if ( hr > 0.001f )
			{
				float k = 0.45f * hr;
				float3 rolled = ( lin * ( 1.0f + k ) ) / ( vec3( 1.0f ) + lin * k );
				lin = lerp( lin, rolled, hr );
			}

			float sp = clamp( ML_CFG_GRADE_SPLIT_TONE, -1.0f, 1.0f );
			if ( abs( sp ) > 0.001f )
			{
				float lum1 = dot( lin, float3( 0.2126f, 0.7152f, 0.0722f ) );
				float hiM = smoothstep( 0.08f, 0.65f, lum1 );
				float aSp = abs( sp );
				float3 shTarget = ( sp >= 0.0f ) ? float3( 0.88f, 0.96f, 1.12f ) : float3( 1.10f, 0.98f, 0.86f );
				float3 hiTarget = ( sp >= 0.0f ) ? float3( 1.08f, 1.01f, 0.90f ) : float3( 0.90f, 0.97f, 1.10f );
				float3 shTint = lerp( vec3( 1.0f ), shTarget, aSp * ( 1.0f - hiM ) * 0.45f );
				float3 hiTint = lerp( vec3( 1.0f ), hiTarget, aSp * hiM * 0.40f );
				lin *= shTint * hiTint;
			}

			float satCfg = clamp( ML_CFG_GRADE_SATURATION, 0.0f, 2.0f );
			float vibCfg = clamp( ML_CFG_GRADE_VIBRANCE, -1.0f, 1.0f );
			if ( abs( satCfg - 1.0f ) + abs( vibCfg ) > 0.001f )
			{
				float lum2 = dot( lin, float3( 0.2126f, 0.7152f, 0.0722f ) );
				float pk = max( lin.r, max( lin.g, lin.b ) );
				float vl = min( lin.r, min( lin.g, lin.b ) );
				float curSat = ( pk - vl ) / max( pk, 1e-4f );
				float effSat = max( 0.0f, satCfg + vibCfg * ( 1.0f - curSat ) * 0.65f );
				lin = max( lerp( vec3( lum2 ), lin, effSat ), vec3( 0.0f ) );
			}

			float vig = saturate( ML_CFG_GRADE_VIGNETTE ) * saturate( AllowVignette );
			if ( vig > 0.001f )
			{
				float2 vd = ( ScreenUV - float2( 0.5f, 0.5f ) ) * float2( 1.35f, 1.05f );
				float r2 = dot( vd, vd );
				lin *= lerp( 1.0f, saturate( 1.0f - r2 * 0.72f ), vig );
			}

			float3 outSrgb = MaliangCoreLinToSrgb( lin );
			return lerp( baseC, outSrgb, str );
		}
		#endif
	]]
}
