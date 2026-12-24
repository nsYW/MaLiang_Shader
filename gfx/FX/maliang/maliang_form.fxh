VertexShader =
{
	Code
	[[
		float3 MaliangFormNoise3D( float3 P, float T )
		{
			float3 q1 = P * 0.042f + float3( T * 0.62f, -T * 0.44f, T * 0.36f );
			float3 q2 = P * 0.095f + float3( -T * 0.85f, T * 0.72f, -T * 0.58f );
			float s1x, c1x, s1y, c1y, s1z, c1z;
			sincos( q1.x, s1x, c1x ); sincos( q1.y, s1y, c1y ); sincos( q1.z, s1z, c1z );
			float3 Oct1 = float3(
				s1y * c1z + 0.55f * c1x,
				s1z * c1x + 0.55f * s1y,
				s1x * c1y + 0.55f * c1z
			);
			float s2x, c2x, s2y, c2y, s2z, c2z;
			sincos( q2.x, s2x, c2x ); sincos( q2.y, s2y, c2y ); sincos( q2.z, s2z, c2z );
			float3 Oct2 = float3(
				abs( s2y * c2z ) - 0.5f,
				abs( s2z * c2x ) - 0.5f,
				abs( s2x * c2y ) - 0.5f
			);
			return Oct1 * 0.68f + Oct2 * 0.48f;
		}
	]]

	MainCode VS_maliang_form
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = Input.UV1;
				#else
					float2 UV1In = float2( 0.5f, 1.2f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 Corner; float3 CenterPos; float2 BaseUV1;
				MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );

				float3 HashKey = floor( CenterPos * 2.0f + 0.5f ) * 0.5f;
				float3 H = MaliangHash3( HashKey, BaseUV1.x, 0.0f );
				float FlowT = T * ML_CFG_FORM_FLOW_SPD;

				float bsF = max( ML_CFG_BODY_SCALE, 0.25f );
				#ifdef MALIANG_FORM_KALEIDO
					float3 Center = float3( 0.0f, 128.0f * bsF, 32.0f * bsF );
					float3 Rel = CenterPos - Center;
					float Folds = max( floor( ML_CFG_FORM_KALEIDO_FOLDS + 0.5f ), 4.0f );
					float BaseAng = MaliangSafeAtan2( Rel.y, Rel.x );
					float Rad = length( Rel.xy );
					float SectorSpan = 6.2831853f / Folds;
					float SectorNorm = ( BaseAng + 3.14159265f ) / SectorSpan;
					float SectorIdx = floor( SectorNorm );
					float SecFrac = frac( SectorNorm );
					float MirrorSign = ( SecFrac < 0.5f ) ? -1.0f : 1.0f;
					float LocalAng = abs( SecFrac - 0.5f ) * SectorSpan;

					float3 FoldSample = float3( cos( LocalAng ) * Rad, sin( LocalAng ) * Rad, Rel.z );
					float3 Disp = MaliangFormNoise3D( FoldSample, FlowT ) * ( ML_CFG_FORM_DISPLACE * 0.52f * ML_CFG_GLOBAL_TURBULENCE );
					float LotusWave = cos( LocalAng * Folds ) * 9.5f * smoothstep( 18.0f, 52.0f, Rad );
					float RadWave = Rad + LotusWave + Disp.x + sin( Rad * 0.16f - FlowT * 2.2f ) * 3.8f;
					float SpiralTwist = ( RadWave * 0.0085f ) * ML_CFG_FORM_TWIST + sin( FlowT * 0.85f + Rad * 0.04f ) * 0.14f;
					float WorldAng = ( SectorIdx + 0.5f ) * SectorSpan - 3.14159265f + LocalAng * MirrorSign + SpiralTwist + T * 0.14f;
					float sW, cW;
					sincos( WorldAng, sW, cW );
					float3 LocalP = Center + float3( cW * RadWave, sW * RadWave, Rel.z + Disp.z * 0.45f ) + ( H - 0.5f ) * ( ML_CFG_FORM_DISPERSE * 0.42f );
					float Crest = saturate( 0.5f + 0.5f * ( Disp.x + LotusWave * 0.35f ) / max( ML_CFG_FORM_DISPLACE * 0.55f, 1.0f ) );
					float RadNorm = saturate( RadWave / 92.0f );
					float OpacityAnim = smoothstep( 12.0f, 24.0f, RadWave ) * ( 1.0f - smoothstep( 78.0f, 102.0f, RadWave ) );
					float HalfSize = max( BaseUV1.y, 0.5f ) * ( 0.78f + 0.54f * Crest ) * AvgScale * ML_CFG_GLOBAL_SCALE;
				#else
					float3 Center = float3( 0.0f, 114.0f * bsF, 26.0f * bsF );
					float3 Rel = CenterPos - Center;
					float TwAng = ( Rel.x * 0.0065f + sin( FlowT * 0.70f + BaseUV1.x * 3.14159f ) * 0.14f ) * ML_CFG_FORM_TWIST;
					float sTw, cTw;
					sincos( TwAng, sTw, cTw );
					float3 Twisted = MaliangRotX( Rel, cTw, sTw );

					float3 Disp = MaliangFormNoise3D( Twisted + float3( BaseUV1.x * 16.0f, 0.0f, 0.0f ), FlowT ) * ( ML_CFG_FORM_DISPLACE * 0.82f * ML_CFG_GLOBAL_TURBULENCE );
					float3 Disperse = ( H - 0.5f ) * ( ML_CFG_FORM_DISPERSE * 1.15f );
					float3 LocalP = Center + Twisted + float3( Disp.x * 0.65f, Disp.y * 1.10f, Disp.z * 0.65f ) + Disperse;
					float ShieldG;
					LocalP = MaliangApplyShieldDeflect( LocalP, 0.0f, ShieldG );

					float Crest = saturate( 0.5f + 0.5f * ( Disp.y + Disp.x * 0.5f ) / max( ML_CFG_FORM_DISPLACE * 0.82f, 1.0f ) );
					float RadNorm = saturate( BaseUV1.x );
					float EdgeFade = sin( saturate( BaseUV1.x ) * 3.14159265f );
					float SoftB = MaliangSoftBodyFade( LocalP, 0.0f, ML_CFG_SDF_SOFTNESS * 0.65f );
					float OpacityAnim = saturate( ( 0.35f + 0.65f * EdgeFade ) * SoftB * ( 0.68f + 0.44f * Crest ) );
					float HalfSize = max( BaseUV1.y, 0.5f ) * ( 0.74f + 0.60f * Crest + 0.22f * ShieldG ) * AvgScale * ML_CFG_GLOBAL_SCALE;
				#endif

				if ( OpacityAnim < 0.015f )
				{
					Out.WorldSpacePos = vec3( 0.0f ); Out.Normal = H; Out.Tangent = vec3( 0.0f ); Out.Bitangent = vec3( 0.0f ); Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float3 ParticleWorld = mul( WorldMatrix, float4( LocalP, 1.0f ) ).xyz;
				float3 Forward, Right, Up;
				MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );
				float3 FinalWorld = ParticleWorld + Right * ( Corner.x * HalfSize ) + Up * ( Corner.y * HalfSize );

				Out.WorldSpacePos = FinalWorld;
				Out.Normal = float3( Crest, RadNorm, H.x );
				Out.Tangent = LocalP;
				Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
				Out.UV2 = float2( OpacityAnim, Crest );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_blackhole_stream
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = Input.UV1;
				#else
					float2 UV1In = float2( 0.5f, 1.4f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 Corner; float3 CenterPos; float2 BaseUV1;
				MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );

				float bsBH = max( ML_CFG_BODY_SCALE, 0.25f );
				float3 Center = float3( 0.0f, 146.0f * bsBH, 36.0f * bsBH );
				float Phase = saturate( BaseUV1.x );
				float3 HashKey = floor( CenterPos + 0.5f );
				float3 H = MaliangHash3( HashKey, Phase, 3.0f );

				float Life = frac( T * ( ML_CFG_BH_PULL_SPEED * ( 0.72f + 0.56f * H.y ) ) + Phase );
				float R_outer = max( length( CenterPos.xy - Center.xy ), 42.0f * bsBH );
				float R_horizon = 27.0f * bsBH;
				float R_cur = lerp( R_outer, R_horizon, MaliangSafePow( Life, 0.78f ) );
				float HorizonProx = saturate( 1.0f - ( R_cur - R_horizon ) / max( R_outer - R_horizon, 8.0f * bsBH ) );

				float BaseAng = MaliangSafeAtan2( CenterPos.y - Center.y, CenterPos.x - Center.x );
				float KeplerTwist = ML_CFG_BH_TWIST * MaliangSafePow( HorizonProx, 1.45f ) + T * ( 0.65f + 1.45f * HorizonProx );
				float Theta = BaseAng + KeplerTwist;
				float sTh, cTh;
				sincos( Theta, sTh, cTh );

				float TiltZ = ( H.z - 0.5f ) * 14.0f * ( 1.0f - 0.75f * HorizonProx ) + HorizonProx * 12.0f;
				float3 LocalP = Center + float3( cTh * R_cur, sTh * R_cur, TiltZ );
				float3 TangDir = float3( -sTh * ( 1.0f + 2.8f * HorizonProx ) - cTh * 0.45f, cTh * ( 1.0f + 2.8f * HorizonProx ) - sTh * 0.45f, 0.15f );

				float OpacityAnim = smoothstep( 0.0f, 0.14f, Life ) * ( 1.0f - smoothstep( 0.88f, 1.0f, Life ) );
				if ( OpacityAnim < 0.015f )
				{
					Out.WorldSpacePos = vec3( 0.0f ); Out.Normal = H; Out.Tangent = vec3( 0.0f ); Out.Bitangent = vec3( 0.0f ); Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float3 ParticleWorld = mul( WorldMatrix, float4( LocalP, 1.0f ) ).xyz;
				float3 VelWorld = mul( CastTo3x3( WorldMatrix ), TangDir );
				float3 Forward, Right, Up;
				MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );

				float2 Vel2D = float2( dot( VelWorld, Right ), dot( VelWorld, Up ) );
				float VelLen = length( Vel2D );
				float2 AxisA = ( VelLen > 0.001f ) ? ( Vel2D / VelLen ) : float2( 1.0f, 0.0f );
				float2 AxisB = float2( -AxisA.y, AxisA.x );

				float Stretch = 1.0f + ML_CFG_BH_STRETCH * MaliangSafePow( HorizonProx, 1.15f );
				float HalfSize = max( BaseUV1.y, 0.6f ) * lerp( 1.15f, 0.68f, HorizonProx ) * AvgScale * ML_CFG_GLOBAL_SCALE;
				float2 FinalC = ( AxisA * ( Corner.x * Stretch ) + AxisB * ( Corner.y * lerp( 1.0f, 0.45f, HorizonProx ) ) ) * HalfSize;
				float3 FinalWorld = ParticleWorld + Right * FinalC.x + Up * FinalC.y;

				Out.WorldSpacePos = FinalWorld;
				Out.Normal = float3( HorizonProx, cTh, H.x );
				Out.Tangent = LocalP;
				Out.Bitangent = float3( Corner.x, Corner.y, 0.0f );
				Out.UV2 = float2( OpacityAnim, Life );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_getcolor
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = Input.UV1;
				#else
					float2 UV1In = float2( 0.5f, 1.2f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 Corner; float3 CenterPos; float2 BaseUV1;
				MaliangDecodeQuad( Input.Position.xyz, Input.Normal.xyz, UV1In, Corner, CenterPos, BaseUV1 );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );

				float bsGC = max( ML_CFG_BODY_SCALE, 0.25f );
				#ifdef MALIANG_GETCOLOR_UV1
					float2 GridUV = saturate( BaseUV1 );
				#else
					float2 GridUV = saturate( float2( CenterPos.x / ( 112.0f * bsGC ) + 0.5f, 1.0f - ( CenterPos.y - 44.0f * bsGC ) / ( 132.0f * bsGC ) ) );
				#endif
				float4 Img = PdxTex2DLod0( DiffuseMap, GridUV );
				float Lum = dot( Img.rgb, float3( 0.299f, 0.587f, 0.114f ) );
				float Mask = saturate( Img.a * smoothstep( 0.06f, 0.30f, Lum ) );

				if ( Mask < 0.02f )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = float3( 0.0f, 1.0f, 0.0f );
					Out.Tangent = vec3( 0.0f );
					Out.Bitangent = vec3( 0.0f );
					Out.UV2 = vec2( 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float3 HashKey = floor( CenterPos * 2.0f + 0.5f ) * 0.5f;
				float3 H = MaliangHash3( HashKey, GridUV.x, GridUV.y );
				float DelayId = saturate( GridUV.x * 0.65f + GridUV.y * 0.35f );
				float Wave = MaliangStaggerEase( T, 0.28f, DelayId, ML_CFG_DELAY_STEP, ML_CFG_BEZIER_P1, ML_CFG_BEZIER_P2 );

				float3 Scatter = ( H - 0.5f ) * ( ML_CFG_GETCOLOR_SCATTER * Wave );
				float3 CurlD = MaliangBeltramiCurl3D( CenterPos * 0.06f, T * 0.72f ) * ( 3.2f * Wave * ML_CFG_GLOBAL_TURBULENCE );
				float3 LocalP = CenterPos + float3( Scatter.x + CurlD.x, Scatter.y + CurlD.y, ( Lum - 0.35f ) * ML_CFG_GETCOLOR_DEPTH + Scatter.z + CurlD.z );
				LocalP = MaliangTwistDeform( LocalP, 114.0f * bsGC, ML_CFG_TWIST_RATE * ( 0.35f + 0.65f * Wave ), T * 0.38f );
				float ShieldGC;
				LocalP = MaliangApplyShieldDeflect( LocalP, 0.0f, ShieldGC );

				float HalfSize = max( BaseUV1.y, 0.55f ) * ( 0.58f + 0.76f * Lum ) * ( 1.0f + 0.18f * Wave ) * AvgScale * ML_CFG_GLOBAL_SCALE;
				float3 ParticleWorld = mul( WorldMatrix, float4( LocalP, 1.0f ) ).xyz;
				float3 Forward, Right, Up;
				MaliangBillboardBasis( ParticleWorld, Forward, Right, Up );
				float3 FinalWorld = ParticleWorld + Right * ( Corner.x * HalfSize ) + Up * ( Corner.y * HalfSize );

				Out.WorldSpacePos = FinalWorld;
				Out.Normal = float3( Corner.x, Corner.y, H.x );
				Out.Tangent = LocalP;
				Out.Bitangent = Img.rgb;
				Out.UV2 = float2( Mask * ( 1.0f - 0.25f * Wave ), Lum );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}
}

