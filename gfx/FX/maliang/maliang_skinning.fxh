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
