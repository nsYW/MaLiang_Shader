VertexShader =
{
	MainCode VS_maliang_lightning
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float bs = max( ML_CFG_BODY_SCALE, 0.25f );
				#ifdef MALIANG_HAND_UP
					float CycleBase = 1.75f; float StrikeDur = 0.46f; float CrackleAmp = 0.42f;
				#else
					float CycleBase = 2.15f; float StrikeDur = 0.72f; float CrackleAmp = 1.35f;
				#endif

				float BoltId = UV1In.x;
				float ArcT   = saturate( Input.UV0.x );
				float IsCoreOrb = step( 0.96f, BoltId );

				float3 BH = MaliangHash3( float3( BoltId * 17.0f, 1.37f, 4.71f ), BoltId, 0.53f );
				float HPer = BH.x;
				float HPh  = BH.y;
				float Period = CycleBase * ( 0.84f + 0.32f * HPer );
				float TShift = T + ( BoltId + HPh * 0.14f ) * Period;
				float Epoch  = floor( TShift / Period );
				float LocalT = TShift - Epoch * Period;
				float StrikeNorm = LocalT / StrikeDur;

				bool Collapse = false;
				if ( IsCoreOrb < 0.5f )
				{
					if ( StrikeNorm >= 0.995f )
					{
						Collapse = true;
					}
					else if ( StrikeNorm < 0.30f )
					{
						float VisTip = MaliangSafePow( saturate( StrikeNorm / 0.30f ), 0.75f );
						if ( ArcT > VisTip + 0.065f ) { Collapse = true; }
					}
					else if ( StrikeNorm >= 0.52f )
					{
						float p3 = saturate( ( StrikeNorm - 0.52f ) / 0.48f );
						float PruneTip = 1.0f - smoothstep( 0.0f, 1.0f, MaliangSafePow( p3, 0.86f ) );
						if ( ArcT > PruneTip + 0.075f ) { Collapse = true; }
					}
				}
				if ( Collapse )
				{
					Out.WorldSpacePos = vec3( 0.0f );
					Out.Normal = float3( 0.0f, 1.0f, 0.0f );
					Out.Tangent = float3( 1.0f, 0.0f, 0.0f );
					Out.Bitangent = float3( 0.0f, 0.0f, 1.0f );
					Out.UV2 = float2( 2.0f, 0.0f );
					Out.Position = float4( 0.0f, 0.0f, -2.0f, 1.0f );
					return Out;
				}

				float3 Rh = MaliangHash3( float3( Epoch, BoltId * 17.0f, 3.0f ), Epoch, BoltId );
				float R1 = Rh.x; float R2 = Rh.y; float R3 = Rh.z;
				float R4 = MaliangHash3( float3( Epoch * 1.7f, BoltId * 13.0f, 9.1f ), BoltId, Epoch ).x;

				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );
				float Side = ( Input.UV0.y > 0.5f ) ? 1.0f : -1.0f;

				float3 LP = ( IsCoreOrb > 0.5f ) ? Input.Position.xyz : ( Input.Position.xyz - Input.Normal.xyz * ( Side * 0.05f ) );
				float3 LN = Input.Normal.xyz;
				#ifdef PDX_MESH_TANGENTS
					float3 LT = Input.Tangent.xyz;
				#else
					float3 LT = ( abs( LN.y ) < 0.99f ) ? MaliangSafeNormalize( cross( float3( 0.0f, 1.0f, 0.0f ), LN ), float3( 1.0f, 0.0f, 0.0f ) ) : float3( 1.0f, 0.0f, 0.0f );
				#endif

				if ( IsCoreOrb < 0.5f )
				{
					float Env = sin( ArcT * 3.14159265f );
					float SnapT = floor( T * 18.0f + BoltId * 23.0f );
					float SegQ  = floor( ArcT * 24.0f + 0.5f );
					float3 JHash = MaliangHash3( float3( SegQ, Epoch, SnapT ), BoltId, R1 ) - 0.5f;
					LP += JHash * ( 2.0f * CrackleAmp * bs * Env );
				}

				float XSign = ( IsCoreOrb > 0.5f ) ? 1.0f : ( ( R3 > 0.5f ) ? 1.0f : -1.0f );
				LP.x *= XSign; LN.x *= XSign; LT.x *= XSign;

				float3 CenterWorld; float3 TangWorld; float3 NormWorld;
				#ifdef MALIANG_HAND_UP
					if ( IsCoreOrb < 0.5f )
					{
						float sph, cph, syh, cyh;
						sincos( ( R2 - 0.5f ) * 1.05f, sph, cph );
						sincos( R1 * 6.2831853f, syh, cyh );
						LP = MaliangRotY( MaliangRotX( LP, cph, sph ), cyh, syh );
						LT = MaliangRotY( MaliangRotX( LT, cph, sph ), cyh, syh );
					}
					float3 HoverOrigin, CamRightH, WorldUpH, CamFwdH;
					MaliangHandFrame( WorldMatrix, HoverOrigin, CamRightH, WorldUpH, CamFwdH, AvgScale );
					CenterWorld = HoverOrigin + ( CamRightH * LP.x + WorldUpH * LP.y + CamFwdH * LP.z ) * AvgScale;
					TangWorld = MaliangSafeNormalize( CamRightH * LT.x + WorldUpH * LT.y + CamFwdH * LT.z, float3( 1.0f, 0.0f, 0.0f ) );
					NormWorld = MaliangSafeNormalize( CamRightH * LN.x + WorldUpH * LN.y + CamFwdH * LN.z, float3( 0.0f, 1.0f, 0.0f ) );
				#else
					float3 Rel = LP - float3( 0.0f, 96.0f * bs, 0.0f );
					float sz, cz, sx, cx, sy, cy;
					sincos( ( R2 - 0.5f ) * 0.42f, sz, cz );
					sincos( ( R4 - 0.5f ) * 0.30f, sx, cx );
					sincos( R1 * 6.2831853f, sy, cy );
					Rel = MaliangRotY( MaliangRotX( MaliangRotZ( Rel, cz, sz ), cx, sx ), cy, sy );
					LT  = MaliangRotY( MaliangRotX( MaliangRotZ( LT,  cz, sz ), cx, sx ), cy, sy );
					LP  = Rel + float3( 0.0f, ( 96.0f + ( R3 - 0.5f ) * 16.0f ) * bs, 0.0f );
					float3x3 W3 = CastTo3x3( WorldMatrix );
					CenterWorld = mul( WorldMatrix, float4( LP, 1.0f ) ).xyz;
					TangWorld = MaliangSafeNormalize( mul( W3, LT ), float3( 1.0f, 0.0f, 0.0f ) );
					NormWorld = MaliangTransformNormalWorld( WorldMatrix, LN );
				#endif

				float3 FinalWorld = CenterWorld;
				if ( IsCoreOrb < 0.5f )
				{
					float3 ViewDir = MaliangSafeNormalize( CameraPosition - CenterWorld, float3( 0.0f, 0.0f, -1.0f ) );
					float3 RibSide = cross( TangWorld, ViewDir );
					float RibLen2 = dot( RibSide, RibSide );
					float3 BoltFb = ( abs( TangWorld.y ) < 0.99f ) ? float3( 0.0f, 1.0f, 0.0f ) : float3( 1.0f, 0.0f, 0.0f );
					RibSide = ( RibLen2 > 1e-6f ) ? ( RibSide * rsqrt( RibLen2 ) ) : MaliangSafeNormalize( cross( TangWorld, BoltFb ), float3( 1.0f, 0.0f, 0.0f ) );
					float HalfW = max( UV1In.y, 0.15f );
					float ReturnFlash = smoothstep( 0.26f, 0.38f, StrikeNorm ) * ( 1.0f - smoothstep( 0.46f, 0.64f, StrikeNorm ) );
					FinalWorld = CenterWorld + RibSide * ( Side * HalfW * lerp( 0.88f, 1.28f, ReturnFlash ) * AvgScale );
				}

				Out.WorldSpacePos = FinalWorld;
				Out.Normal = NormWorld;
				Out.Tangent = TangWorld;
				Out.Bitangent = float3( 0.0f, 1.0f, 0.0f );
				Out.UV2 = float2( StrikeNorm, R4 );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( FinalWorld, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_vortex_shell
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = vec2( 0.0f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float bs = max( ML_CFG_BODY_SCALE, 0.25f );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float3 LP = Input.Position.xyz;
				float3 LN = Input.Normal.xyz;
				#ifdef PDX_MESH_TANGENTS
					float3 LT = Input.Tangent.xyz;
				#else
					float3 LT = float3( 1.0f, 0.0f, 0.0f );
				#endif

				float Dir = 1.0f;

				float ClearMask = 1.0f;
				float ShellMode = 0.0f;
				#ifdef MALIANG_CYCLONE_BATCH
					ShellMode = step( 0.5f, UV1In.y );
					float SpinAng = MaliangWrapPhase( T, Dir * ( 0.230775f * ML_CFG_GLOBAL_VORTEX ) );
					float sR, cR;
					sincos( SpinAng, sR, cR );
					float Wobble = sin( LP.y * ( 0.055f / bs ) - T * 2.8f + UV1In.x * 6.283f ) * ( 2.2f * bs * ML_CFG_GLOBAL_TURBULENCE );
					float2 Rxz = LP.xz;
					float Rl = max( length( Rxz ), 1.0f );
					LP.xz = Rxz * ( max( Rl + Wobble, 36.0f * bs ) / Rl );
					LP = MaliangRotY( LP, cR, sR );
					LN = MaliangRotY( LN, cR, sR );
					LT = MaliangRotY( LT, cR, sR );
					float InFront = 1.0f - smoothstep( -20.0f * bs, 6.0f * bs, LP.z );
					float UpperBody = smoothstep( 88.0f * bs, 134.0f * bs, LP.y );
					float FaceZone = smoothstep( 116.0f * bs, 138.0f * bs, LP.y ) * ( 1.0f - smoothstep( 18.0f * bs, 48.0f * bs, abs( LP.x ) ) );
					ClearMask = ( 1.0f - 0.62f * InFront * UpperBody ) * ( 1.0f - 0.98f * InFront * FaceZone );
				#else
					#if defined( MALIANG_VORTEX_CY )
						float VortexCY = MALIANG_VORTEX_CY * bs;
					#else
						float VortexCY = 112.0f * bs;
					#endif
					float SpinAng = MaliangWrapPhase( T, Dir * ( 0.167113f * ML_CFG_GLOBAL_VORTEX ) );
					float sR, cR;
					sincos( SpinAng, sR, cR );
					float3 Rel = LP - float3( 0.0f, VortexCY, 0.0f );
					float2 Rxy = float2( Rel.x * cR - Rel.y * sR, Rel.x * sR + Rel.y * cR );
					float Flutter = sin( Input.UV0.x * 12.566f - T * 2.6f + UV1In.x * 5.0f ) * ( 1.8f * bs * ML_CFG_GLOBAL_TURBULENCE );
					LP = float3( Rxy.x, VortexCY + Rxy.y, Rel.z + Flutter );
					LN = float3( LN.x * cR - LN.y * sR, LN.x * sR + LN.y * cR, LN.z );
					LT = float3( LT.x * cR - LT.y * sR, LT.x * sR + LT.y * cR, LT.z );
				#endif

				float3 WorldPos = mul( WorldMatrix, float4( LP, 1.0f ) ).xyz;
				Out.WorldSpacePos = WorldPos;
				Out.Normal = MaliangTransformNormalWorld( WorldMatrix, LN );
				Out.Tangent = LP;
				Out.Bitangent = float3( ShellMode, 0.0f, 0.0f );
				Out.UV2 = float2( saturate( ClearMask ), UV1In.x );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( WorldPos, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_flame_tongue
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				#ifdef PDX_MESH_UV1
					float2 UV1In = MaliangRecoverUV1( Input.UV1, Input.UV0 );
				#else
					float2 UV1In = float2( 0.0f, 0.0f );
				#endif
				Out.UV0 = Input.UV0;
				Out.UV1 = UV1In;
				Out.InstanceIndex = Input.InstanceIndices.y;

				float T = MaliangTime() * ML_CFG_FLAME_SPEED * ML_CFG_GLOBAL_SPEED;
				float bs = max( ML_CFG_BODY_SCALE, 0.25f );
				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );

				float h = saturate( Input.UV0.y );
				float TongueId = UV1In.x;
				float Layer = saturate( UV1In.y );
				float WhipW = MaliangSafePow( h, 1.32f );

				float3 LP = Input.Position.xyz;
				float3 LN = MaliangSafeNormalize( Input.Normal.xyz, float3( 0.0f, 1.0f, 0.0f ) );

				#ifdef MALIANG_BODY_FIRE
					float TurbAmp = ( 7.8f + 5.2f * Layer ) * bs * ML_CFG_GLOBAL_TURBULENCE;
					float WindLean = ML_CFG_PHYS_WIND_X * 0.42f * bs;
					float FreqS = 0.075f / bs;
					float ScrollSpd = 2.6f;
				#elif defined( MALIANG_TORCH_FIRE )
					float TurbAmp = ( 2.35f + 1.45f * Layer ) * ML_CFG_GLOBAL_TURBULENCE;
					float WindLean = ML_CFG_PHYS_WIND_X * 0.16f;
					float FreqS = 0.24f;
					float ScrollSpd = 4.4f;
				#else
					float TurbAmp = ( 1.85f + 1.15f * Layer ) * ML_CFG_GLOBAL_TURBULENCE;
					float WindLean = ML_CFG_PHYS_WIND_X * 0.12f;
					float FreqS = 0.30f;
					float ScrollSpd = 4.0f;
				#endif

				float3 SampleP = LP * FreqS + float3( TongueId * 7.3f, -T * ScrollSpd, TongueId * 5.1f );
				float3 Curl1 = MaliangBeltramiCurl3D( SampleP * 10.5f, T * 1.45f );
				float3 Curl2 = MaliangBeltramiCurl3DRot( SampleP * 22.0f + float3( 3.7f, -T * 2.3f, 1.9f ), T * 2.4f ) * 0.42f;
				float3 Disp = ( Curl1 + Curl2 ) * ( TurbAmp * WhipW );
				Disp.x += WindLean * WhipW * ( 0.72f + 0.28f * sin( T * 3.1f + TongueId * 9.0f ) );
				Disp.y += abs( Curl1.y ) * ( TurbAmp * 0.32f * WhipW );
				LP += Disp;

				float FaceMask = 1.0f;
				#ifdef MALIANG_BODY_FIRE
					float ShieldGF;
					LP = MaliangApplyShieldDeflect( LP, 0.0f, ShieldGF );
					float3 WorldPos = mul( WorldMatrix, float4( LP, 1.0f ) ).xyz;
					float3 HeadWorldF = mul( WorldMatrix, float4( 0.0f, 156.0f * bs, -2.0f * bs, 1.0f ) ).xyz;
					FaceMask = MaliangFaceFrustumAvoid( WorldPos, HeadWorldF, 22.0f * bs * AvgScale, ML_CFG_FACE_AVOID_STRENGTH );
					float3 WN = MaliangTransformNormalWorld( WorldMatrix, LN );
				#elif defined( MALIANG_TORCH_FIRE )
					float3 TorchWorld = mul( WorldMatrix, float4( 0.0f, 0.0f, 0.0f, 1.0f ) ).xyz;
					float3 CamToTorch = CameraPosition - TorchWorld;
					float3 CamFwdT = MaliangSafeNormalize( float3( CamToTorch.x, 0.0f, CamToTorch.z ), float3( 0.0f, 0.0f, -1.0f ) );
					float3 WorldUpT = float3( 0.0f, 1.0f, 0.0f );
					float3 CamRightT = MaliangSafeNormalize( cross( WorldUpT, CamFwdT ), float3( 1.0f, 0.0f, 0.0f ) );
					float3 WorldPos = TorchWorld + ( CamRightT * LP.x + WorldUpT * LP.y + CamFwdT * LP.z ) * AvgScale;
					float3 WN = MaliangSafeNormalize( CamRightT * LN.x + WorldUpT * LN.y + CamFwdT * LN.z, float3( 0.0f, 1.0f, 0.0f ) );
				#else
					float3 HoverOrigin, CamRightH, WorldUpH, CamFwdH;
					MaliangHandFrame( WorldMatrix, HoverOrigin, CamRightH, WorldUpH, CamFwdH, AvgScale );
					float3 WorldPos = HoverOrigin + ( CamRightH * LP.x + WorldUpH * LP.y + CamFwdH * LP.z ) * AvgScale;
					float3 WN = MaliangSafeNormalize( CamRightH * LN.x + WorldUpH * LN.y + CamFwdH * LN.z, float3( 0.0f, 1.0f, 0.0f ) );
				#endif

				Out.WorldSpacePos = WorldPos;
				Out.Normal = WN;
				Out.Tangent = LP;
				Out.Bitangent = float3( TongueId, Layer, FaceMask );
				Out.UV2 = float2( h, FaceMask );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( WorldPos, 1.0f ) );
				return Out;
			}
		]]
	}

	MainCode VS_maliang_vol_proxy
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_MALIANG"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_MALIANG Out;
				Out.UV0 = Input.UV0;
				#ifdef PDX_MESH_UV1
					Out.UV1 = Input.UV1;
				#else
					Out.UV1 = vec2( 0.0f );
				#endif
				Out.UV2 = vec2( 0.0f );
				Out.InstanceIndex = Input.InstanceIndices.y;

				float4x4 WorldMatrix = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				float AvgScale = MaliangAvgScale( WorldMatrix );
				float3 LP = Input.Position.xyz;
				float3 WorldPos = mul( WorldMatrix, float4( LP, 1.0f ) ).xyz;

				float3 CamLocal = MaliangInverseWorldPos( WorldMatrix, CameraPosition );
				float3 KeyWorld = normalize( float3( 0.36f, 0.82f, -0.44f ) );
				float3 KeyLocal = MaliangSafeNormalize( MaliangInverseWorldDir( WorldMatrix, KeyWorld ), KeyWorld );
				float3 BoneShift = MaliangSampleLiveBodyShift( Input.InstanceIndices.x );

				Out.WorldSpacePos = WorldPos;
				Out.Tangent = LP;
				Out.Bitangent = CamLocal;
				Out.Normal = KeyLocal;
				Out.UV1 = BoneShift.xy;
				Out.UV2 = float2( max( ZNear / max( AvgScale, 0.01f ), 0.05f ), BoneShift.z );
				Out.Position = FixProjectionAndMul( ViewProjectionMatrix, float4( WorldPos, 1.0f ) );
				return Out;
			}
		]]
	}
}