PixelShader =
{
	MainCode PS_maliang_form
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 P = Input.Bitangent.xy;
				float R2 = dot( P, P );
				clip( 0.96f - R2 );
				float R = sqrt( R2 );

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float Crest = Input.Normal.x;
				float RadNorm = Input.Normal.y;
				float Seed = Input.Normal.z;

				float Core = exp( -R2 * 8.5f );
				float Halo = exp( -R2 * 2.4f ) * 0.56f;
				float SoftE = 1.0f - smoothstep( 0.18f, 0.96f, R );
				float Twinkle = 0.80f + 0.28f * sin( T * ( 2.8f + 2.4f * Seed ) + Seed * 37.0f );
				float Alpha = saturate( ( Core * 1.15f + Halo ) * SoftE * Input.UV2.x * 0.88f * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				#ifdef MALIANG_FORM_KALEIDO
					float3 C0 = float3( 0.42f, 0.22f, 0.96f );
					float3 C1 = float3( 0.16f, 0.86f, 0.88f );
					float3 C2 = float3( 1.00f, 0.80f, 0.26f );
					float3 Col = MaliangColorOverLife( saturate( RadNorm * 0.72f + Crest * 0.42f ), C0, C1, C2 );
				#else
					float3 C0 = float3( 0.14f, 0.28f, 0.88f );
					float3 C1 = float3( 0.18f, 0.84f, 0.78f );
					float3 C2 = float3( 1.00f, 0.82f, 0.28f );
					float3 Col = MaliangColorOverLife( saturate( Crest * 0.85f + RadNorm * 0.22f ), C0, C1, C2 );
				#endif

				float3 HotCol = lerp( Col, float3( 1.00f, 0.97f, 0.88f ), saturate( Core * 0.45f * Crest ) );
				float3 FinalRGB = MaliangToneGuard( HotCol * ( 1.24f + 0.48f * Crest ) * Twinkle * ML_CFG_GLOBAL_GLOW, 0.80f, 1.88f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_blackhole_core
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 C = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
				float R = length( C );
				clip( 0.99f - R );

				float3 CamVecW = MaliangSafeNormalize( Input.WorldSpacePos - CameraPosition, float3( 0.0f, 0.0f, 1.0f ) );
				float3 CardN = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 0.0f, 1.0f ) );
				float3 UpRef = ( abs( CardN.y ) < 0.95f ) ? float3( 0.0f, 1.0f, 0.0f ) : float3( 1.0f, 0.0f, 0.0f );
				float3 CardR = MaliangSafeNormalize( cross( UpRef, CardN ), float3( 1.0f, 0.0f, 0.0f ) );
				float3 CardU = cross( CardN, CardR );
				float3 ViewDir3 = MaliangSafeNormalize( float3( dot( CamVecW, CardR ), dot( CamVecW, CardU ), max( abs( dot( CamVecW, CardN ) ), 0.35f ) ), float3( 0.0f, 0.0f, 1.0f ) );

				float Rs = 0.26f;
				float b = max( R, 0.02f );
				float VoidMask = 1.0f - smoothstep( Rs - 0.012f, Rs + 0.022f, R );
				float PhotonD = ( R - Rs * 1.12f ) * 34.0f;
				float PhotonRing = exp( -( PhotonD * PhotonD ) );

				float deflect = clamp( ( 1.85f * Rs * Rs ) / max( b * b, Rs * Rs * 0.85f ), 0.0f, 2.2f );
				float2 rad2 = C / max( R, 1e-4f );
				float3 DeflDirW = MaliangSafeNormalize( CamVecW - ( CardR * rad2.x + CardU * rad2.y ) * ( deflect * 0.55f ), CamVecW );
				float3 LensedEnv = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( CubemapYRotation ), DeflDirW ), 0.5f ).rgb * CubemapIntensity;
				float EinsteinAmp = 1.0f + 1.8f * exp( -( ( R - Rs * 1.38f ) * 9.0f ) * ( ( R - Rs * 1.38f ) * 9.0f ) );

				float3 DiskN = normalize( float3( 0.16f, 0.93f, -0.33f ) );
				float3 RayO3 = float3( C.x, C.y, -2.2f );
				float3 RayD3 = normalize( float3( C * 0.24f, 1.0f ) + ViewDir3 * 0.35f );
				float denomD = dot( RayD3, DiskN );
				float tDisk = -dot( RayO3, DiskN ) / ( ( abs( denomD ) > 0.05f ) ? denomD : 0.05f );
				float3 pDisk = RayO3 + RayD3 * clamp( tDisk, 0.1f, 5.0f );
				float rDisk = length( pDisk );
				float phiDisk = MaliangSafeAtan2( pDisk.z, pDisk.x );
				float2 SwirlUV = float2( phiDisk * 0.31831f - MaliangWrapScroll( T, 0.24f ) + ( 0.42f / max( rDisk, 0.18f ) ), rDisk * 1.35f - MaliangWrapScroll( T, 0.16f ) );
				float2 c2 = MaliangSampleVolume3DLod0( MaliangNoiseLUT, float3( SwirlUV, T * 0.26f ), 0.30f * ML_CFG_GLOBAL_TURBULENCE );

				float2 Ctilt = float2( C.x * 0.961f - C.y * 0.276f, C.x * 0.276f + C.y * 0.961f );
				float DiskY = abs( Ctilt.y + sin( Ctilt.x * 3.14f - T * 0.7f ) * 0.018f );
				float PrimaryDisk = exp( -( DiskY * 8.2f ) * ( DiskY * 8.2f ) ) * smoothstep( Rs * 1.02f, Rs * 1.35f, R ) * ( 1.0f - smoothstep( 0.42f, 0.97f, R ) );
				float UpperArchD = ( R - Rs * 1.44f - 0.035f * c2.x ) * 11.5f;
				float DualEinsteinArc = exp( -( UpperArchD * UpperArchD ) ) * ( 0.38f + 0.62f * abs( sin( MaliangSafeAtan2( C.y, C.x ) + 0.28f ) ) );
				float Accretion = saturate( ( PrimaryDisk * ( 0.76f + 0.85f * c2.x ) + DualEinsteinArc * ( 0.64f + 0.72f * c2.y ) ) * ( 1.0f - smoothstep( 0.66f, 0.99f, R ) ) );

				float beta = 0.42f;
				float vLos = clamp( -Ctilt.x / max( R, 0.18f ), -1.0f, 1.0f );
				float dopplerD = 0.907f / max( 1.0f - beta * vLos, 0.28f );
				float beaming = clamp( dopplerD * dopplerD * dopplerD * 0.55f, 0.25f, 2.85f );
				float dopplerT = saturate( ( dopplerD - 0.62f ) * 1.15f );
				float3 RedShift = float3( 1.00f, 0.34f, 0.09f );
				float3 BlueShift = float3( 0.36f, 0.80f, 1.00f );
				float3 PhotonGold = float3( 1.00f, 0.90f, 0.54f );
				float3 AccCol = lerp( RedShift, BlueShift, saturate( dopplerT * 0.78f + c2.y * 0.18f ) ) * beaming;
				float3 HaloCol = lerp( AccCol, PhotonGold, saturate( PhotonRing * 0.82f ) );
				float LensVis = ( 1.0f - VoidMask ) * ( 1.0f - smoothstep( 0.42f, 0.96f, R ) ) * 0.35f;

				float GlowA = saturate( PhotonRing * 0.96f + Accretion * 0.88f + LensVis );
				float SoftBody = MaliangSoftBodyFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS * 0.70f );
				float Alpha = saturate( max( VoidMask * 0.96f, GlowA ) * SoftBody * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.010f );

				float3 VoidRGB = float3( 0.006f, 0.005f, 0.014f );
				float3 BrightRGB = MaliangToneGuard( ( HaloCol * ( 1.25f + 0.80f * PhotonRing ) + LensedEnv * ( EinsteinAmp * LensVis ) ) * ML_CFG_GLOBAL_GLOW, 0.85f, 2.20f, 0.03f );
				float3 FinalRGB = lerp( BrightRGB, VoidRGB, VoidMask * ( 1.0f - PhotonRing * 0.72f ) );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_blackhole_stream
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 P = Input.Bitangent.xy;
				float R2 = dot( P, P );
				clip( 0.98f - R2 );
				float HorizonProx = Input.Normal.x;
				float SideCos = Input.Normal.y;
				float Life = Input.UV2.y;

				float Core = exp( -R2 * 10.0f );
				float Streak = exp( -P.y * P.y * 7.5f - P.x * P.x * 1.4f ) * 0.78f;
				float Alpha = saturate( ( Core + Streak ) * ( 1.0f - smoothstep( 0.16f, 0.98f, sqrt( R2 ) ) ) * Input.UV2.x * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				float3 OuterC = float3( 0.42f, 0.24f, 1.00f );
				float3 MidC   = lerp( float3( 0.20f, 0.78f, 1.00f ), float3( 1.00f, 0.56f, 0.18f ), saturate( 0.5f + 0.5f * SideCos ) );
				float3 InnerC = float3( 1.00f, 0.88f, 0.46f );
				float3 Col = MaliangColorOverLife( saturate( HorizonProx * 0.85f + Life * 0.25f * ML_CFG_COLOR_LIFE_SHIFT ), OuterC, MidC, InnerC );
				float3 FinalRGB = MaliangToneGuard( Col * ( 1.32f + 0.65f * HorizonProx ) * ML_CFG_GLOBAL_GLOW, 0.80f, 1.95f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_getcolor
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 P = Input.Normal.xy;
				float R2 = dot( P, P );
				clip( 0.96f - R2 );
				float Seed = Input.Normal.z;
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float3 ImgRGB = max( Input.Bitangent.rgb, float3( 0.05f, 0.05f, 0.05f ) );
				float Lum = Input.UV2.y;

				float Mode = float( ML_CFG_PRIMITIVE_MODE );
				float ShapeA = 0.0f;
				float3 LitCol = ImgRGB;

				if ( Mode > 1.5f && Mode < 2.5f )
				{
					float Sa, Ca;
					sincos( T * ( 1.15f + 0.9f * Seed ) + Seed * 6.283f, Sa, Ca );
					float2 Q = float2( P.x * Ca - P.y * Sa, P.x * Sa + P.y * Ca );
					float dBox = MaliangBoxSDF( Q, float2( 0.56f, 0.56f ) );
					ShapeA = 1.0f - smoothstep( -0.05f, 0.14f, dBox );
					float3 CubeN = MaliangSafeNormalize( float3( Q.x * 1.4f, Q.y * 1.4f, 0.85f ), float3( 0.0f, 0.0f, 1.0f ) );
					float NdL = saturate( dot( CubeN, float3( 0.42f, 0.72f, 0.55f ) ) );
					float Rc = saturate( 1.0f - CubeN.z );
					float Rim = Rc * Rc;
					LitCol = ImgRGB * ( 0.65f + 0.75f * NdL ) + lerp( ImgRGB, float3( 1.0f, 0.98f, 0.90f ), 0.55f ) * ( Rim * 0.75f );
				}
				else
				{
					float Zs = sqrt( saturate( 1.0f - R2 / 0.88f ) );
					float3 SphN = float3( P.x, -P.y, Zs );
					float NdL = saturate( dot( SphN, float3( 0.42f, 0.72f, 0.55f ) ) );
					float SpecBase = saturate( dot( SphN, MaliangSafeNormalize( float3( 0.42f, 0.72f, 1.55f ), float3( 0.0f, 0.0f, 1.0f ) ) ) );
					float Spec = MaliangSafePow( SpecBase, 18.0f );
					float Rim = MaliangSafePow( saturate( 1.0f - Zs ), 2.2f );
					ShapeA = 1.0f - smoothstep( 0.64f, 0.94f, sqrt( R2 ) );
					LitCol = ImgRGB * ( 0.62f + 0.80f * NdL ) + float3( 1.0f, 0.98f, 0.92f ) * ( Spec * 0.75f + Rim * 0.48f );
				}

				float SoftB = MaliangSoftBodyFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS * 0.65f );
				float Alpha = saturate( ShapeA * Input.UV2.x * SoftB * 0.92f * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.010f );
				float3 FinalRGB = MaliangToneGuard( LitCol * ( 1.15f + 0.45f * Lum ) * ML_CFG_GLOBAL_GLOW, 0.80f, 1.92f, 0.04f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}
}
