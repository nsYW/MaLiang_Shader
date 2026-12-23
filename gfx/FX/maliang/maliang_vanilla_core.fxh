PixelShader =
{
	Code
	[[
		float3 MaliangCoreSafeNorm( float3 V, float3 Fallback )
		{
			float len2 = dot( V, V );
			return ( len2 > 1e-10f ) ? ( V / sqrt( len2 ) ) : Fallback;
		}

		float3 MaliangCoreToneGuard( float3 RGB, float Knee, float Ceiling, float MixStrength )
		{
			float s = saturate( MixStrength );
			if ( s <= 0.001f )
			{
				return RGB;
			}
			float3 c = max( RGB, vec3( 0.0f ) );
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
			float3 dNdx = ddx( NormalWS );
			float3 dNdy = ddy( NormalWS );
			float ScreenVar = dot( dNdx, dNdx ) + dot( dNdy, dNdy );
			Roughness = sqrt( saturate( Roughness * Roughness + min( 0.42f * ScreenVar, 0.16f ) ) );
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
				float sm = saturate( 0.50f + 0.50f * ScatterMask );
				float3 Wrap = float3( 0.42f, 0.20f, 0.08f ) * sm;
				float3 InvDen = 1.0f / ( ( vec3( 1.0f ) + Wrap ) * ( vec3( 1.0f ) + Wrap ) );
				float3 WrapDiff = saturate( ( vec3( NdotL ) + Wrap ) * InvDen );
				float3 BaseDiff = vec3( saturate( NdotL ) );
				float3 SssDelta = max( WrapDiff - BaseDiff, vec3( 0.0f ) );

				float3 BackH = MaliangCoreSafeNorm( KeyDir + N * 0.35f, N );
				float VdB = saturate( dot( V, -BackH ) );
				float BackTrans = VdB * VdB * VdB * saturate( ScatterMask );

				float3 BloodProfile = float3( 1.10f, 0.58f, 0.36f );
				float3 CartilageCol = float3( 1.00f, 0.34f, 0.20f );
				float3 LightFeed = EffKeyCol * lerp( 0.42f, 1.0f, ShadowTerm ) + DiffIBL * 0.14f;
				float3 SssAdd = ( SssDelta * BloodProfile + CartilageCol * ( BackTrans * 0.22f ) ) * DiffuseRGB * LightFeed;
				Color += SssAdd * ( 0.48f * sw );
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
				float3 PeachRim = ( DiffIBL + EffKeyCol * 0.16f ) * lerp( DiffuseRGB, vec3( 1.0f ), 0.35f ) * ( Fuzz * 0.10f );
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
			float a2 = 0.000022f;
			float d = ( NoH * NoH ) * ( a2 - 1.0f ) + 1.0f;
			float D_c = min( a2 / ( 3.14159265f * d * d + 1e-6f ), 78.0f );
			float t = 1.0f - NdotV;
			float t2 = t * t;
			float F_c = 0.025f + 0.975f * ( t2 * t2 * t );
			float WetMask = lerp( 0.52f, 1.0f, smoothstep( 0.06f, 0.58f, IrisMask ) );
			float3 Catchlight = EffKeyCol * ( D_c * 0.0085f * saturate( NdotL + 0.16f ) * lerp( 0.35f, 1.0f, ShadowTerm ) );
			float3 CorneaIBL = EnvRefl * ( F_c * 0.48f * WetMask );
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

			float ShiftHash = frac( sin( dot( floor( UV0 * float2( 96.0f, 24.0f ) ), float2( 12.9898f, 78.233f ) ) ) * 43758.5453f );
			float Shift = ( ShiftHash - 0.5f ) * 0.16f;
			float3 Strand = MaliangCoreSafeNorm( B, float3( 0.0f, 1.0f, 0.0f ) );
			float3 T_R   = MaliangCoreSafeNorm( Strand + N * ( -0.10f + Shift ), Strand );
			float3 T_TRT = MaliangCoreSafeNorm( Strand + N * ( 0.14f + Shift * 0.80f ), Strand );

			float3 H = MaliangCoreSafeNorm( V + KeyDir, N );
			float NoL = saturate( dot( N, KeyDir ) );
			float TdHR = dot( T_R, H );
			float TdHT = dot( T_TRT, H );
			float SinR = sqrt( saturate( 1.0f - TdHR * TdHR ) );
			float SinT = sqrt( saturate( 1.0f - TdHT * TdHT ) );

			float Smooth = saturate( 1.0f - Roughness );
			float SpecR = pow( SinR, lerp( 56.0f, 160.0f, Smooth ) );
			float SpecTRT = pow( SinT, lerp( 22.0f, 64.0f, Smooth ) );
			float BackScatter = saturate( 1.0f - NdotV ) * saturate( dot( -KeyDir, V ) * 0.5f + 0.5f );

			float g = 1.0f - NdotV;
			float g2 = g * g;
			float F_hair = 0.038f + 0.14f * ( g2 * g2 * g );
			float HairLum = max( dot( BaseRGB, float3( 0.2126f, 0.7152f, 0.0722f ) ), 0.005f );
			float DarkDamp = lerp( 0.35f, 1.0f, smoothstep( 0.01f, 0.22f, HairLum ) );

			float3 ColR = lerp( BaseRGB * 0.65f + vec3( 0.35f ), vec3( 0.92f ), 0.35f ) * DarkDamp;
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
			float DarkW = 1.0f / ( 1.0f + Lum * 2.2f );
			float UpBounce = saturate( -N.y * 0.5f + 0.5f );
			float3 BounceEnv = lerp( float3( 0.055f, 0.050f, 0.046f ), float3( 0.095f, 0.075f, 0.058f ), UpBounce );
			float3 SafeAlbedo = max( max( DiffuseRGB, vec3( 0.0f ) ), float3( 0.024f, 0.022f, 0.020f ) * saturate( 1.0f - Metalness ) );
			float NdotV = saturate( dot( N, V ) );
			float g = 1.0f - NdotV;
			float Grazing = g * g * ( 0.35f + 0.65f * g );
			float Dielectric = saturate( 1.0f - Metalness * 2.5f );
			float3 SheenAlbedo = lerp( SafeAlbedo, float3( 0.18f, 0.16f, 0.14f ), 0.32f * saturate( Roughness ) );
			float3 MicroSheen = ( max( DiffIBL, vec3( 0.0f ) ) * 0.45f + BounceEnv * 0.14f ) * SheenAlbedo * ( Grazing * Dielectric );
			Color = CleanCol * ( 1.0f + 0.32f * s * DarkW )
				+ max( DiffIBL, vec3( 0.0f ) ) * ( 0.90f * s )
				+ BounceEnv * SafeAlbedo * ( 0.85f * s * DarkW )
				+ MicroSheen * s;
		}

		float3 MaliangCoreCourtSSAOColor( float3 DiffuseRGB, float Strength )
		{
			float s = saturate( Strength * 0.75f );
			float3 BounceTint = saturate( max( DiffuseRGB, vec3( 0.0f ) ) * 0.48f + float3( 0.12f, 0.10f, 0.085f ) );
			return lerp( vec3( 0.0f ), BounceTint, s );
		}
	]]
}