PixelShader =
{
	MainCode PS_maliang_vfx_3d
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				#ifdef MALIANG_SPIRIT_FLOW
					float2 SUV = float2( Input.UV0.x - MaliangWrapScroll( T, 0.50f ), Input.UV0.y );
				#else
					float2 SUV = Input.UV0;
				#endif
				float2 dSUVdx = ddx_fine( SUV );
				float2 dSUVdy = ddy_fine( SUV );
				float4 Diff = PdxTex2DGrad( DiffuseMap, SUV, dSUVdx, dSUVdy );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );

				#ifdef MALIANG_SPIRIT_UNLIT
					float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
					if ( dot( N, V ) < 0.0f ) { N = -N; }
					float NdotV = saturate( dot( N, V ) );
					float Rim = ( 1.0f - NdotV ) * ( 1.0f - NdotV );
					float3 Prism = MaliangPrismRimFast( NdotV, Diff.rgb, 0.42f );
					float3 HotRim = lerp( Diff.rgb, float3( 1.0f, 0.98f, 0.90f ), 0.44f ) * ( Rim * 1.45f ) + Prism;
					float3 FinalRGB = MaliangToneGuard( ( Diff.rgb * 0.76f + HotRim ) * ( 1.54f * Input.UV2.x * ML_CFG_GLOBAL_GLOW ), 0.85f, 2.00f, 0.10f );
					float VolAlpha = lerp( 0.42f, 0.96f, saturate( Rim * 1.35f ) ) * 0.92f;
					float Alpha = MaliangApplyOpacity( saturate( Diff.a * VolAlpha * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.01f );
					return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
				#else
					float4 Props = PdxTex2DGrad( PropertiesMap, SUV, dSUVdx, dSUVdy );
					float3 TS = UnpackRRxGNormal( PdxTex2DGrad( NormalMap, SUV, dSUVdx, dSUVdy ) );
					float3 T0 = MaliangSafeNormalize( Input.Tangent, float3( 1.0f, 0.0f, 0.0f ) );
					float3 B0 = MaliangSafeNormalize( Input.Bitangent, float3( 0.0f, 1.0f, 0.0f ) );
					float3 N0 = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 0.0f, 1.0f ) );
					float3 N = MaliangSafeNormalize( N0 * TS.z + T0 * TS.x + B0 * TS.y, N0 );
					#if defined( MALIANG_DRAGON_PBR ) || defined( MALIANG_SPIRIT_PBR ) || defined( MALIANG_VS_LEAF )
						if ( dot( N, V ) < 0.0f )
						{
							N = -N;
							N0 = -N0;
						}
					#endif
					float NdotV = saturate( dot( N, V ) ) + 1e-5f;

					#ifdef MALIANG_DRAGON_PBR
						float3 TSMacro = UnpackRRxGNormal( PdxTex2DBias( NormalMap, SUV, 2.2f ) );
						float Roughness = clamp( Props.a, 0.32f, 0.90f );
						float SpecRaw   = min( Props.g, 0.22f );
						float Metalness = saturate( Props.b );
					#elif defined( MALIANG_SNOW_CRYSTAL )
						float3 TSMacro = TS;
						float Roughness = 0.14f;
						float SpecRaw   = 0.88f;
						float Metalness = 0.08f;
					#else
						float3 TSMacro = TS;
						float Roughness = saturate( Props.a );
						float SpecRaw   = Props.g;
						float Metalness = saturate( Props.b );
					#endif

					float MicroAO, SpecAO, ConvexEdge;
					MaliangComputeMicroGeoAndSpecAA( TS, TSMacro, N, Input.WorldSpacePos, NdotV, Roughness, MicroAO, SpecAO, ConvexEdge );

					#ifdef MALIANG_SNOW_CRYSTAL
						float3 Albedo = float3( 0.80f, 0.93f, 1.00f );
					#else
						float3 Albedo = Diff.rgb;
					#endif
					#ifdef MALIANG_DRAGON_PBR
						float BronzeMask = smoothstep( 0.30f, 0.72f, Metalness );
						float GrooveMask = saturate( ( 1.0f - MicroAO ) * 2.2f ) * BronzeMask;
						Albedo = lerp( Albedo, Albedo * float3( 0.72f, 0.80f, 0.74f ), GrooveMask * 0.28f );
						Albedo = lerp( Albedo, Albedo * float3( 1.06f, 0.98f, 0.86f ), ConvexEdge * 0.16f * BronzeMask );
					#endif

					SMaterialProperties Mat = GetMaterialProperties( Albedo, N, Roughness, SpecRaw, Metalness );
					SLightingProperties LP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );

					SMaliangSurface S;
					S.WorldPos = Input.WorldSpacePos; S.N = N; S.GeoN = N0; S.T = T0; S.BSign = ( dot( cross( N, T0 ), B0 ) < 0.0f ) ? -1.0f : 1.0f; S.V = V;
					S.NdotV = NdotV; S.Roughness = Roughness; S.Alpha = Mat._Roughness; S.Metalness = Metalness;
					S.BaseColor = Albedo; S.F0 = Mat._SpecularColor;
					S.MicroAO = MicroAO; S.SpecAO = SpecAO; S.ConvexEdge = ConvexEdge; S.BrdfLut = vec4( 0.0f );
					S.ThinFilmF = vec3( 0.0f ); S.ThinFilmW = 0.0f;
					S.CoatW = 0.0f; S.CoatR = 0.16f;

					S.BrdfLut = MaliangSampleBrdfLut( S.NdotV, S.Roughness );
					float DirectMsScale = min( 1.0f / max( saturate( S.BrdfLut.r + S.BrdfLut.g ), 0.16f ) - 1.0f, 1.35f );

					#ifdef MALIANG_DRAGON_PBR
						float SssStr = 0.0f; float SssTh = 0.0f;
					#elif defined( MALIANG_SPIRIT_PBR )
						float SssStr = 0.55f; float SssTh = Props.r;
					#else
						float SssStr = ( Metalness < 0.25f ) ? 0.65f : 0.0f; float SssTh = Props.r;
					#endif

					float3 IblTotal, RawDiffRad;
					MaliangEvalUnifiedIBL( S, IblTotal, RawDiffRad );

					float3 DirectL = vec3( 0.0f );
					float3 KeyDir, KeyCol;
					float KeyShadow;
					MaliangEvalDirectLights( S, LP._ToLightDir, LP._LightIntensity, LP._ShadowTerm, RawDiffRad, DirectMsScale, SssTh, Albedo, SssStr, DirectL, KeyDir, KeyCol, KeyShadow );
					if ( SssStr > 0.01f && SssTh > 0.01f )
					{
						DirectL += RawDiffRad * ( 0.45f * SssStr * SssTh ) * Albedo;
					}

					#ifdef MALIANG_DRAGON_PBR
						float Rim = ( 1.0f - NdotV ) * ( 1.0f - NdotV ) * ( 1.0f - NdotV );
						float3 GoldRim = Albedo * float3( 1.15f, 0.82f, 0.28f ) * ( Rim * 0.24f * ( 0.40f + 0.60f * BronzeMask ) );
						float3 Emissive = Albedo * float3( 1.35f, 0.92f, 0.32f ) * ( saturate( Props.r ) * 1.15f * ML_CFG_GLOBAL_GLOW );
						float3 Color = ( IblTotal * 0.88f + DirectL * 0.86f ) * ( 0.92f + 0.08f * Input.UV2.x ) + GoldRim + Emissive;
						Color = MaliangToneGuard( Color, 0.72f, 1.38f, 0.0f );
						float Alpha = MaliangApplyOpacity( 1.0f, Input.Position.xy, Input.InstanceIndex );
						return MaliangPackOutput( float4( Color, Alpha ), float4( Albedo * 0.10f, 1.0f ) );
					#elif defined( MALIANG_SPIRIT_PBR )
						float Rim = ( 1.0f - NdotV ) * ( 1.0f - NdotV );
						float FilmN = PdxTex2DGrad( MaliangNoiseLUT, SUV * 2.5f + T * float2( 0.04f, -0.03f ), dSUVdx * 2.5f, dSUVdy * 2.5f ).r;
						float2 CausticN = MaliangSampleCurlCloud( MaliangNoiseLUT, SUV * 2.4f + float2( T * 0.08f, -T * 0.06f ), SUV * 3.8f - float2( T * 0.05f, T * 0.09f ), 0.14f );
						float cAvg = saturate( CausticN.x * 0.6f + CausticN.y * 0.4f );
						float CausticVeins = ( cAvg * cAvg * sqrt( cAvg ) ) * ( 0.35f + 0.65f * Rim );
						float3 AiryIrid = MaliangSampleAiryDielectric( 330.0f + 220.0f * FilmN, NdotV );
						float3 SpiritRim = lerp( Albedo, AiryIrid * 1.35f, 0.28f ) * ( Rim * 0.55f ) + Albedo * ( Props.r * 0.30f + CausticVeins * 0.28f ) + MaliangPrismRimFast( NdotV, Albedo, 0.14f );
						#ifdef MALIANG_LOTUS_BREATHE
							float3 BeerJ = MaliangSampleJadeBeer( lerp( 0.28f, 1.15f, NdotV ), 0.72f );
							float sFoot = max( length( dSUVdx ), length( dSUVdy ) );
							float3 LotusW = MaliangJadeInteriorPrepass( S, SUV, sFoot, Albedo, BeerJ, saturate( 1.0f - Metalness * 3.0f ), 1.0f - smoothstep( 0.20f, 0.72f, Roughness ) );
							float lotusFwd = MaliangAtomHGPhase( dot( S.V, -KeyDir ), 0.52f, -0.15f, 0.78f ) * 3.14159265f;
							SpiritRim += LotusW * ( RawDiffRad + KeyCol * ( lotusFwd * 0.55f * lerp( 0.35f, 1.0f, KeyShadow ) ) );
						#endif
						float3 Color = MaliangToneGuard( ( IblTotal + DirectL + SpiritRim ) * Input.UV2.x * ML_CFG_GLOBAL_GLOW, 0.78f, 1.55f, 0.04f );
						float Alpha = MaliangApplyOpacity( saturate( 0.96f * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
						return MaliangPackOutput( float4( Color, Alpha ), vec4( 0.0f ) );
					#else
						float Rim = ( 1.0f - NdotV ) * ( 1.0f - NdotV );
						#ifdef MALIANG_SNOW_CRYSTAL
							float3 IcePrism = MaliangPrismRimFast( NdotV, Albedo, 0.68f ) + float3( 0.56f, 0.84f, 1.00f ) * ( Rim * 0.72f + ConvexEdge * 0.38f );
							float3 Color = MaliangToneGuard( ( IblTotal * 1.25f + DirectL * 1.30f + IcePrism ) * ML_CFG_GLOBAL_GLOW, 0.82f, 1.72f, 0.02f );
							float Alpha = MaliangApplyOpacity( saturate( Input.UV2.x * ( 0.72f + 0.26f * Rim ) * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
							clip( Alpha - 0.015f );
							return MaliangPackOutput( float4( Color, Alpha ), vec4( 0.0f ) );
						#else
							float EmissiveMask = ( Metalness > 0.25f ) ? Props.r : ( Props.r * 0.16f );
							float3 QiGlow = Albedo * ( EmissiveMask * 0.80f + Rim * 0.32f ) * Input.UV2.x * ML_CFG_GLOBAL_GLOW;
							float3 Color = MaliangToneGuard( IblTotal + DirectL + QiGlow, 0.72f, 1.42f, 0.0f );
							#ifdef MALIANG_VS_LEAF
								float Alpha = MaliangApplyOpacity( saturate( Diff.a * Input.UV2.x * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
								clip( Alpha - 0.015f );
								return MaliangPackOutput( float4( Color, Alpha ), vec4( 0.0f ) );
							#else
								float Alpha = MaliangApplyOpacity( 1.0f, Input.Position.xy, Input.InstanceIndex );
								return MaliangPackOutput( float4( Color, Alpha ), float4( Albedo * 0.12f, 1.0f ) );
							#endif
						#endif
					#endif
				#endif
			}
		]]
	}

	MainCode PS_maliang_uv_fx
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;

				#ifdef MALIANG_FX_BACKDROP
					#ifdef MALIANG_ROT_CCW
						float RotSpeed = -0.075f;
					#else
						float RotSpeed = 0.080f;
					#endif
					float2 Centered = Input.UV0 - float2( 0.5f, 0.5f );
					float Radius = length( Centered ) * 2.0f;
					float RadialMask = 1.0f - smoothstep( 0.84f, 0.99f, Radius );
					float Sa, Ca;
					sincos( MaliangWrapPhase( T, RotSpeed * 0.1591549f ), Sa, Ca );
					float2 RotUV = float2( Centered.x * Ca - Centered.y * Sa, Centered.x * Sa + Centered.y * Ca ) + float2( 0.5f, 0.5f );
					float2 RadDir = ( dot( Centered, Centered ) > 1e-8f ) ? ( Centered * rsqrt( dot( Centered, Centered ) ) ) : float2( 1.0f, 0.0f );
					float DispAmt = 0.0045f * saturate( Radius * Radius );
					float4 Tex = PdxTex2D( DiffuseMap, saturate( RotUV ) );
					float TexR = PdxTex2D( DiffuseMap, saturate( RotUV + RadDir * DispAmt ) ).r;
					float TexB = PdxTex2D( DiffuseMap, saturate( RotUV - RadDir * DispAmt ) ).b;
					clip( RadialMask - 0.005f );
					float3 PrismTex = lerp( Tex.rgb, float3( TexR, Tex.g, TexB ), 0.42f );
					float Pulse = 0.90f + 0.10f * sin( T * 2.4f );
					float Alpha = MaliangApplyOpacity( saturate( Tex.a * RadialMask * 0.90f * Pulse * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.008f );
					return MaliangPackOutput( float4( MaliangToneGuard( PrismTex * ( 1.28f * ML_CFG_GLOBAL_GLOW ), 0.85f, 2.00f, 0.10f ), Alpha ), vec4( 0.0f ) );
				#elif defined( MALIANG_FX_RING )
					#ifdef MALIANG_ROT_CCW
						float Speed = -0.024f;
					#else
						float Speed = 0.024f;
					#endif
					float4 Tex = PdxTex2D( DiffuseMap, float2( Input.UV0.x - MaliangWrapScroll( T, Speed ), Input.UV0.y ) );
					float Pulse = 0.93f + 0.07f * sin( T * 2.1f );
					float Alpha = MaliangApplyOpacity( saturate( Tex.a * 0.27f * Pulse * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.008f );
					return MaliangPackOutput( float4( Tex.rgb * ( 1.16f * ML_CFG_GLOBAL_GLOW ), Alpha ), vec4( 0.0f ) );
				#elif defined( MALIANG_FX_TRAIL )
					float EdgeU = smoothstep( 0.0f, 0.10f, Input.UV0.x ) * ( 1.0f - smoothstep( 0.86f, 1.0f, Input.UV0.x ) );
					float EdgeV = smoothstep( 0.0f, 0.22f, Input.UV0.y ) * ( 1.0f - smoothstep( 0.78f, 1.0f, Input.UV0.y ) );
					float2 Warp = ( PdxTex2D( MaliangNoiseLUT, float2( Input.UV0.x * 1.8f - MaliangWrapScroll( T, 0.25f ), Input.UV0.y * 1.4f + MaliangWrapScroll( T, 0.18f ) ) ).ba - 0.5f ) * 0.09f;
					float4 Tex = PdxTex2D( DiffuseMap, float2( Input.UV0.x - MaliangWrapScroll( T, 0.38f ), Input.UV0.y ) + Warp );
					float Pulse = 0.86f + 0.14f * sin( T * 2.6f + Input.UV0.x * 12.0f );
					float Alpha = MaliangApplyOpacity( saturate( Tex.a * EdgeU * EdgeV * 0.62f * Pulse * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.008f );
					return MaliangPackOutput( float4( MaliangToneGuard( Tex.rgb * ( 1.52f * ML_CFG_GLOBAL_GLOW ), 0.85f, 1.95f, 0.10f ), Alpha ), vec4( 0.0f ) );
				#else
					float2 C = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
					float R = length( C );
					float SoftOuter = 1.0f - smoothstep( 0.86f, 1.02f, R );
					float4 Tex = PdxTex2D( DiffuseMap, Input.UV0 );
					clip( SoftOuter - 0.005f );
					float sw = saturate( sin( Input.UV0.y * 8.0f - T * 1.25f ) );
					float sw2 = sw * sw;
					float Pulse = 0.88f + 0.22f * ( sw2 * sw2 );
					float3 Prism = MaliangPrismRimFast( saturate( 1.0f - R * 0.55f ), Tex.rgb, 0.20f );
					float Alpha = MaliangApplyOpacity( saturate( Tex.a * 0.85f * SoftOuter * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.01f );
					return MaliangPackOutput( float4( MaliangToneGuard( ( Tex.rgb * ( 1.44f * Pulse ) + Prism ) * ML_CFG_GLOBAL_GLOW, 0.85f, 1.95f, 0.10f ), Alpha ), vec4( 0.0f ) );
				#endif
			}
		]]
	}

	MainCode PS_maliang_veil_cloud
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float NoVAbs = abs( dot( N, V ) );
				float ViewSoft = smoothstep( 0.14f, 0.56f, NoVAbs );
				ViewSoft *= ViewSoft;

				#ifdef MALIANG_RADIAL_QI
					float2 C = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
					float R2 = dot( C, C );
					clip( 1.0f - R2 );
					float R = sqrt( R2 );
					float Ang = MaliangSafeAtan2( C.y, C.x );

					float OuterFade = exp( -R2 * 2.35f ) * ( 1.0f - smoothstep( 0.22f, 1.0f, R ) );
					float CoreHalo  = exp( -R2 * 6.5f ) * 0.62f;

					float LayerOff = Input.UV1.x * 0.37f;
					float uAng = frac( Ang * 0.1591549f + LayerOff );
					float rFlow = R * 0.62f - MaliangWrapScroll( T, 0.26f );
					float2 CloudPolar = MaliangSampleVolume3DLod0(
						MaliangNoiseLUT,
						float3( uAng * 2.0f, rFlow + LayerOff, T * 0.36f + LayerOff * 4.0f ),
						0.18f * ML_CFG_GLOBAL_TURBULENCE
					);
					float2 CoreN = PdxTex2DLod0( MaliangNoiseLUT, Input.UV0 * 1.6f - float2( MaliangWrapScroll( T, 0.08f ), MaliangWrapScroll( T, 0.11f ) ) + LayerOff ).rg;
					float2 Cloud = lerp( CoreN, CloudPolar, smoothstep( 0.04f, 0.28f, R ) );
					float Stream = smoothstep( 0.24f, 0.80f, Cloud.x * 0.58f + Cloud.y * 0.42f );

					float3 NBCol = PdxTex2DLod0( DiffuseMap, float2( frac( uAng + Cloud.x * 0.15f ), frac( R * 0.50f - MaliangWrapScroll( T, 0.18f ) ) ) ).rgb;
					float gr0 = saturate( Cloud.y * 1.18f - 0.24f );
					float GoldRay = ( gr0 * gr0 * sqrt( gr0 ) ) * ( 0.35f + 0.80f * exp( -R2 * 3.2f ) );
					float3 QiCol = lerp( float3( 0.38f, 0.08f, 0.82f ), float3( 0.68f, 0.26f, 0.98f ), Cloud.x ) * ( 0.68f + 0.52f * NBCol );
					QiCol = lerp( QiCol, float3( 1.00f, 0.84f, 0.40f ), saturate( GoldRay * 0.78f ) );

					float HeadSoft = MaliangHeadAvoidFade( Input.Tangent, 1.0f, ML_CFG_SDF_SOFTNESS );
					float Alpha = MaliangApplyOpacity( saturate( ( Stream * 0.88f + CoreHalo * 0.50f ) * OuterFade * HeadSoft * 0.28f * ViewSoft * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.006f );
					return MaliangPackOutput( float4( MaliangToneGuard( QiCol * ( 1.18f * ML_CFG_GLOBAL_GLOW ), 0.85f, 1.75f, 0.08f ), Alpha ), vec4( 0.0f ) );
				#else
					float eu = saturate( sin( Input.UV0.x * 3.14159265f ) );
					float ev = saturate( sin( Input.UV0.y * 3.14159265f ) );
					float VeilMask = ( eu * eu ) * ( ev * ev );
					clip( VeilMask - 0.005f );
					float LayerId = Input.UV1.x;
					float SpdMul = 0.72f + 0.65f * LayerId;
					float SoftBody = MaliangSoftBodyFade( Input.Tangent, 1.0f, ML_CFG_SDF_SOFTNESS );

					#ifdef MALIANG_AURORA
						float2 uv1 = float2( Input.UV0.x * 1.45f - MaliangWrapScroll( T, 0.085f * SpdMul ) + LayerId * 0.37f, Input.UV0.y * 0.65f - MaliangWrapScroll( T, 0.045f ) );
						float2 c2 = MaliangSampleVolume3DLod0( MaliangNoiseLUT, float3( uv1, T * 0.32f + LayerId * 5.0f ), 0.18f * ML_CFG_GLOBAL_TURBULENCE );
						float Dens = smoothstep( 0.24f, 0.82f, c2.x * 0.62f + c2.y * 0.38f );
						float3 Col = PdxTex2DLod0( DiffuseMap, float2( Input.UV0.x * 1.15f + c2.x * 0.22f - MaliangWrapScroll( T, 0.05f ), Input.UV0.y * 0.9f + c2.y * 0.18f ) ).rgb * ( 0.88f + 0.36f * c2.y );
						float AlphaMult = 0.54f; float Boost = 1.40f;
					#else
						float2 uv1 = float2( Input.UV0.x * 0.85f - MaliangWrapScroll( T, 0.115f * SpdMul ) + LayerId * 0.29f, Input.UV0.y * 1.35f + sin( Input.UV0.x * 5.0f - T * 0.55f ) * 0.08f );
						float2 c2 = MaliangSampleVolume3DLod0( MaliangNoiseLUT, float3( uv1, T * 0.30f + LayerId * 4.0f ), 0.16f * ML_CFG_GLOBAL_TURBULENCE );
						float Dens = smoothstep( 0.26f, 0.82f, c2.x * 0.64f + c2.y * 0.36f );
						float3 NB = PdxTex2DLod0( DiffuseMap, float2( Input.UV0.x * 1.05f - MaliangWrapScroll( T, 0.06f ) + c2.x * 0.16f, Input.UV0.y * 0.9f + c2.y * 0.14f ) ).rgb;
						float3 Col = lerp( float3( 0.78f, 0.90f, 0.93f ), float3( 0.98f, 1.00f, 1.00f ), saturate( c2.y * 0.85f + 0.18f ) ) * ( 0.58f + 0.50f * NB );
						float AlphaMult = 0.42f; float Boost = 1.22f;
					#endif

					float SunCos = dot( -V, normalize( float3( 0.36f, 0.82f, -0.44f ) ) );
					float HgPhase = lerp( 0.86f, 1.24f, saturate( MaliangAtomHGPhase( SunCos, ML_CFG_VOLUME_HG_G, -0.22f, 0.75f ) * 1.35f ) );
					float Alpha = MaliangApplyOpacity( saturate( Dens * VeilMask * ViewSoft * SoftBody * AlphaMult * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.008f );
					return MaliangPackOutput( float4( MaliangToneGuard( Col * ( Boost * HgPhase * ML_CFG_GLOBAL_GLOW ), 0.82f, 1.55f, 0.06f ), Alpha ), vec4( 0.0f ) );
				#endif
			}
		]]
	}

	MainCode PS_maliang_lightning
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float StrikeNorm = Input.UV2.x;
				float BoltSeed   = Input.UV2.y;
				float IsCoreOrb  = step( 0.96f, Input.UV1.x );
				float ArcT       = saturate( Input.UV0.x );

				if ( StrikeNorm >= 0.995f && IsCoreOrb < 0.5f )
				{
					clip( -1.0f );
				}

				float3 VioletDeep  = float3( 0.40f, 0.10f, 0.92f );
				float3 VioletElec  = float3( 0.64f, 0.28f, 1.00f );
				float3 ThunderGold = float3( 1.00f, 0.80f, 0.30f );
				float3 WhiteGold   = float3( 1.00f, 0.98f, 0.90f );
				float GoldMix      = smoothstep( 0.32f, 0.82f, BoltSeed );

				if ( IsCoreOrb > 0.5f )
				{
					float IsHalo = step( 0.5f, Input.UV1.y );
					float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
					float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
					float NdotV = saturate( abs( dot( N, V ) ) );
					float Pulse = 0.78f + 0.26f * sin( T * 8.5f ) * cos( T * 5.1f );
					float N2 = NdotV * NdotV;
					float3 OrbCol = lerp(
						lerp( VioletElec, WhiteGold * 1.75f, N2 * sqrt( NdotV ) ),
						lerp( VioletDeep, ThunderGold, NdotV * sqrt( NdotV ) * 0.55f ),
						IsHalo
					);
					float Alpha = MaliangApplyOpacity( saturate( lerp( N2 * 0.92f, N2 * 0.44f, IsHalo ) * Pulse * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.01f );
					return MaliangPackOutput( float4( MaliangToneGuard( OrbCol * ( 1.48f * Pulse * ML_CFG_GLOBAL_GLOW ), 0.85f, 2.10f, 0.10f ), Alpha ), vec4( 0.0f ) );
				}

				float ArcMask = 1.0f;
				float LeaderHot = 0.0f;
				float StrikeInt = 1.0f;
				if ( StrikeNorm < 0.30f )
				{
					float p1 = saturate( StrikeNorm / 0.30f );
					float VisTip = MaliangSafePow( p1, 0.75f );
					ArcMask = 1.0f - smoothstep( VisTip - 0.048f, VisTip + 0.032f, ArcT );
					float dt = ( ArcT - VisTip ) * 20.833f;
					LeaderHot = exp( -dt * dt ) * 1.65f;
					StrikeInt = 0.84f + 0.36f * p1;
				}
				else if ( StrikeNorm < 0.52f )
				{
					float p2 = saturate( ( StrikeNorm - 0.30f ) / 0.22f );
					float DoublePulse = 0.76f + 0.42f * sin( p2 * 9.424778f );
					float dt = ( ArcT - ( 1.0f - p2 ) ) * 9.091f;
					LeaderHot = exp( -dt * dt ) * 0.95f;
					StrikeInt = 1.10f * DoublePulse + 0.35f;
				}
				else
				{
					float p3 = saturate( ( StrikeNorm - 0.52f ) / 0.48f );
					float PruneTip = 1.0f - smoothstep( 0.0f, 1.0f, MaliangSafePow( p3, 0.86f ) );
					ArcMask = 1.0f - smoothstep( PruneTip - 0.062f, PruneTip + 0.042f, ArcT );
					float dt = ( ArcT - PruneTip ) * 16.667f;
					LeaderHot = exp( -dt * dt ) * 0.88f * ( 1.0f - p3 * 0.55f );
					StrikeInt = lerp( 1.05f, 0.26f, p3 );
				}
				clip( ArcMask - 0.005f );

				float2 NoiseS = PdxTex2DLod0( MaliangNoiseLUT, float2( ArcT * 3.8f - MaliangWrapScroll( T, 3.2f ) + BoltSeed, Input.UV0.y * 0.65f + MaliangWrapScroll( T, 1.4f ) ) ).rg;
				float d = abs( Input.UV0.y - 0.5f ) * 2.0f;
				float dw = abs( d + ( NoiseS.r - 0.5f ) * 0.16f );
				float dw2 = dw * dw;

				float CoreFil   = exp( -dw2 * 62.0f );
				float InnerGlow = exp( -dw2 * 9.5f );
				float OuterAura = exp( -d * d * 2.25f ) * ( 1.0f - smoothstep( 0.20f, 1.0f, d ) );

				float3 SheathCol = lerp( VioletElec, ThunderGold, GoldMix * 0.78f + NoiseS.g * 0.20f );
				float3 CoreTint  = lerp( float3( 0.94f, 0.96f, 1.00f ), WhiteGold, 0.58f + 0.42f * GoldMix );
				float3 BoltRGB = VioletDeep * ( OuterAura * 0.62f ) + SheathCol * ( InnerGlow * 1.15f ) + CoreTint * ( CoreFil * ( 2.25f + LeaderHot * 0.95f ) );

				float TipFade = smoothstep( 0.0f, 0.03f, ArcT ) * ( 1.0f - smoothstep( 0.95f, 1.0f, ArcT ) );
				float Alpha = MaliangApplyOpacity( saturate( ( CoreFil * 1.05f + InnerGlow * 0.58f + OuterAura * 0.30f ) * ArcMask * lerp( 0.55f, 1.0f, TipFade ) * saturate( StrikeInt * 1.10f ) * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );
				return MaliangPackOutput( float4( MaliangToneGuard( BoltRGB * ( StrikeInt * ML_CFG_GLOBAL_GLOW ), 0.85f, 2.20f, 0.10f ), Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_eye_vfx
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;

				#ifdef MALIANG_EYE_WISP
					float u = saturate( Input.UV0.x );
					float dv = abs( Input.UV0.y - 0.5f ) * 2.0f;
					float Ph = Input.UV1.x;

					float RootIn = smoothstep( 0.0f, 0.22f, u );
					float InvU = 1.0f - u;
					float TipOut = InvU * InvU;
					float HalfW  = lerp( 0.88f, 0.08f, MaliangSafePow( u, 0.76f ) );

					float2 w1 = float2( u * 1.75f - MaliangWrapScroll( T, 1.05f ) + Ph, Input.UV0.y * 1.15f + Ph * 0.7f );
					float2 w2 = float2( u * 2.80f - MaliangWrapScroll( T, 1.55f ) - Ph * 0.4f, Input.UV0.y * 1.90f + Ph );
					float2 c2 = MaliangSampleCurlCloud( MaliangNoiseLUT, w1, w2, 0.20f * ML_CFG_GLOBAL_TURBULENCE );
					float rB = dv / max( HalfW, 0.05f );
					float rS = dv / max( HalfW * 0.34f, 0.02f );
					float FlameBody  = exp( -rB * rB * 2.2f ) * ( 0.36f + 0.88f * ( c2.x * 0.55f + c2.y * 0.45f ) );
					float FlameSpine = exp( -rS * rS * 2.5f );

					float3 EyeCol = saturate( PdxTex2DLod( DiffuseMap, float2( 0.50f, 0.50f ), 5.0f ).rgb * 1.48f + float3( 0.04f, 0.04f, 0.05f ) );
					float Intensity = saturate( FlameBody * 0.68f + FlameSpine * 0.78f ) * ( 1.0f - smoothstep( 0.68f, 1.0f, dv ) );
					float Alpha = MaliangApplyOpacity( saturate( Intensity * RootIn * TipOut * 0.74f * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( Alpha - 0.008f );
					float3 FinalRGB = MaliangToneGuard( lerp( EyeCol, float3( 1.00f, 0.98f, 0.90f ), saturate( FlameSpine * ( 1.0f - u * 0.55f ) * 0.72f ) ) * ( 1.58f * Input.UV2.x * ML_CFG_GLOBAL_GLOW ), 0.85f, 1.95f, 0.08f );
					return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
				#else
					float2 C = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
					float R = length( C );
					float Ang = MaliangSafeAtan2( C.y, C.x );

					float4 Tex = PdxTex2D( DiffuseMap, Input.UV0 );
					float2 FlowUV1 = float2( frac( Ang * 0.1591549f + MaliangWrapScroll( T, 0.09f ) ), R * 1.15f - MaliangWrapScroll( T, 0.34f ) );
					float2 FlowUV2 = float2( frac( Ang * 0.3183099f - MaliangWrapScroll( T, 0.07f ) ), R * 1.65f - MaliangWrapScroll( T, 0.48f ) );
					float2 Ripple = MaliangSampleCurlCloud( MaliangNoiseLUT, FlowUV1, FlowUV2, 0.14f * ML_CFG_GLOBAL_TURBULENCE );

					float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 0.0f, 1.0f ) );
					float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
					float NdotV = saturate( dot( N, V ) );
					float LidAO = smoothstep( 0.12f, 0.68f, NdotV );
					float IrisZone = 1.0f - smoothstep( 0.24f, 0.54f, R );
					float iv = 1.0f - NdotV;
					float RimGlint = ( iv * iv * iv ) * 0.38f;
					float Pulse = 0.92f + 0.10f * sin( T * 2.8f + Ripple.x * 2.2f );

					float3 IrisEnergy = Tex.rgb * ( 1.05f + 0.58f * IrisZone * ( 0.72f + 0.56f * Ripple.y ) ) * Pulse;
					float3 ScleraBlend = Tex.rgb * lerp( 0.34f, 0.92f, LidAO );
					float3 Prism = MaliangPrismRimFast( NdotV, Tex.rgb, 0.36f * IrisZone );
					float3 FinalRGB = MaliangToneGuard( ( lerp( ScleraBlend, IrisEnergy, IrisZone ) + float3( 1.00f, 0.98f, 0.92f ) * RimGlint + Prism ) * ( 1.34f * ML_CFG_GLOBAL_GLOW ), 0.85f, 1.85f, 0.08f );

					float SoftAlpha = MaliangApplyOpacity( saturate( Tex.a * lerp( 0.44f + 0.46f * LidAO, 0.98f, IrisZone ) * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( SoftAlpha - 0.01f );
					return MaliangPackOutput( float4( FinalRGB, SoftAlpha ), vec4( 0.0f ) );
				#endif
			}
		]]
	}

	MainCode PS_maliang_turb_vortex
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float2 C = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
				float R2 = dot( C, C );
				clip( 0.98f - R2 );
				float R = sqrt( R2 );

				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float Dir = 1.0f;
				float3 N = normalize( Input.Normal );
				float3 V = normalize( CameraPosition - Input.WorldSpacePos );
				float ViewSoft = smoothstep( 0.05f, 0.30f, abs( dot( N, V ) ) );
				float SoftBody = MaliangSoftBodyFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS );

				float Ang = MaliangSafeAtan2( C.y, C.x );
				float Twist = ( 14.2f * MaliangSafePow( R + 0.04f, 0.68f ) + 1.35f * log( R + 0.12f ) ) * ML_CFG_GLOBAL_VORTEX;
				float BasePhi = Ang + Dir * Twist - Dir * ( T * 1.65f * ML_CFG_GLOBAL_VORTEX );

				float FlowRate = ML_CFG_TURB_FLOW_RATE * 1.15f;
				float WarpA = ML_CFG_TURB_CURL_WARP * ML_CFG_GLOBAL_TURBULENCE;
				float2 FlowC = MaliangSampleVolume3DLod0(
					MaliangNoiseLUT,
					float3( frac( BasePhi * 0.1591549f ), R * 1.95f + MaliangWrapScroll( T, FlowRate * 0.85f ), T * 0.42f ),
					WarpA
				);

				float Arms = max( floor( ML_CFG_TURB_SPIRAL_ARMS + 0.5f ), 2.0f );
				float WarpedPhi = BasePhi + ( FlowC.x - 0.5f ) * ( 2.25f * ML_CFG_GLOBAL_TURBULENCE );

				float ArmWave1 = MaliangSafePow( saturate( 0.5f + 0.5f * sin( WarpedPhi * Arms ) ), 2.35f );
				float ArmWave2 = MaliangSafePow( saturate( 0.5f + 0.5f * sin( WarpedPhi * Arms * 2.0f + FlowC.y * 3.6f + 1.4f ) ), 2.80f );
				float WispNoise = smoothstep( 0.18f, 0.84f, FlowC.x * 0.56f + FlowC.y * 0.44f );

				float OuterFade = exp( -R2 * 1.85f ) * ( 1.0f - smoothstep( 0.28f, 0.98f, R ) );
				float EyeDip = smoothstep( 0.06f, 0.26f, R );
				float EyeRim = exp( -( R - 0.22f ) * ( R - 0.22f ) * 42.0f ) * ( 0.58f + 0.42f * FlowC.y );

				float SpiralDens = saturate( ( ArmWave1 * 0.78f + ArmWave2 * 0.42f ) * ( 0.34f + 0.86f * WispNoise ) );
				float LoCut = lerp( 0.10f, 0.28f, saturate( ML_CFG_TURB_CONTRAST * 0.50f ) );
				float Cloud = smoothstep( LoCut, min( LoCut + 0.52f, 0.96f ), SpiralDens );

				float OptDepth = Cloud * ( 1.45f - 0.48f * FlowC.y );
				float BeerPowder = 2.0f * exp( -OptDepth * 1.30f ) * ( 1.0f - exp( -OptDepth * 2.80f ) );
				float Filament = saturate( ArmWave2 * WispNoise * 0.85f + ArmWave1 * FlowC.y * 0.45f );

				float ArmMix = smoothstep( 0.24f, 0.76f, 0.5f + 0.5f * sin( WarpedPhi + 0.5f ) );
				float3 YangC = lerp( float3( 0.92f, 0.54f, 0.08f ), float3( 1.00f, 0.88f, 0.44f ), saturate( BeerPowder * 0.52f + Filament * 0.62f ) );
				float3 YinC  = lerp( float3( 0.14f, 0.18f, 0.92f ), float3( 0.36f, 0.74f, 1.00f ), saturate( BeerPowder * 0.52f + Filament * 0.62f ) );
				float3 FluidCol = lerp( YangC, YinC, ArmMix );

				float Alpha = saturate( ( Cloud * 0.84f + EyeRim * 0.44f ) * OuterFade * EyeDip * SoftBody * ML_CFG_TURB_OPACITY * ML_CFG_GLOBAL_OPACITY * ViewSoft );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.010f );
				float3 FinalRGB = MaliangToneGuard( FluidCol * ( 1.20f + 0.36f * Filament ) * ML_CFG_GLOBAL_GLOW, 0.74f, 1.56f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_vortex_ribbon
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float u = Input.UV0.x;
				float v = Input.UV0.y;
				float ArmIdx = Input.UV2.y;

				float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float ViewSoft = sqrt( saturate( abs( dot( N, V ) ) ) );
				float SoftBody = MaliangSoftBodyFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS );

				float Alpha = 0.0f;
				float3 BaseCol = vec3( 0.0f );

				#ifdef MALIANG_CYCLONE_BATCH
					float IsShell = Input.Bitangent.x;
					if ( IsShell > 0.5f )
					{
						float EdgeV = smoothstep( 0.0f, 0.16f, v ) * ( 1.0f - smoothstep( 0.80f, 1.0f, v ) );
						float2 c2 = MaliangSampleVolume3DLod0( MaliangNoiseLUT, float3( u * 2.5f - MaliangWrapScroll( T, 0.62f ), v * 2.2f - MaliangWrapScroll( T, 0.54f ), T * 0.48f ), 0.28f * ML_CFG_GLOBAL_TURBULENCE );
						float HelixPhi = u * 18.849556f + v * 17.592919f - T * 4.2f + ( c2.x - 0.5f ) * 2.6f;
						float Band1 = MaliangSafePow( saturate( 0.5f + 0.5f * sin( HelixPhi ) ), 2.65f );
						float Band2 = MaliangSafePow( saturate( 0.5f + 0.5f * sin( HelixPhi * 2.0f + c2.y * 3.8f + 1.2f ) ), 3.10f );
						float Wisp = smoothstep( 0.20f, 0.84f, c2.x * 0.54f + c2.y * 0.46f );
						float Stream = smoothstep( 0.14f, 0.78f, ( Band1 * 0.80f + Band2 * 0.44f ) * ( 0.36f + 0.84f * Wisp ) );
						float ShellEdge = smoothstep( 0.10f, 0.58f, abs( dot( N, V ) ) );
						Alpha = saturate( Stream * EdgeV * ShellEdge * SoftBody * Input.UV2.x * 0.58f * ML_CFG_GLOBAL_OPACITY );
						BaseCol = lerp( float3( 0.05f, 0.46f, 0.68f ), float3( 0.26f, 0.88f, 0.80f ), saturate( Band1 * 0.65f + Wisp * 0.35f ) );
						BaseCol = lerp( BaseCol, float3( 0.98f, 0.88f, 0.52f ), saturate( Band2 * Wisp * 0.72f ) );
					}
					else
					{
						float EdgeU = smoothstep( 0.0f, 0.18f, u ) * ( 1.0f - smoothstep( 0.82f, 1.0f, u ) );
						float EdgeV = MaliangSafePow( saturate( sin( v * 3.14159265f ) ), 1.85f );
						float2 c2 = MaliangSampleVolume3DLod0( MaliangNoiseLUT, float3( u * 2.6f - MaliangWrapScroll( T, 0.72f ) + ArmIdx * 0.31f, v * 1.4f + ArmIdx * 0.19f, T * 0.45f ), 0.28f * ML_CFG_GLOBAL_TURBULENCE );
						float Surge = 0.45f + 0.55f * sin( u * 12.56637f - T * 2.9f + ArmIdx * 2.1f + c2.x * 2.4f );
						float Wisp = smoothstep( 0.18f, 0.84f, c2.x * 0.54f + c2.y * 0.46f );
						float CoreOff = ( v - 0.5f ) * 2.0f + ( c2.x - 0.5f ) * 0.42f;
						float CoreLine = exp( -( CoreOff * CoreOff ) * 3.6f ) * Surge;
						float Energy = saturate( ( CoreLine * 0.58f + Wisp * 0.58f ) * ( 0.35f + 0.65f * Wisp ) );
						Alpha = saturate( Energy * EdgeU * EdgeV * ViewSoft * SoftBody * Input.UV2.x * 0.46f * ML_CFG_GLOBAL_OPACITY );
						BaseCol = lerp( float3( 0.06f, 0.48f, 0.66f ), float3( 0.32f, 0.88f, 0.80f ), saturate( Wisp * 0.75f ) );
						BaseCol = lerp( BaseCol, float3( 0.98f, 0.88f, 0.52f ), saturate( CoreLine * 0.62f ) );
					}
				#else
					float EdgeU = smoothstep( 0.0f, 0.18f, u ) * ( 1.0f - smoothstep( 0.82f, 1.0f, u ) );
					float EdgeV = MaliangSafePow( saturate( sin( v * 3.14159265f ) ), 1.85f );
					float2 c2 = MaliangSampleVolume3D( MaliangNoiseLUT, float3( u * 2.6f - MaliangWrapScroll( T, 0.72f ) + ArmIdx * 0.31f, v * 1.4f + ArmIdx * 0.19f, T * 0.45f ), 0.28f * ML_CFG_GLOBAL_TURBULENCE );
					float Surge = 0.45f + 0.55f * sin( u * 12.56637f - T * 2.9f + ArmIdx * 2.1f + c2.x * 2.4f );
					float Wisp = smoothstep( 0.18f, 0.84f, c2.x * 0.54f + c2.y * 0.46f );
					float CoreOff = ( v - 0.5f ) * 2.0f + ( c2.x - 0.5f ) * 0.42f;
					float CoreLine = exp( -( CoreOff * CoreOff ) * 3.6f ) * Surge;
					float Energy = saturate( ( CoreLine * 0.58f + Wisp * 0.58f ) * ( 0.35f + 0.65f * Wisp ) );
					Alpha = saturate( Energy * EdgeU * EdgeV * ViewSoft * SoftBody * Input.UV2.x * 0.46f * ML_CFG_GLOBAL_OPACITY );
					float IsYang = step( 0.45f, frac( ArmIdx * 0.5f + 0.01f ) );
					float3 YangC = lerp( float3( 0.94f, 0.56f, 0.10f ), float3( 1.00f, 0.88f, 0.48f ), saturate( CoreLine * 0.75f ) );
					float3 YinC  = lerp( float3( 0.16f, 0.22f, 0.92f ), float3( 0.40f, 0.78f, 1.00f ), saturate( CoreLine * 0.75f ) );
					BaseCol = lerp( YangC, YinC, IsYang );
				#endif

				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.010f );
				float3 FinalRGB = MaliangToneGuard( BaseCol * 1.22f * ML_CFG_GLOBAL_GLOW, 0.74f, 1.56f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_constellation
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float ElemIdx = Input.UV1.x;
				float IsStar = step( 0.5f, Input.UV1.y );

				float Alpha = 0.0f;
				float3 Col = vec3( 0.0f );

				if ( IsStar > 0.5f )
				{
					float2 C = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
					float R2 = dot( C, C );
					clip( 0.96f - R2 );
					float R = sqrt( R2 );

					float Twinkle = 0.74f + 0.36f * sin( T * ( 2.2f + frac( ElemIdx * 0.37f ) * 2.4f ) + ElemIdx * 4.17f );
					float Core = exp( -R2 * 22.0f );
					float Halo = exp( -R2 * 2.25f ) * 0.68f;
					float ax = abs( C.x );
					float ay = abs( C.y );
					float CrossRay = ( exp( -ax * 16.5f - ay * 2.0f ) + exp( -ay * 16.5f - ax * 2.0f ) ) * 0.86f;
					float d1 = abs( C.x + C.y ) * 0.7071f;
					float d2 = abs( C.x - C.y ) * 0.7071f;
					float DiagRay = ( exp( -d1 * 17.5f - d2 * 3.0f ) + exp( -d2 * 17.5f - d1 * 3.0f ) ) * 0.34f;
					float SoftE = 1.0f - smoothstep( 0.14f, 0.96f, R );
					float En = saturate( ( Core * 1.12f + Halo + CrossRay + DiagRay ) * SoftE );
					Alpha = saturate( En * Twinkle * 0.92f * ML_CFG_GLOBAL_OPACITY );

					float3 IceBlue = float3( 0.14f, 0.66f, 1.00f );
					float3 StarWhite = float3( 0.84f, 0.96f, 1.00f );
					float3 GoldTint = float3( 1.00f, 0.90f, 0.56f );
					float IsAnchor = step( 0.78f, frac( ElemIdx * 0.31f ) );
					Col = lerp( IceBlue, lerp( StarWhite, GoldTint, IsAnchor * 0.40f ), saturate( Core * 0.85f + CrossRay * 0.38f ) ) * ( 1.38f * Twinkle );
				}
				else
				{
					float u = Input.UV0.x;
					float dv = abs( Input.UV0.y - 0.5f ) * 2.0f;
					float EndFade = smoothstep( 0.0f, 0.07f, u ) * ( 1.0f - smoothstep( 0.93f, 1.0f, u ) );
					float Core = exp( -dv * dv * 24.0f );
					float Aura = exp( -dv * dv * 2.4f ) * 0.56f * ( 1.0f - smoothstep( 0.18f, 0.98f, dv ) );

					float PulsePos = frac( T * 0.32f + ElemIdx * 0.29f );
					float dp = abs( u - PulsePos );
					float Pulse = exp( -dp * dp * 38.0f );
					float Breathe = 0.76f + 0.24f * sin( T * 1.65f + ElemIdx * 2.13f );

					float En = saturate( ( Core * ( 0.85f + 0.65f * Pulse ) + Aura * ( 0.82f + 0.55f * Pulse ) ) * EndFade );
					Alpha = saturate( En * Breathe * 0.82f * ML_CFG_GLOBAL_OPACITY );

					float3 LineBlue = float3( 0.12f, 0.62f, 1.00f );
					float3 PulseCyan = float3( 0.68f, 0.94f, 1.00f );
					float3 GoldSpark = float3( 1.00f, 0.92f, 0.58f );
					Col = lerp( LineBlue, PulseCyan, saturate( Core * 0.62f + Pulse * 0.52f ) );
					Col = lerp( Col, GoldSpark, saturate( Pulse * Core * 0.45f ) ) * ( 1.28f + 0.42f * Pulse );
				}

				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.010f );
				float3 FinalRGB = MaliangToneGuard( Col * ML_CFG_GLOBAL_GLOW, 0.78f, 1.68f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_godrays
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float u = Input.UV0.x;
				float v = Input.UV0.y;
				float RayIdx = Input.UV1.x;

				float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float ViewSoft = smoothstep( 0.08f, 0.42f, abs( dot( N, V ) ) );
				float SoftBody = MaliangSoftBodyFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS );

				float du = abs( u - 0.5f ) * 2.0f;
				float BeamProf = exp( -du * du * 2.85f ) * ( 1.0f - smoothstep( 0.12f, 0.98f, du ) );
				float TopFade = smoothstep( 0.0f, 0.14f, v );
				float BotFade = MaliangSafePow( saturate( 1.0f - smoothstep( 0.04f, 1.0f, v ) ), 0.95f );

				float2 nUv1 = float2( u * 1.45f - MaliangWrapScroll( T, 0.055f ) + RayIdx * 0.31f, v * 0.32f - MaliangWrapScroll( T, 0.038f ) );
				float2 cN = MaliangSampleVolume3D( MaliangNoiseLUT, float3( nUv1, T * 0.22f + RayIdx * 3.0f ), 0.14f * ML_CFG_GLOBAL_TURBULENCE );
				float SubShaft = 0.56f + 0.54f * smoothstep( 0.18f, 0.84f, cN.x * 0.62f + cN.y * 0.38f );
				float Breathe = 0.82f + 0.22f * sin( T * ( 0.72f + frac( RayIdx * 0.37f ) * 0.45f ) + RayIdx * 2.4f );

				float Alpha = saturate( BeamProf * TopFade * BotFade * SubShaft * Breathe * ViewSoft * SoftBody * 0.54f * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				float3 CrownCol = float3( 1.00f, 0.90f, 0.48f );
				float3 MidCol   = float3( 1.00f, 0.70f, 0.20f );
				float3 LowJade  = float3( 0.94f, 0.78f, 0.38f );
				float3 RayCol = lerp( CrownCol, lerp( MidCol, LowJade, smoothstep( 0.45f, 0.92f, v ) ), smoothstep( 0.06f, 0.62f, v ) );
				float HgShaft = 0.78f + 2.20f * MaliangAtomHGPhase( dot( -V, normalize( float3( 0.0f, 0.78f, -0.62f ) ) ), ML_CFG_VOLUME_HG_G, -0.18f, 0.80f );
				float3 FinalRGB = MaliangToneGuard( RayCol * ( ( 1.12f + 0.34f * SubShaft ) * HgShaft ) * ML_CFG_GLOBAL_GLOW, 0.74f, 1.52f, 0.02f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_ritual_ripple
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

				float LayerId = Input.UV1.x;
				float Theta = MaliangSafeAtan2( C.y, C.x );

				float WaveSpeed = lerp( 0.36f, 0.44f, LayerId );
				float RingPhase1 = frac( R * 2.85f - T * WaveSpeed );
				float RingPhase2 = frac( R * 2.85f - T * WaveSpeed + 0.50f );
				float dR1 = ( RingPhase1 - 0.86f ) * 10.5f;
				float dR2 = ( RingPhase2 - 0.86f ) * 13.0f;
				float Front1 = exp( -( dR1 * dR1 ) );
				float Trail1 = smoothstep( 0.20f, 0.86f, RingPhase1 ) * ( 1.0f - smoothstep( 0.86f, 0.98f, RingPhase1 ) ) * 0.42f;
				float Front2 = exp( -( dR2 * dR2 ) ) * 0.58f;

				float Standing = 0.5f + 0.5f * cos( Theta * 12.0f + sin( R * 18.0f - T * 2.8f ) * 0.65f );
				float Leiwen = smoothstep( 0.32f, 0.82f, abs( sin( Theta * 16.0f + LayerId * 3.14f ) ) * abs( cos( R * 22.0f - T * 3.6f ) ) );
				float CpWave = saturate( 0.5f + 0.5f * sin( T * 1.85f - R * 4.2f + LayerId * 1.7f ) );
				float ChimePulse = 0.74f + 0.32f * ( CpWave * CpWave * CpWave );

				float InnerFade = smoothstep( 0.14f, 0.34f, R );
				float OuterFade = 1.0f - smoothstep( 0.68f, 0.99f, R );
				float SoftBody = MaliangSoftBodyFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS );

				float Energy = ( Front1 * ( 0.82f + 0.35f * Standing ) + Trail1 * ( 0.55f + 0.65f * Leiwen ) + Front2 * ( 0.72f + 0.38f * Leiwen ) ) * InnerFade * OuterFade;
				float Alpha = saturate( Energy * ChimePulse * SoftBody * lerp( 0.78f, 0.68f, LayerId ) * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.010f );

				float3 BronzeGold = float3( 0.96f, 0.68f, 0.20f );
				float3 ChimeBright = float3( 1.00f, 0.92f, 0.58f );
				float3 JadeHarmonic = float3( 0.38f, 0.90f, 0.76f );
				float3 BaseCol = lerp( BronzeGold, JadeHarmonic, saturate( R * 0.55f * ( 0.35f + 0.65f * Leiwen ) ) );
				BaseCol = lerp( BaseCol, ChimeBright, saturate( Front1 * 0.78f + Front2 * 0.45f ) );
				float3 FinalRGB = MaliangToneGuard( BaseCol * ( 1.24f + 0.42f * ChimePulse ) * ML_CFG_GLOBAL_GLOW, 0.78f, 1.72f, 0.04f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_flame_tongue
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_FLAME_SPEED * ML_CFG_GLOBAL_SPEED;
				float h = saturate( Input.UV2.x );
				float TongueId = Input.Bitangent.x;
				float Layer = Input.Bitangent.y;
				float FaceMask = Input.Bitangent.z;

				float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float NdotV = abs( dot( N, V ) );
				float EdgeSoft = MaliangSafePow( saturate( NdotV ), 0.82f );
				float SideRim = smoothstep( 0.0f, 0.22f, Input.UV0.x ) * ( 1.0f - smoothstep( 0.78f, 1.0f, Input.UV0.x ) );
				float RibbonMask = lerp( 1.0f, SideRim, step( 0.15f, Layer ) );
				float BasePin = smoothstep( 0.0f, 0.16f, h );

				float2 FlowUV1 = float2( Input.UV0.x * 1.45f + TongueId * 0.37f, h * 1.15f - MaliangWrapScroll( T, 1.65f ) );
				float2 n1 = MaliangSampleVolume3D( MaliangNoiseLUT, float3( FlowUV1, T * 0.95f + TongueId * 4.0f ), 0.30f * ML_CFG_GLOBAL_TURBULENCE );
				float2 FlowUV2 = float2( Input.UV0.x * 2.85f - TongueId * 0.53f + ( n1.x - 0.5f ) * 0.34f, h * 2.25f - MaliangWrapScroll( T, 2.65f ) + ( n1.y - 0.5f ) * 0.28f );
				float2 n2 = MaliangSampleVolume3D( MaliangNoiseLUT, float3( FlowUV2, T * 1.55f + TongueId * 7.0f ), 0.24f * ML_CFG_GLOBAL_TURBULENCE );

				float TurbField = n1.x * 0.46f + n1.y * 0.22f + n2.x * 0.22f + n2.y * 0.10f;
				float TipErodeLo = lerp( 0.08f, 0.74f, MaliangSafePow( h, 1.18f ) ) + Layer * 0.08f;
				float FlameMask = smoothstep( TipErodeLo, TipErodeLo + 0.22f, TurbField * ( 1.05f - h * 0.22f ) ) * BasePin * ( 1.0f - smoothstep( 0.88f, 1.0f, h ) );
				float SharpCore = smoothstep( TipErodeLo + 0.14f, TipErodeLo + 0.38f, TurbField ) * ( 1.0f - smoothstep( 0.35f, 0.82f, h ) );

				float SmokeLo = lerp( 0.22f, 0.62f, h );
				float SmokeMask = smoothstep( SmokeLo, SmokeLo + 0.30f, n1.y * 0.62f + n2.y * 0.38f ) * smoothstep( 0.28f, 0.68f, h ) * ( 1.0f - smoothstep( 0.72f, 1.0f, h ) ) * ( 0.45f + 0.55f * Layer );

				#ifdef MALIANG_BODY_FIRE
					float SoftB = MaliangSoftBodyFade( Input.Tangent, 0.0f, ML_CFG_SDF_SOFTNESS * 0.75f ) * FaceMask;
				#else
					float SoftB = 1.0f;
				#endif

				float Envelope = saturate( EdgeSoft * RibbonMask * SoftB * ML_CFG_GLOBAL_OPACITY );
				float FireVis = saturate( FlameMask * Envelope );
				float SmokeA = saturate( SmokeMask * Envelope * 0.56f * ( 1.0f - SharpCore * 0.85f ) );
				float OutAlpha = saturate( SmokeA + FireVis * 0.28f );
				float MaxSignal = max( OutAlpha, FireVis );
				clip( MaxSignal - 0.012f );

				float Temp = saturate( ( 1.0f - h * 0.82f ) * ( 0.62f + 0.48f * SharpCore + 0.22f * n2.x ) - Layer * 0.14f );
				float3 FireCol = MaliangSampleBlackbody( lerp( 980.0f, 3850.0f, MaliangSafePow( Temp, 1.22f ) ) );
				float3 HotFlame = lerp( FireCol * float3( 1.72f, 1.28f, 0.68f ), float3( 1.00f, 0.94f, 0.72f ) * 1.95f, saturate( SharpCore * ( 1.0f - h * 0.85f ) * 0.72f ) );
				float FlameTintMix = saturate( ML_CFG_FLAME_TINT_MIX );
				if ( FlameTintMix > 0.005f )
				{
					float3 CustomFlame = lerp( ML_CFG_FLAME_COLOR_A * ( 1.38f + 0.52f * Temp ), ML_CFG_FLAME_COLOR_B * 1.95f, saturate( SharpCore * ( 1.0f - h * 0.85f ) * 0.78f + Temp * 0.24f ) );
					HotFlame = lerp( HotFlame, CustomFlame, FlameTintMix );
				}
				float3 EmissiveRGB = MaliangToneGuard( HotFlame * ( 1.28f + 0.58f * SharpCore ) * ML_CFG_FLAME_INTENSITY * ML_CFG_GLOBAL_GLOW, 0.88f, 2.25f, 0.02f ) * FireVis;
				float3 SmokeRGB = lerp( float3( 0.055f, 0.032f, 0.026f ), lerp( float3( 0.24f, 0.068f, 0.020f ), ML_CFG_FLAME_COLOR_A * 0.26f, FlameTintMix ), saturate( FireVis * 0.70f ) );

				float3 PremulRGB = EmissiveRGB + SmokeRGB * SmokeA;
				float DitherKeep = MaliangApplyOpacity( 1.0f, Input.Position.xy, Input.InstanceIndex );
				PremulRGB *= DitherKeep;
				OutAlpha *= DitherKeep;
				return MaliangPackOutput( float4( PremulRGB, OutAlpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_saber_blade
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 p = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
				float SegD = MaliangSegSDF( p, float2( 0.0f, -0.82f ), float2( 0.0f, 0.82f ) );

				float2 nUv1 = float2( Input.UV0.x * 2.6f, Input.UV0.y * 2.2f - T * 1.45f );
				float2 nUv2 = float2( Input.UV0.x * 5.2f + 0.37f, Input.UV0.y * 4.4f - T * 2.60f );
				float2 Turb = MaliangSampleCurlCloud( MaliangNoiseLUT, nUv1, nUv2, 0.24f * ML_CFG_GLOBAL_TURBULENCE );
				float Warp = ( Turb.x - 0.5f ) * 0.14f * ML_CFG_GLOBAL_TURBULENCE;

				#ifdef MALIANG_SABER_THUNDER
					float3 OuterC = float3( 0.30f, 0.14f, 0.96f ) * ML_CFG_SABER_COLOR;
					float3 MidC   = float3( 0.24f, 0.78f, 1.00f ) * ML_CFG_SABER_COLOR;
					float3 CoreC  = float3( 0.96f, 0.99f, 1.00f ) * lerp( vec3( 1.0f ), ML_CFG_SABER_COLOR, 0.22f );
				#else
					float3 OuterC = float3( 0.92f, 0.16f, 0.05f ) * ML_CFG_SABER_COLOR;
					float3 MidC   = float3( 1.00f, 0.58f, 0.14f ) * ML_CFG_SABER_COLOR;
					float3 CoreC  = float3( 1.00f, 0.97f, 0.88f ) * lerp( vec3( 1.0f ), ML_CFG_SABER_COLOR, 0.22f );
				#endif

				float RawEnergy;
				float3 Col = MaliangAtomCoronaGlow( SegD, Warp, 150.0f, 22.0f, 4.2f, CoreC, MidC, OuterC, RawEnergy );
				float TurbMod = 0.65f + 0.65f * smoothstep( 0.22f, 0.84f, Turb.x * 0.58f + Turb.y * 0.42f );
				float BoxMask = ( 1.0f - smoothstep( 0.72f, 0.99f, abs( p.x ) ) ) * ( 1.0f - smoothstep( 0.78f, 0.99f, abs( p.y ) ) );
				float Flicker = 0.88f + 0.16f * sin( T * 11.4f + Turb.x * 5.0f );
				float Alpha = saturate( RawEnergy * TurbMod * BoxMask * Flicker * 0.82f * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );

				float3 FinalRGB = MaliangToneGuard( Col * ( TurbMod * Flicker * ML_CFG_SABER_INTENSITY * ML_CFG_GLOBAL_GLOW ), 0.86f, 2.25f, 0.04f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_mir_surface
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float3 dPdx = ddx_fine( Input.WorldSpacePos );
				float3 dPdy = ddy_fine( Input.WorldSpacePos );
				float3 FacetN = MaliangSafeNormalize( cross( dPdx, dPdy ), MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) ) );
				float HNorm = saturate( Input.UV2.x );
				float ContourVal = HNorm * 7.0f;
				float ContourFw = max( abs( ddx_fine( ContourVal ) ) + abs( ddy_fine( ContourVal ) ), 0.02f );

				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				if ( dot( FacetN, V ) < 0.0f )
				{
					FacetN = -FacetN;
				}
				float NdotV = saturate( dot( FacetN, V ) );

				float3 KeyL = normalize( float3( 0.42f, 0.78f, 0.46f ) );
				float NoL = saturate( dot( FacetN, KeyL ) );
				float3 H = MaliangSafeNormalize( V + KeyL, FacetN );
				float NoH = saturate( dot( FacetN, H ) );
				float Spec = MaliangSafePow( NoH, 36.0f ) * 0.85f;

				float cFrac = abs( frac( ContourVal ) - 0.5f ) * 2.0f;
				float ContourLine = smoothstep( 1.0f - saturate( ContourFw * 1.8f + 0.08f ), 1.0f, cFrac );
				float Rim = ( 1.0f - NdotV ) * ( 1.0f - NdotV );

				float3 ValleyCol = float3( 0.06f, 0.24f, 0.32f );
				float3 JadeMid   = float3( 0.22f, 0.68f, 0.56f );
				float3 CrestGold = float3( 1.00f, 0.86f, 0.44f );
				float3 BaseCol = lerp( ValleyCol, JadeMid, smoothstep( 0.15f, 0.72f, HNorm ) );
				BaseCol = lerp( BaseCol, CrestGold, smoothstep( 0.66f, 0.96f, HNorm ) );

				float3 Lit = BaseCol * ( 0.32f + 0.82f * NoL ) + CrestGold * ( Spec + ContourLine * 0.68f ) + float3( 0.46f, 0.92f, 0.82f ) * ( Rim * 0.55f );
				float Alpha = saturate( ( 0.58f + 0.34f * Rim + 0.28f * ContourLine ) * Input.UV2.y * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.01f );
				float3 FinalRGB = MaliangToneGuard( Lit * ML_CFG_GLOBAL_GLOW, 0.80f, 1.85f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_shine_rays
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

				float Ang = MaliangSafeAtan2( C.y, C.x );
				float2 CenterUV = float2( 0.5f, 0.5f );
				float2 RayStep = ( CenterUV - Input.UV0 ) * 0.125f;

				float3 Accum = vec3( 0.0f );
				float Decay = 1.0f;
				float JitS = MaliangIGN( Input.Position.xy );
				float2 CurUV = Input.UV0 + RayStep * JitS;
				for ( int k = 0; k < 6; ++k )
				{
					float2 uvR = saturate( CenterUV + ( CurUV - CenterUV ) * 1.025f );
					float2 uvG = saturate( CurUV );
					float2 uvB = saturate( CenterUV + ( CurUV - CenterUV ) * 0.975f );
					float4 sR = PdxTex2DLod0( DiffuseMap, uvR );
					float4 sG = PdxTex2DLod0( DiffuseMap, uvG );
					float4 sB = PdxTex2DLod0( DiffuseMap, uvB );
					float3 Tap = float3( sR.r * sR.a, sG.g * sG.a, sB.b * sB.a );
					float Shimmer = PdxTex2DLod0( MaliangNoiseLUT, float2( frac( Ang * 0.3183099f + MaliangWrapScroll( T, 0.04f ) ), R * 0.75f - MaliangWrapScroll( T, 0.14f ) + ( float( k ) + JitS ) * 0.09f ) ).r;
					Accum += ( Tap * 0.72f + vec3( 0.28f ) ) * ( 0.45f + 0.85f * Shimmer ) * Decay;
					CurUV += RayStep;
					Decay *= 0.80f;
				}
				Accum *= 0.26f;

				float RadialSpokes = 0.52f + 0.48f * MaliangSafePow( saturate( 0.5f + 0.5f * cos( Ang * 14.0f + sin( T * 0.85f ) * 1.2f ) ), 2.2f );
				float CoreBoost = exp( -R * R * 4.5f ) * 0.75f;
				float OuterFade = ( 1.0f - smoothstep( 0.28f, 0.98f, R ) );
				float3 WarmCol = lerp( float3( 1.00f, 0.78f, 0.32f ), float3( 1.00f, 0.96f, 0.82f ), saturate( CoreBoost + 0.25f ) );
				float3 RayRGB = Accum * WarmCol * ( RadialSpokes * 1.35f + CoreBoost );

				float Alpha = saturate( ( dot( Accum, float3( 0.33f, 0.34f, 0.33f ) ) * RadialSpokes + CoreBoost * 0.55f ) * OuterFade * 0.76f * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );
				float3 FinalRGB = MaliangToneGuard( RayRGB * ML_CFG_GLOBAL_GLOW, 0.82f, 2.05f, 0.04f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_ray_banner
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 sUV = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
				float3 BanN = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 0.0f, 1.0f ) );
				float3 BanT = MaliangSafeNormalize( Input.Tangent, float3( 1.0f, 0.0f, 0.0f ) );
				float3 BanB = MaliangSafeNormalize( Input.Bitangent, float3( 0.0f, 1.0f, 0.0f ) );
				float3 BanV = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, BanN );
				float3 BanVts = float3( dot( BanV, BanT ), -dot( BanV, BanB ), max( abs( dot( BanV, BanN ) ), 0.32f ) );
				float3 RayO = float3( sUV.x * 0.92f, -sUV.y * 0.92f, 0.0f ) - BanVts * 2.4f;
				float3 RayD = normalize( BanVts );
				float3 RayDX = ddx_fine( RayD );
				float3 RayDY = ddy_fine( RayD );

				float3 HitP, HitN;
				bool Hit = MaliangAtomRayWaveNewton( RayO, RayD, T, 0.11f * ML_CFG_GLOBAL_TURBULENCE, 1.0f, HitP, HitN );
				clip( Hit ? 1.0f : -1.0f );

				float HitT = length( HitP - RayO );
				float3 HitDX, HitDY;
				MaliangAtomRayPlaneDiff( RayD, RayDX, RayDY, float3( 0.0f, 0.0f, 1.0f ), -RayO.z, HitT, HitDX, HitDY );

				float2 bUV = float2( saturate( HitP.x / 1.84f + 0.5f ), saturate( 0.5f - HitP.y / 1.84f ) );
				float2 uvDX = float2( HitDX.x / 1.84f, -HitDX.y / 1.84f );
				float2 uvDY = float2( HitDY.x / 1.84f, -HitDY.y / 1.84f );

				float4 Tex = PdxTex2DGrad( DiffuseMap, bUV, uvDX, uvDY );
				float WeaveGrid = MaliangAtomSeamGridAA( bUV, uvDX, uvDY, float2( 20.0f, 20.0f ), 0.06f );
				float EdgeD = min( 0.92f - abs( HitP.x ), 0.92f - abs( HitP.y ) );
				float EdgeFw = max( length( float2( HitDX.x, HitDY.y ) ), 0.004f );
				float GoldHem = 1.0f - smoothstep( 0.045f, 0.045f + EdgeFw * 1.4f, EdgeD );

				float3 KeyL = normalize( float3( -0.35f, 0.62f, -0.70f ) );
				float3 Vdir = -RayD;
				float NoL = saturate( abs( dot( HitN, KeyL ) ) );
				float NoV = saturate( abs( dot( HitN, Vdir ) ) );
				float3 H = MaliangSafeNormalize( KeyL + Vdir, HitN );
				float3 GoldF = MaliangAtomMetalFresnel( float3( 0.94f, 0.74f, 0.28f ), float3( 1.00f, 0.88f, 0.55f ), saturate( dot( KeyL, H ) ) );

				float3 ClothCol = lerp( Tex.rgb * ( 0.88f + 0.22f * WeaveGrid ), GoldF * 1.10f, GoldHem );
				float Spec = MaliangSafePow( saturate( abs( dot( HitN, H ) ) ), lerp( 18.0f, 48.0f, GoldHem ) ) * lerp( 0.25f, 0.95f, GoldHem );
				float3 Lit = ClothCol * ( 0.34f + 0.82f * NoL ) + GoldF * ( Spec * 0.72f + MaliangSafePow( 1.0f - NoV, 3.0f ) * 0.18f );

				float Alpha = saturate( max( Tex.a, GoldHem ) * smoothstep( 0.0f, EdgeFw * 1.5f, EdgeD ) * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.01f );
				float3 FinalRGB = MaliangToneGuard( Lit * ML_CFG_GLOBAL_GLOW, 0.82f, 1.85f, 0.02f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_liquid_vessel
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float FaceS = PDX_IsFrontFace ? 1.0f : -1.0f;
				N *= FaceS;
				float NdotV = saturate( dot( N, V ) ) + 1e-5f;

				float4x4 WM = PdxMeshGetWorldMatrix( Input.InstanceIndex );
				float3 LocalPosRaw = MaliangInverseWorldPos( WM, Input.WorldSpacePos );
				float3 LocalN = MaliangSafeNormalize( MaliangInverseWorldDir( WM, N ), N );
				float3 LocalV = MaliangSafeNormalize( MaliangInverseWorldDir( WM, V ), V );
				float3 LocalUp = MaliangSafeNormalize( MaliangInverseWorldDir( WM, float3( 0.0f, 1.0f, 0.0f ) ), float3( 0.0f, 1.0f, 0.0f ) );
				float VesselScale = max( length( LocalPosRaw ), 1.0f );
				float3 LocalP = float3( LocalPosRaw.x / VesselScale, ( Input.UV0.y - 0.5f ) * 2.0f, LocalPosRaw.z / VesselScale );
				float2 Tilt = float2( sin( T * 1.55f ) * 0.16f, cos( T * 1.25f ) * 0.14f ) * ML_CFG_GLOBAL_TURBULENCE;
				float FillH = lerp( -0.82f, 0.78f, saturate( ML_CFG_LIQUID_FILL ) );
				float LiqMask, FoamMask;
				float3 SurfN_L, BeerTrans;
				MaliangAtomLiquidVessel( LocalP, LocalN, LocalV, LocalUp, FillH, 1.0f, Tilt, 0.85f, T, float3( 0.32f, 1.35f, 1.85f ), LiqMask, FoamMask, SurfN_L, BeerTrans );
				float3 SurfN = MaliangTransformNormalWorld( WM, SurfN_L );

				float2 Ph = MaliangAtomPhasorNoise2D( Input.UV0 * 6.0f + float2( T * 0.22f, -T * 0.16f ), normalize( float2( 0.85f, 0.52f ) ), 1.4f, 1.15f );
				float3 Caust = MaliangAtomJacobianCaustics( Input.UV0 * 4.2f, T, 0.95f, 0.85f, 0.14f, 0.20f );
				float3 KeyL = normalize( float3( 0.42f, 0.78f, 0.46f ) );
				float NoL = saturate( dot( SurfN, KeyL ) );
				float3 H = MaliangSafeNormalize( V + KeyL, SurfN );
				float SpecLiq = MaliangSafePow( saturate( dot( SurfN, H ) ), 48.0f );

				SLightingProperties LP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );
				float3 EnvRefl = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( LP._CubemapYRotation ), reflect( -V, N ) ), 0.6f ).rgb * LP._CubemapIntensity;
				float tV = 1.0f - NdotV;
				float GlassF = 0.045f + 0.955f * ( tV * tV * tV * tV * tV );

				float3 ElixirBase = lerp( float3( 0.78f, 0.12f, 0.08f ), float3( 1.00f, 0.56f, 0.14f ), 0.5f + 0.5f * sin( Ph.x ) ) * BeerTrans;
				float3 LiqCol = ElixirBase * ( 0.35f + 0.85f * NoL ) + Caust * float3( 0.65f, 0.36f, 0.12f ) * 0.45f + float3( 1.00f, 0.94f, 0.82f ) * ( SpecLiq * 0.75f + FoamMask * 0.52f );
				float3 Col = LiqCol * LiqMask + EnvRefl * ( GlassF * 1.15f );
				float Alpha = saturate( max( LiqMask * 0.92f, GlassF * 0.78f + 0.14f ) * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.01f );
				float3 FinalRGB = MaliangToneGuard( Col * ML_CFG_GLOBAL_GLOW, 0.84f, 1.95f, 0.04f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_interior_room
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float3 T0 = normalize( Input.Tangent );
				float3 B0 = normalize( Input.Bitangent );
				float3 N0 = normalize( Input.Normal );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float3 V_ts = float3( dot( V, T0 ), dot( V, B0 ), max( dot( V, N0 ), 0.05f ) );
				float NdotV = saturate( dot( N0, V ) );

				float2 WallUV, RoomId;
				float3 WallN_ts;
				float FaceId;
				MaliangAtomInteriorMap( Input.UV0, V_ts, float2( 3.0f, 3.0f ) * ML_CFG_GLOBAL_SCALE, 1.35f, WallUV, RoomId, WallN_ts, FaceId );

				float3 WallTex = PdxTex2DLod0( DiffuseMap, WallUV ).rgb;
				float4 NoiseS = PdxTex2DLod0( MaliangNoiseLUT, WallUV * 2.5f );
				float3 TriN = MaliangSafeNormalize( float3( ( NoiseS.b - 0.5f ) * 0.36f, ( NoiseS.a - 0.5f ) * 0.36f, 1.0f ), float3( 0.0f, 0.0f, 1.0f ) );
				float3 TriW;
				float3 WallN = MaliangAtomTriplanarRNM( MaliangSafeNormalize( mul( WallN_ts, Create3x3( T0, B0, N0 ) ), N0 ), TriN, TriN, TriN, TriW );

				float3 rH = MaliangHash3( float3( RoomId, 2.3f ), 0.17f, 0.41f );
				float IsLit = step( 0.34f, rH.x );
				float Flicker = 0.90f + 0.10f * sin( MaliangTime() * ( 3.2f + rH.y * 2.5f ) + rH.z * 6.283f );
				float3 LampCol = lerp( float3( 1.00f, 0.68f, 0.30f ), float3( 1.00f, 0.88f, 0.62f ), rH.y );
				float3 RoomLight = LampCol * ( IsLit * ( 0.85f + 0.45f * saturate( dot( WallN, float3( 0.0f, -1.0f, 0.0f ) ) * 0.5f + 0.5f ) ) * Flicker );
				float ShadeFace = ( FaceId < 0.5f ) ? 0.88f : ( ( FaceId < 1.5f ) ? 0.72f : ( ( FaceId < 2.5f ) ? 0.58f : 1.00f ) );
				float3 RoomRGB = ( WallTex * 0.65f + float3( 0.24f, 0.19f, 0.14f ) * 0.35f ) * ( float3( 0.10f, 0.11f, 0.14f ) + RoomLight ) * ShadeFace;

				SLightingProperties LP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );
				float3 GlassRefl = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( LP._CubemapYRotation ), reflect( -V, N0 ) ), 0.5f ).rgb * LP._CubemapIntensity;
				float tV = 1.0f - NdotV;
				float Fg = 0.05f + 0.95f * ( tV * tV * tV * tV * tV );
				float2 MullionP = frac( Input.UV0 * float2( 3.0f, 3.0f ) * ML_CFG_GLOBAL_SCALE );
				float FrameM = max( 1.0f - smoothstep( 0.04f, 0.07f, min( MullionP.x, 1.0f - MullionP.x ) ), 1.0f - smoothstep( 0.04f, 0.07f, min( MullionP.y, 1.0f - MullionP.y ) ) );

				float3 Col = lerp( RoomRGB * ( 1.0f - Fg * 0.65f ) + GlassRefl * ( Fg * 0.90f ), float3( 0.14f, 0.09f, 0.06f ), FrameM );
				float Alpha = MaliangApplyOpacity( 1.0f, Input.Position.xy, Input.InstanceIndex );
				float3 FinalRGB = MaliangToneGuard( Col * ML_CFG_GLOBAL_GLOW, 0.82f, 1.85f, 0.03f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), float4( RoomRGB * 0.15f, 1.0f ) );
			}
		]]
	}

	MainCode PS_maliang_gem_fire
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float3 N = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 1.0f, 0.0f ) );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float NdotV = saturate( dot( N, V ) ) + 1e-5f;

				float4x4 WM = PdxMeshGetWorldMatrix( Input.InstanceIndex );
				float3 N_L = MaliangSafeNormalize( MaliangInverseWorldDir( WM, N ), N );
				float3 V_L = MaliangSafeNormalize( MaliangInverseWorldDir( WM, V ), V );

				float3 f0RGB, rR, rG, rB;
				MaliangAtomCauchyDispersion( V, N, 2.38f, 24.0f, f0RGB, rR, rG, rB );
				float3 dR_L, dG_L, dB_L, beerT;
				MaliangAtomConvexGemTrace( N_L * 0.78f, N_L, V_L, 1.0f, 2.38f, 0.044f, float3( 0.18f, 0.56f, 0.42f ), dR_L, dG_L, dB_L, beerT );
				float3x3 W3 = CastTo3x3( WM );
				float3 dR = MaliangSafeNormalize( mul( W3, dR_L ), dR_L );
				float3 dG = MaliangSafeNormalize( mul( W3, dG_L ), dG_L );
				float3 dB = MaliangSafeNormalize( mul( W3, dB_L ), dB_L );

				SLightingProperties LP = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );
				float3x3 CubeRot = CastTo3x3( LP._CubemapYRotation );
				float3 cR = PdxTexCubeLod( EnvironmentMap, mul( CubeRot, dR ), 0.35f ).rgb;
				float3 cG = PdxTexCubeLod( EnvironmentMap, mul( CubeRot, dG ), 0.35f ).rgb;
				float3 cB = PdxTexCubeLod( EnvironmentMap, mul( CubeRot, dB ), 0.35f ).rgb;
				float3 FireDisp = float3( cR.r, cG.g, cB.b ) * ( LP._CubemapIntensity * 1.45f ) * beerT;

				float3 CrownEnv = PdxTexCubeLod( EnvironmentMap, mul( CubeRot, reflect( -V, N ) ), 0.20f ).rgb * LP._CubemapIntensity;
				float tV = 1.0f - NdotV;
				float3 Fcrown = f0RGB + ( vec3( 1.0f ) - f0RGB ) * ( tV * tV * tV * tV * tV );
				float3 BaseTex = PdxTex2D( DiffuseMap, Input.UV0 ).rgb;
				float3 KeyL = normalize( float3( 0.4f, 0.8f, 0.4f ) );
				float3 PrismSpark = float3(
					MaliangSafePow( saturate( dot( rR, KeyL ) ), 24.0f ),
					MaliangSafePow( saturate( dot( rG, KeyL ) ), 24.0f ),
					MaliangSafePow( saturate( dot( rB, KeyL ) ), 24.0f )
				) * 1.65f;

				float3 Col = FireDisp * lerp( vec3( 1.0f ), BaseTex * 1.4f + vec3( 0.18f ), 0.48f ) * ( vec3( 1.0f ) - Fcrown ) + CrownEnv * Fcrown * 1.35f + PrismSpark;
				float Alpha = MaliangApplyOpacity( saturate( ( 0.86f + 0.14f * max( Fcrown.r, Fcrown.b ) ) * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
				float3 FinalRGB = MaliangToneGuard( Col * ML_CFG_GLOBAL_GLOW, 0.88f, 2.25f, 0.05f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_pocket_universe
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float3 N = normalize( Input.Normal );
				float3 V = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, float3( 0.0f, 0.0f, -1.0f ) );
				float NdotV = saturate( dot( N, V ) ) + 1e-5f;

				float3 DeepSpace = MaliangAtomPocketUniverse( N * 1.15f, N, V, Input.Position.xy, T, 0.78f, 0.24f, float3( 0.18f, 0.56f, 1.00f ), float3( 0.86f, 0.30f, 0.96f ) );
				float4 Nebula = MaliangAtomCurlDomainWarp( MaliangNoiseLUT, Input.UV0 * 2.2f, T * 0.45f, float2( 0.08f, -0.05f ), 0.18f * ML_CFG_GLOBAL_TURBULENCE, 0.12f, 1.55f );
				float3 GoldDust = float3( 1.00f, 0.82f, 0.38f ) * ( smoothstep( 0.48f, 0.90f, Nebula.x ) * 0.52f );
				float Rim = ( 1.0f - NdotV ) * ( 1.0f - NdotV );
				float3 ShellRim = float3( 0.44f, 0.84f, 1.00f ) * ( Rim * 1.15f );

				float3 Col = DeepSpace * 1.25f + GoldDust + ShellRim;
				float Alpha = MaliangApplyOpacity( saturate( ( 0.88f + 0.12f * Rim ) * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.01f );
				float3 FinalRGB = MaliangToneGuard( Col * ML_CFG_GLOBAL_GLOW, 0.86f, 2.20f, 0.05f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_optical_flare
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 p = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
				float2 lPos = float2( sin( T * 0.45f ) * 0.16f, cos( T * 0.37f ) * 0.10f );
				float3 Flare = MaliangAtomOpticalFlare( p, lPos, T, 8.0f, 0.92f, float3( 1.00f, 0.86f, 0.54f ) );
				float Luma = max( Flare.r, max( Flare.g, Flare.b ) );
				float Alpha = saturate( Luma * 0.85f * ML_CFG_GLOBAL_OPACITY );
				Alpha = MaliangApplyOpacity( Alpha, Input.Position.xy, Input.InstanceIndex );
				clip( Alpha - 0.008f );
				float3 FinalRGB = MaliangToneGuard( Flare * ( 1.35f * ML_CFG_GLOBAL_GLOW ), 0.90f, 2.40f, 0.06f );
				return MaliangPackOutput( float4( FinalRGB, Alpha ), vec4( 0.0f ) );
			}
		]]
	}

	MainCode PS_maliang_sacred_geometry
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime() * ML_CFG_GLOBAL_SPEED;
				float2 p = ( Input.UV0 - float2( 0.5f, 0.5f ) ) * 2.0f;
				float uvFoot = max( length( ddx_fine( Input.UV0 ) ), length( ddy_fine( Input.UV0 ) ) );

				#ifdef MALIANG_GEO_HOPF
					float3 hN = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 0.0f, 1.0f ) );
					float3 hT = MaliangSafeNormalize( Input.Tangent, float3( 1.0f, 0.0f, 0.0f ) );
					float3 hB = MaliangSafeNormalize( Input.Bitangent, float3( 0.0f, 1.0f, 0.0f ) );
					float3 hV = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, hN );
					float3 hVts = MaliangSafeNormalize( float3( -dot( hV, hT ), -dot( hV, hB ), max( abs( dot( hV, hN ) ), 0.35f ) ), float3( 0.0f, 0.0f, 1.0f ) );
					float3 ro = float3( p * 1.15f, 0.0f ) - hVts * 2.85f;
					float3 rd = hVts;
					float tRay = 0.0f;
					float hit = 0.0f;
					float fPh = 0.0f;
					float fId = 0.0f;
					for ( int st = 0; st < 10; ++st )
					{
						if ( hit < 0.5f && tRay < 5.5f )
						{
							float3 q = ro + rd * tRay;
							float d = MaliangAtomHopfVillarceau( q, 1.28f, 12.0f, 0.075f, T * 0.48f, fPh, fId );
							if ( d < 0.015f ) { hit = 1.0f; }
							tRay += max( d * 0.72f, 0.02f );
						}
					}
					clip( hit - 0.5f );
					float3 hCol = MaliangAtomCosinePalette( fId * 0.083333f + fPh * 0.35f - T * 0.12f, vec3( 0.52f ), vec3( 0.48f ), vec3( 1.0f ), float3( 0.00f, 0.22f, 0.52f ) );
					float PulseH = 0.78f + 0.36f * sin( fPh * 12.56637f - T * 2.8f );
					float AlphaH = MaliangApplyOpacity( saturate( ( 0.75f + 0.25f * PulseH ) * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					return MaliangPackOutput( float4( MaliangToneGuard( hCol * ( 1.48f * PulseH * ML_CFG_GLOBAL_GLOW ), 0.85f, 2.10f, 0.05f ), AlphaH ), vec4( 0.0f ) );
				#elif defined( MALIANG_GEO_HYPERBOLIC )
					float r2 = dot( p, p );
					clip( 0.992f - r2 );
					float edgeAA, foldD, par;
					float2 zH = MaliangAtomPoincareHyperbolic( p, 7.0f, 3.0f, edgeAA, foldD, par );
					float fwH = max( uvFoot * 2.4f, 0.004f );
					float geoLine = 1.0f - smoothstep( 0.010f, 0.010f + fwH, edgeAA );
					float3 tilePal = MaliangAtomCosinePalette( foldD * 0.09f + length( zH ) * 0.45f + T * 0.06f, vec3( 0.46f ), vec3( 0.44f ), vec3( 1.0f ), float3( 0.05f, 0.32f, 0.62f ) );
					float3 tileCol = lerp( tilePal * 0.55f, tilePal * 1.10f, step( 0.0f, par ) );
					float3 goldWire = float3( 1.00f, 0.86f, 0.44f );
					float3 ColHyp = lerp( tileCol, goldWire * 1.55f, geoLine );
					float rimM = 1.0f - smoothstep( 0.90f, 0.992f, sqrt( r2 ) );
					float AlphaHyp = MaliangApplyOpacity( saturate( ( 0.82f + 0.18f * geoLine ) * rimM * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( AlphaHyp - 0.01f );
					return MaliangPackOutput( float4( MaliangToneGuard( ColHyp * ML_CFG_GLOBAL_GLOW, 0.84f, 1.95f, 0.04f ), AlphaHyp ), vec4( 0.0f ) );
				#elif defined( MALIANG_GEO_GOURSAT )
					float sG, cG;
					sincos( T * 0.55f, sG, cG );
					float3 gN = MaliangSafeNormalize( Input.Normal, float3( 0.0f, 0.0f, 1.0f ) );
					float3 gT = MaliangSafeNormalize( Input.Tangent, float3( 1.0f, 0.0f, 0.0f ) );
					float3 gB = MaliangSafeNormalize( Input.Bitangent, float3( 0.0f, 1.0f, 0.0f ) );
					float3 gV = MaliangSafeNormalize( CameraPosition - Input.WorldSpacePos, gN );
					float3 gVts = MaliangSafeNormalize( float3( -dot( gV, gT ), -dot( gV, gB ), max( abs( dot( gV, gN ) ), 0.35f ) ), float3( 0.0f, 0.0f, 1.0f ) );
					float3 ro = MaliangRotY( float3( p * 1.12f, 0.25f ) - gVts * 3.10f, cG, sG );
					float3 rd = MaliangRotY( gVts, cG, sG );
					float3 hitP, hitN;
					float slabTh;
					bool hitG = MaliangAtomGoursatCrystal( ro, rd, float3( 0.0f, -1.0f, 0.26f ), 1.65f, hitP, hitN, slabTh );
					clip( hitG ? 1.0f : -1.0f );
					float3 Vg = -rd;
					float NoVg = saturate( abs( dot( hitN, Vg ) ) );
					float3 BeerG = exp( -float3( 0.72f, 0.24f, 0.18f ) * slabTh );
					SLightingProperties LPg = GetSunLightingProperties( Input.WorldSpacePos, ShadowTexture );
					float3 EnvG = PdxTexCubeLod( EnvironmentMap, mul( CastTo3x3( LPg._CubemapYRotation ), reflect( -Vg, hitN ) ), 0.35f ).rgb * LPg._CubemapIntensity;
					float tVg = 1.0f - NoVg;
					float Fg = 0.06f + 0.94f * ( tVg * tVg * tVg * tVg * tVg );
					float3 CryCol = lerp( float3( 0.22f, 0.78f, 0.72f ) * BeerG, EnvG * 1.45f, Fg ) + MaliangAtomCosinePalette( NoVg + T * 0.15f, vec3( 0.5f ), vec3( 0.5f ), vec3( 1.0f ), float3( 0.0f, 0.33f, 0.67f ) ) * ( Fg * 0.55f );
					float AlphaG = MaliangApplyOpacity( saturate( ( 0.78f + 0.22f * Fg ) * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					return MaliangPackOutput( float4( MaliangToneGuard( CryCol * ML_CFG_GLOBAL_GLOW, 0.86f, 2.15f, 0.04f ), AlphaG ), vec4( 0.0f ) );
				#else
					float rD = length( p );
					clip( 0.99f - rD );
					float confScale;
					float2 dUV = MaliangAtomConformalDroste( p, float2( 0.14f * cos( T * 0.4f ), 0.14f * sin( T * 0.4f ) ), 0.22f, 0.95f, 1.0f, 1.0f, T * 0.18f, confScale );
					float2 bz1 = MaliangAtomQuadBezierSDF( dUV, float2( -0.42f, -0.25f ), float2( 0.0f, 0.52f ), float2( 0.42f, -0.25f ) );
					float2 bz2 = MaliangAtomQuadBezierSDF( dUV, float2( -0.35f, 0.24f ), float2( 0.0f, -0.45f ), float2( 0.35f, 0.24f ) );
					float runeD = min( bz1.x, bz2.x ) / max( confScale, 0.25f );
					float fwD = max( uvFoot * 2.2f, 0.005f );
					float runeInk = 1.0f - smoothstep( 0.018f, 0.018f + fwD, runeD );
					float angD = MaliangSafeAtan2( p.y, p.x ) + 3.14159265f;
					float dashRing = MaliangAtomDashSDF( angD, 6.2831853f, 0.392699f, 0.56f, fwD * 1.4f ) * exp( -( rD - 0.86f ) * ( rD - 0.86f ) * 420.0f );
					float energyD = saturate( runeInk * 1.15f + dashRing * 1.25f );
					float3 palD = MaliangAtomCosinePalette( rD * 0.85f - T * 0.22f, vec3( 0.55f ), vec3( 0.45f ), vec3( 1.0f ), float3( 0.00f, 0.15f, 0.35f ) );
					float3 ColD = lerp( palD, float3( 1.00f, 0.92f, 0.58f ), saturate( dashRing + runeInk * 0.55f ) ) * ( 1.45f * energyD );
					float AlphaD = MaliangApplyOpacity( saturate( energyD * ( 1.0f - smoothstep( 0.92f, 0.99f, rD ) ) * ML_CFG_GLOBAL_OPACITY ), Input.Position.xy, Input.InstanceIndex );
					clip( AlphaD - 0.01f );
					return MaliangPackOutput( float4( MaliangToneGuard( ColD * ML_CFG_GLOBAL_GLOW, 0.86f, 2.20f, 0.05f ), AlphaD ), vec4( 0.0f ) );
				#endif
			}
		]]
	}

	Code
	[[
		float2 MaliangVolNoise3DLod0( float3 P, float WarpAmp )
		{
			float z0 = floor( P.z );
			float zf = P.z - z0;
			float w = zf * zf * ( 3.0f - 2.0f * zf );
			float2 off0 = float2( z0 * 0.381966f, z0 * 0.618034f );
			float2 off1 = off0 + float2( 0.381966f, 0.618034f );
			float4 a = PdxTex2DLod0( MaliangNoiseLUT, P.xy + off0 );
			float2 adv = ( a.ba - 0.5f ) * WarpAmp;
			float4 b = PdxTex2DLod0( MaliangNoiseLUT, P.xy + off1 + adv );
			return lerp( a.rg, b.rg, w );
		}

		float MaliangVolCloudDensity( float3 pLoc, float3 VolCenter, float3 InvRadii, float T, float IsHeadSp, float DetailMode )
		{
			float3 q = ( pLoc - VolCenter ) * InvRadii;
			float r2 = dot( q, q );
			if ( r2 >= 0.98f )
			{
				return 0.0f;
			}
			float env = 1.0f - smoothstep( 0.36f, 0.98f, r2 );
			float vertProf = smoothstep( -0.99f, -0.58f, q.y ) * ( 1.0f - smoothstep( 0.35f, 0.98f, q.y ) * 0.35f );
			float bodyClear = MaliangSoftBodyFade( pLoc, IsHeadSp, ML_CFG_SDF_SOFTNESS );
			float shape = env * vertProf * bodyClear;
			if ( shape <= 0.005f )
			{
				return 0.0f;
			}

			float spd = ML_CFG_MIST_SPEED * ML_CFG_GLOBAL_SPEED;
			float turb = ML_CFG_MIST_TURB * ML_CFG_GLOBAL_TURBULENCE;
			float invSc = 1.0f / max( ML_CFG_MIST_SCALE * ML_CFG_GLOBAL_SCALE, 0.25f );

			#ifdef MALIANG_VOL_VORTEX
				float swirlRate = 0.092f * spd * ML_CFG_GLOBAL_VORTEX;
				float helixTwist = 1.15f;
				float turbBoost = 1.45f;
			#else
				float swirlRate = 0.042f * spd * ML_CFG_GLOBAL_VORTEX;
				float helixTwist = 0.58f;
				float turbBoost = 1.00f;
			#endif

			float orbitAng = -frac( T * swirlRate ) * 6.2831853f + q.y * helixTwist;
			float sOrb, cOrb;
			sincos( orbitAng, sOrb, cOrb );
			float3 pSpine = float3( pLoc.x, pLoc.y - VolCenter.y, pLoc.z );
			float3 pCirc = MaliangRotY( pSpine, cOrb, sOrb );
			pCirc.y += VolCenter.y;

			float rXZ = length( pLoc.xz );
			float domeArch = ( 1.0f - saturate( rXZ * 0.011f ) ) * 14.0f;
			pCirc += float3( -T * ( 5.6f * spd ), -T * ( 8.4f * spd ) - domeArch, 0.0f );

			float3 curl1 = MaliangBeltramiCurl3D( pCirc * ( 0.135f * invSc ), T * ( 0.48f * spd ) ) * ( 11.5f * turb * turbBoost );
			float3 pFlow = pCirc + curl1;
			if ( DetailMode > 0.5f )
			{
				float3 curl2 = MaliangBeltramiCurl3DRot( ( pCirc + curl1 * 0.62f ) * ( 0.34f * invSc ) + float3( 3.1f, 1.7f, 2.3f ), -T * ( 0.85f * spd ) ) * ( 4.8f * turb * turbBoost );
				pFlow += curl2;
			}

			float3 uvw = pFlow * ( 0.0080f * invSc );
			float2 vN = MaliangVolNoise3DLod0( float3( uvw.xy, uvw.z * 2.2f ), 0.26f * turb * turbBoost );

			float3 gP = pFlow * ( 0.050f * invSc );
			float gyr1 = dot( sin( gP ), cos( gP.yzx ) );
			float billow = saturate( 0.50f + 0.34f * gyr1 );
			if ( DetailMode > 0.5f )
			{
				float boilPh = frac( T * ( 0.085f * spd ) ) * 6.2831853f;
				float3 gP2 = gP * 2.18f + float3( 1.7f + curl1.x * 0.08f, -boilPh, 2.9f + curl1.z * 0.08f );
				float gyr2 = dot( sin( gP2 ), cos( gP2.yzx ) );
				billow = saturate( 0.50f + 0.27f * gyr1 + 0.19f * gyr2 );
			}

			float fbm3D = vN.x * 0.34f + vN.y * 0.44f + billow * 0.22f;
			float shapeSoft = sqrt( shape );
			return smoothstep( 0.26f, 0.72f, fbm3D * ( 0.58f + 0.76f * shapeSoft ) ) * shapeSoft;
		}
	]]

	MainCode PS_maliang_vol_cloud
	{
		Input = "VS_OUTPUT_MALIANG"
		Output = "PS_MALIANG_OUT"
		Code
		[[
			PDX_MAIN
			{
				float T = MaliangTime();
				float bs = max( ML_CFG_BODY_SCALE, 0.25f );
				float3 BoneShift = float3( Input.UV1.x, Input.UV1.y, Input.UV2.y );
				#ifdef MALIANG_VOL_BODY_SPACE
					float3 VolCenter = float3( 0.0f, 102.0f * bs, 48.0f * bs ) + BoneShift * 0.35f;
					float IsHeadSp = 0.0f;
				#else
					float3 VolCenter = float3( 0.0f, -54.0f * bs, 48.0f * bs ) + BoneShift * 0.35f;
					float IsHeadSp = 1.0f;
				#endif
				float3 VolRadii = float3( 88.0f * bs, 96.0f * bs, 30.0f * bs );
				float3 InvRadii = 1.0f / max( VolRadii, vec3( 1.0f ) );

				float3 Ro = Input.Bitangent;
				float3 PExit = Input.Tangent;
				float3 RayVec = PExit - Ro;
				float ExitDist = length( RayVec );
				clip( ExitDist - 1e-3f );
				float3 Rd = RayVec / ExitDist;

				float3 oc = ( Ro - VolCenter ) * InvRadii;
				float3 rdE = Rd * InvRadii;
				float a = dot( rdE, rdE );
				float b = dot( oc, rdE );
				float c = dot( oc, oc ) - 1.0f;
				float disc = b * b - a * c;
				clip( disc - 1e-5f );

				float sDisc = sqrt( disc );
				float invA = 1.0f / max( a, 1e-6f );
				float tNearClip = max( Input.UV2.x, 0.05f );
				float tEnter = max( ( -b - sDisc ) * invA, tNearClip );
				float tFar = min( ExitDist, ( -b + sDisc ) * invA );
				float Span = tFar - tEnter;
				clip( Span - 0.5f );

				float3 SunDirL = MaliangSafeNormalize( Input.Normal, float3( 0.36f, 0.82f, -0.44f ) );
				float cosTheta = dot( Rd, SunDirL );
				float phaseHG = 0.68f + 1.85f * MaliangAtomHGPhase( cosTheta, ML_CFG_VOLUME_HG_G, -0.24f, 0.74f );

				float3x3 CubeRotV = CastTo3x3( CubemapYRotation );
				float3 EnvTop = PdxTexCubeLod( EnvironmentMap, mul( CubeRotV, float3( 0.0f, 1.0f, 0.0f ) ), ( PDX_NumMips - 2.0f - PDX_MipOffset ) ).rgb * CubemapIntensity;
				float3 EnvBot = PdxTexCubeLod( EnvironmentMap, mul( CubeRotV, float3( 0.0f, -1.0f, 0.0f ) ), ( PDX_NumMips - 1.0f - PDX_MipOffset ) ).rgb * CubemapIntensity;
				float3 SceneSky = lerp( vec3( 1.0f ), clamp( EnvTop * 0.85f + vec3( 0.35f ), vec3( 0.35f ), vec3( 1.65f ) ), 0.42f );
				float3 SceneBounce = lerp( vec3( 0.65f ), clamp( EnvBot * 0.90f + vec3( 0.22f ), vec3( 0.20f ), vec3( 1.25f ) ), 0.45f );

				#ifdef MALIANG_VOL_GOLD
					float3 LitCol = float3( 1.18f, 0.98f, 0.56f ) * SceneSky;
					float3 AmbTopCol = float3( 0.92f, 0.74f, 0.38f ) * SceneSky;
					float3 ShadowCol = float3( 0.42f, 0.28f, 0.14f ) * SceneBounce;
					float3 RimCol = float3( 1.24f, 1.08f, 0.72f );
				#elif defined( MALIANG_VOL_ZIQI )
					float3 LitCol = float3( 1.08f, 0.84f, 1.18f ) * SceneSky;
					float3 AmbTopCol = float3( 0.62f, 0.38f, 0.92f ) * SceneSky;
					float3 ShadowCol = float3( 0.24f, 0.14f, 0.44f ) * SceneBounce;
					float3 RimCol = float3( 1.16f, 0.92f, 0.52f );
				#elif defined( MALIANG_VOL_INK )
					float3 LitCol = float3( 0.74f, 0.78f, 0.78f ) * SceneSky;
					float3 AmbTopCol = float3( 0.18f, 0.32f, 0.36f ) * SceneSky;
					float3 ShadowCol = float3( 0.055f, 0.068f, 0.088f ) * SceneBounce;
					float3 RimCol = float3( 0.82f, 0.84f, 0.80f );
				#else
					float3 DiffTint = PdxTex2DLod0( DiffuseMap, float2( 0.5f, 0.5f ) ).rgb;
					float3 TintSafe = lerp( vec3( 1.0f ), saturate( DiffTint * 1.15f + vec3( 0.12f ) ), 0.28f );
					float3 LitCol = float3( 1.08f, 1.10f, 1.12f ) * TintSafe * SceneSky;
					float3 AmbTopCol = float3( 0.72f, 0.86f, 0.94f ) * TintSafe * SceneSky;
					float3 ShadowCol = float3( 0.36f, 0.48f, 0.58f ) * TintSafe * SceneBounce;
					float3 RimCol = float3( 1.14f, 1.12f, 1.06f );
				#endif
				LitCol *= ML_CFG_VOL_CLOUD_TINT;
				AmbTopCol *= ML_CFG_VOL_CLOUD_TINT;
				ShadowCol *= ML_CFG_VOL_CLOUD_TINT;
				RimCol *= lerp( vec3( 1.0f ), ML_CFG_VOL_CLOUD_TINT, 0.65f );

				float Jitter = MaliangSampleBlueNoise( Input.Position.xy );
				float FineStep = Span * 0.04166667f;
				float OptUnit = ( Span / max( VolRadii.z * 2.0f, 1.0f ) ) * 0.04166667f;
				float DensGain = 3.25f * ML_CFG_MIST_OPACITY * ML_CFG_GLOBAL_OPACITY;
				float powderGate = saturate( -cosTheta * 0.5f + 0.5f );

				float3 ScatterRGB = vec3( 0.0f );
				float Trans = 1.0f;
				float tCur = tEnter + Jitter * FineStep;
				bool inEmpty = true;

				for ( int si = 0; si < 18; ++si )
				{
					if ( Trans > 0.025f && tCur < tFar )
					{
						float3 pLoc = Ro + Rd * tCur;
						float dens = MaliangVolCloudDensity( pLoc - BoneShift * 0.35f, VolCenter - BoneShift * 0.35f, InvRadii, T, IsHeadSp, inEmpty ? 0.0f : 1.0f );
						if ( dens > 0.008f )
						{
							if ( inEmpty )
							{
								tCur = max( tEnter, tCur - FineStep * 0.5f );
								pLoc = Ro + Rd * tCur;
								dens = MaliangVolCloudDensity( pLoc - BoneShift * 0.35f, VolCenter - BoneShift * 0.35f, InvRadii, T, IsHeadSp, 1.0f );
								inEmpty = false;
							}
							if ( dens > 0.008f )
							{
								float ds1 = MaliangVolCloudDensity( pLoc - BoneShift * 0.35f + SunDirL * ( 7.0f * bs ), VolCenter - BoneShift * 0.35f, InvRadii, T, IsHeadSp, 0.0f );
								float ds2 = MaliangVolCloudDensity( pLoc - BoneShift * 0.35f + SunDirL * ( 18.0f * bs ), VolCenter - BoneShift * 0.35f, InvRadii, T, IsHeadSp, 0.0f );
								float ds3 = MaliangVolCloudDensity( pLoc - BoneShift * 0.35f + SunDirL * ( 34.0f * bs ), VolCenter - BoneShift * 0.35f, InvRadii, T, IsHeadSp, 0.0f );
								float hGrad = saturate( ( pLoc.y - VolCenter.y ) * InvRadii.y * 0.5f + 0.5f );
								float tauSun = ( dens * 0.40f + ds1 * 0.65f + ds2 * 0.90f + ds3 * 1.15f ) * ( 1.35f * ML_CFG_MIST_OPACITY + 0.42f );
								float msBeer = 0.58f * exp( -tauSun ) + 0.30f * exp( -tauSun * 0.28f ) + 0.12f * exp( -tauSun * 0.07f );
								float powder = lerp( 1.0f, 1.0f - 0.60f * exp( -tauSun * 2.1f ), powderGate * 0.65f );
								float directL = msBeer * powder * phaseHG;
								float silverRim = saturate( ( 1.0f - dens ) * exp( -tauSun * 0.85f ) * saturate( cosTheta * 0.5f + 0.5f ) );
								float3 ambCol = lerp( ShadowCol, AmbTopCol, hGrad );
								float3 stepCol = LitCol * ( directL * ( 0.62f + 0.38f * hGrad ) ) + ambCol * ( 0.44f + 0.46f * exp( -dens * 1.5f ) ) + RimCol * ( silverRim * 0.34f );
								float stepTrans = exp( -dens * DensGain * OptUnit );
								ScatterRGB += Trans * stepCol * ( 1.0f - stepTrans );
								Trans *= stepTrans;
							}
							tCur += FineStep;
						}
						else
						{
							inEmpty = true;
							tCur += FineStep * 2.0f;
						}
					}
				}

				float Alpha = saturate( 1.0f - Trans );
				clip( Alpha - 0.008f );
				float Dith = MaliangApplyOpacity( 1.0f, Input.Position.xy, Input.InstanceIndex );
				float3 FinalRGB = MaliangToneGuard( ScatterRGB * ML_CFG_GLOBAL_GLOW, 0.95f, 2.25f, 0.05f ) * Dith;
				float FinalA = Alpha * Dith;
				return MaliangPackOutput( float4( FinalRGB, FinalA ), vec4( 0.0f ) );
			}
		]]
	}
}
