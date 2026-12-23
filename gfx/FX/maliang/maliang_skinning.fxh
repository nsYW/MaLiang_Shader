VertexShader =
{
	Code
	[[
		void MaliangLoadJointCols( uint OffsetJointIndex, out float3 C0, out float3 C1, out float3 C2, out float3 C3 )
		{
			uint b = OffsetJointIndex * 3;
			float4 j0 = JointVertexMatrices[b];
			float4 j1 = JointVertexMatrices[b + 1];
			float4 j2 = JointVertexMatrices[b + 2];
			C0 = j0.xyz;
			C1 = float3( j0.w, j1.xy );
			C2 = float3( j1.zw, j2.x );
			C3 = j2.yzw;
		}

		float4 MaliangMat3ToQuat( float3 C0, float3 C1, float3 C2 )
		{
			float3 R0 = MaliangSafeNormalize( C0, float3( 1.0f, 0.0f, 0.0f ) );
			float3 R1 = MaliangSafeNormalize( C1 - R0 * dot( C1, R0 ), float3( 0.0f, 1.0f, 0.0f ) );
			float3 R2 = MaliangSafeNormalize( cross( R0, R1 ), float3( 0.0f, 0.0f, 1.0f ) );
			if ( dot( R2, C2 ) < 0.0f ) { R2 = -R2; }
			float tr = R0.x + R1.y + R2.z;
			float4 q;
			if ( tr > 0.0f )
			{
				float s = sqrt( tr + 1.0f ) * 2.0f;
				q = float4( ( R1.z - R2.y ) / s, ( R2.x - R0.z ) / s, ( R0.y - R1.x ) / s, 0.25f * s );
			}
			else if ( R0.x > R1.y && R0.x > R2.z )
			{
				float s = sqrt( max( 1.0f + R0.x - R1.y - R2.z, 1e-6f ) ) * 2.0f;
				q = float4( 0.25f * s, ( R1.x + R0.y ) / s, ( R2.x + R0.z ) / s, ( R1.z - R2.y ) / s );
			}
			else if ( R1.y > R2.z )
			{
				float s = sqrt( max( 1.0f + R1.y - R0.x - R2.z, 1e-6f ) ) * 2.0f;
				q = float4( ( R1.x + R0.y ) / s, 0.25f * s, ( R2.y + R1.z ) / s, ( R2.x - R0.z ) / s );
			}
			else
			{
				float s = sqrt( max( 1.0f + R2.z - R0.x - R1.y, 1e-6f ) ) * 2.0f;
				q = float4( ( R2.x + R0.z ) / s, ( R2.y + R1.z ) / s, 0.25f * s, ( R0.y - R1.x ) / s );
			}
			float qLen = max( length( q ), 1e-6f );
			return q / qLen;
		}

		float3 MaliangQuatRotate( float4 q, float3 v )
		{
			float3 t = 2.0f * cross( q.xyz, v );
			return v + q.w * t + cross( q.xyz, t );
		}

		void MaliangSkinExactLBS(
			VS_INPUT_PDXMESH In,
			uint JointsInstanceIndex,
			inout float3 Pos,
			inout float3 Nrm,
			inout float3 Tan )
		{
			#ifdef PDX_MESH_SKINNED
				float4 W = float4( In.BoneWeight.xyz, 1.0f - In.BoneWeight.x - In.BoneWeight.y - In.BoneWeight.z );
				float3 C0, C1, C2, C3;
				float FrobAvg;

				#ifdef MALIANG_DQS_SKIN
					if ( W.x <= 0.999f )
					{
						float4 qrSum = vec4( 0.0f );
						float4 qdSum = vec4( 0.0f );
						float4 qRef = float4( 0.0f, 0.0f, 0.0f, 1.0f );
						float scaleAvg = 0.0f;
						for ( int di = 0; di < PDXMESH_MAX_INFLUENCE; ++di )
						{
							float wi = W[di];
							if ( wi <= 1e-5f ) { continue; }
							float3 b0, b1, b2, b3;
							MaliangLoadJointCols( In.BoneIndex[di] + JointsInstanceIndex, b0, b1, b2, b3 );
							float4 qi = MaliangMat3ToQuat( b0, b1, b2 );
							if ( di == 0 ) { qRef = qi; }
							float sgn = ( dot( qRef, qi ) < 0.0f ) ? -1.0f : 1.0f;
							float sw = wi * sgn;
							float4 qdi = float4(
								 0.5f * (  b3.x * qi.w + b3.y * qi.z - b3.z * qi.y ),
								 0.5f * ( -b3.x * qi.z + b3.y * qi.w + b3.z * qi.x ),
								 0.5f * (  b3.x * qi.y - b3.y * qi.x + b3.z * qi.w ),
								-0.5f * (  b3.x * qi.x + b3.y * qi.y + b3.z * qi.z )
							);
							qrSum += qi * sw;
							qdSum += qdi * sw;
							scaleAvg += ( length( b0 ) + length( b1 ) + length( b2 ) ) * ( 0.333333f * wi );
						}
						float invL = 1.0f / max( length( qrSum ), 1e-6f );
						float4 qr = qrSum * invL;
						float4 qd = qdSum * invL;
						float3 dTrans = 2.0f * ( qr.w * qd.xyz - qd.w * qr.xyz + cross( qr.xyz, qd.xyz ) );
						float3 dPos = MaliangQuatRotate( qr, Pos * max( scaleAvg, 0.05f ) ) + dTrans;
						float3 dNrm = MaliangSafeNormalize( MaliangQuatRotate( qr, Nrm ), float3( 0.0f, 1.0f, 0.0f ) );
						float3 dTan = MaliangSafeNormalize( MaliangQuatRotate( qr, Tan ), float3( 1.0f, 0.0f, 0.0f ) );
						float3 TanFbD = ( abs( dNrm.y ) < 0.99f ) ? float3( 0.0f, 1.0f, 0.0f ) : float3( 1.0f, 0.0f, 0.0f );
						dTan = MaliangSafeNormalize( dTan - dNrm * dot( dTan, dNrm ), MaliangSafeNormalize( cross( TanFbD, dNrm ), float3( 1.0f, 0.0f, 0.0f ) ) );
						Pos = dPos;
						Nrm = dNrm;
						Tan = dTan;
						return;
					}
				#endif

				if ( W.x > 0.999f )
				{
					MaliangLoadJointCols( In.BoneIndex.x + JointsInstanceIndex, C0, C1, C2, C3 );
					FrobAvg = dot( C0, C0 ) + dot( C1, C1 ) + dot( C2, C2 );
				}
				else
				{
					C0 = vec3( 0.0f ); C1 = vec3( 0.0f ); C2 = vec3( 0.0f ); C3 = vec3( 0.0f );
					FrobAvg = 0.0f;
					for ( int i = 0; i < PDXMESH_MAX_INFLUENCE; ++i )
					{
						float wi = W[i];
						float3 b0, b1, b2, b3;
						MaliangLoadJointCols( In.BoneIndex[i] + JointsInstanceIndex, b0, b1, b2, b3 );
						C0 += b0 * wi;
						C1 += b1 * wi;
						C2 += b2 * wi;
						C3 += b3 * wi;
						FrobAvg += ( dot( b0, b0 ) + dot( b1, b1 ) + dot( b2, b2 ) ) * wi;
					}
				}

				float3 PosS = C0 * Pos.x + C1 * Pos.y + C2 * Pos.z + C3;
				float3 TanS = C0 * Tan.x + C1 * Tan.y + C2 * Tan.z;
				float3 Cof0 = cross( C1, C2 );
				float3 Cof1 = cross( C2, C0 );
				float3 Cof2 = cross( C0, C1 );
				float DetSign = ( dot( C0, Cof0 ) < 0.0f ) ? -1.0f : 1.0f;
				float3 NrmS = MaliangSafeNormalize( ( Cof0 * Nrm.x + Cof1 * Nrm.y + Cof2 * Nrm.z ) * DetSign, float3( 0.0f, 1.0f, 0.0f ) );

				float FrobLBS = dot( C0, C0 ) + dot( C1, C1 ) + dot( C2, C2 );
				float Collapse = saturate( 1.0f - FrobLBS / ( FrobAvg + 1e-5f ) );
				PosS += NrmS * ( Collapse * 1.45f );

				float3 TanFallback = ( abs( NrmS.y ) < 0.99f ) ? float3( 0.0f, 1.0f, 0.0f ) : float3( 1.0f, 0.0f, 0.0f );
				TanS = MaliangSafeNormalize( TanS - NrmS * dot( TanS, NrmS ), MaliangSafeNormalize( cross( TanFallback, NrmS ), float3( 1.0f, 0.0f, 0.0f ) ) );
				Pos = PosS;
				Nrm = NrmS;
				Tan = TanS;
			#endif
		}

		void MaliangSkinPosOnly( VS_INPUT_PDXMESH In, uint JointsInstanceIndex, inout float3 Pos )
		{
			#ifdef PDX_MESH_SKINNED
				float4 W = float4( In.BoneWeight.xyz, 1.0f - In.BoneWeight.x - In.BoneWeight.y - In.BoneWeight.z );
				float3 C0 = vec3( 0.0f ); float3 C1 = vec3( 0.0f ); float3 C2 = vec3( 0.0f ); float3 C3 = vec3( 0.0f );
				for ( int i = 0; i < PDXMESH_MAX_INFLUENCE; ++i )
				{
					float wi = W[i];
					float3 b0, b1, b2, b3;
					MaliangLoadJointCols( In.BoneIndex[i] + JointsInstanceIndex, b0, b1, b2, b3 );
					C0 += b0 * wi; C1 += b1 * wi; C2 += b2 * wi; C3 += b3 * wi;
				}
				Pos = C0 * Pos.x + C1 * Pos.y + C2 * Pos.z + C3;
			#endif
		}
	]]
}
