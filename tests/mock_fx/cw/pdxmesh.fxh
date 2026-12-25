Includes = {
	"cw/camera.fxh"
}

VertexStruct VS_INPUT_PDXMESHSTANDARD
{
	float3 Position      : POSITION;
	float3 Normal        : TEXCOORD0;
	float4 Tangent       : TEXCOORD1;
	float2 UV0           : TEXCOORD2;
	#ifdef PDX_MESH_UV1
		float2 UV1       : TEXCOORD3;
	#endif
	#ifdef PDX_MESH_UV2
		float2 UV2       : TEXCOORD4;
	#endif
	uint3  InstanceIndices : TEXCOORD5;
	uint   VertexID : SV_VertexID;
	#ifdef PDX_MESH_SKINNED
		uint4  BoneIndex  : TEXCOORD6;
		float3 BoneWeight : TEXCOORD7;
	#endif
};

VertexStruct VS_INPUT_PDXMESH
{
	float3 Position      : POSITION;
	float3 Normal        : TEXCOORD0;
	float4 Tangent       : TEXCOORD1;
	float2 UV0           : TEXCOORD2;
	float2 UV1           : TEXCOORD3;
	float2 UV2           : TEXCOORD4;
	uint3  InstanceIndices : TEXCOORD5;
	uint4  BoneIndex     : TEXCOORD6;
	float3 BoneWeight    : TEXCOORD7;
	uint   BlendShapeInstanceIndex : TEXCOORD8;
	uint   ObjectInstanceIndex     : TEXCOORD9;
	uint   VertexID                : SV_VertexID;
};

VertexStruct VS_OUTPUT_PDXMESH
{
	float4 Position      : PDX_POSITION;
	float3 Normal        : TEXCOORD0;
	float3 Tangent       : TEXCOORD1;
	float3 Bitangent     : TEXCOORD2;
	float2 UV0           : TEXCOORD3;
	float2 UV1           : TEXCOORD4;
	float2 UV2           : TEXCOORD5;
	float3 WorldSpacePos : TEXCOORD6;
	uint   InstanceIndex : TEXCOORD7;
};

VertexStruct VS_OUTPUT_PDXMESHSHADOWSTANDARD
{
	float4 Position         : PDX_POSITION;
	float3 UV_InstanceIndex : TEXCOORD0;
};

VertexShader =
{
	MainCode VertexPdxMeshStandardShadow
	{
		Input = "VS_INPUT_PDXMESHSTANDARD"
		Output = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Code
		[[
			PDX_MAIN
			{
				VS_OUTPUT_PDXMESHSHADOWSTANDARD Out;
				float4x4 W = PdxMeshGetWorldMatrix( Input.InstanceIndices.y );
				Out.Position = mul( ViewProjectionMatrix, mul( W, float4( Input.Position, 1.0f ) ) );
				Out.UV_InstanceIndex = float3( Input.UV0, asfloat( Input.InstanceIndices.y ) );
				return Out;
			}
		]]
	}
}

PixelShader =
{
	MainCode PixelPdxMeshStandardShadow
	{
		Input = "VS_OUTPUT_PDXMESHSHADOWSTANDARD"
		Output = "void"
		Code
		[[
			PDX_MAIN
			{
			}
		]]
	}
}

BufferTexture Data
{
	type = float4
}

Code
[[
	float4x4 _MockMat4( uint Offset, uint Index, uint Stride )
	{
		uint b = Offset + Index * Stride;
		return float4x4( Data[b], Data[b + 1], Data[b + 2], Data[b + 3] );
	}
	float4x4 PdxMeshGetWorldMatrix( uint InstanceIndex )
	{
		return _MockMat4( InstanceIndex, 0, 4 );
	}
	float4x4 PdxMeshGetJointVertexMatrix( uint OffsetJointIndex )
	{
		return _MockMat4( OffsetJointIndex, 0, 3 );
	}
	float PdxMeshGetOpacity( uint InstanceIndex ) { return Data[InstanceIndex].w; }
	float PdxMeshApplyOpacity( float Alpha, float2 Coord, float Opacity ) { return Alpha * Opacity; }
	VS_INPUT_PDXMESH PdxMeshConvertInput( VS_INPUT_PDXMESHSTANDARD In )
	{
		VS_INPUT_PDXMESH Out;
		Out.Position = In.Position;
		Out.Normal = In.Normal;
		Out.Tangent = In.Tangent;
		Out.UV0 = In.UV0;
		#ifdef PDX_MESH_UV1
			Out.UV1 = In.UV1;
		#else
			Out.UV1 = float2( 0.0f, 0.0f );
		#endif
		#ifdef PDX_MESH_UV2
			Out.UV2 = In.UV2;
		#else
			Out.UV2 = float2( 0.0f, 0.0f );
		#endif
		Out.InstanceIndices = In.InstanceIndices;
		#ifdef PDX_MESH_SKINNED
			Out.BoneIndex = In.BoneIndex;
			Out.BoneWeight = In.BoneWeight;
		#else
			Out.BoneIndex = uint4( 0, 0, 0, 0 );
			Out.BoneWeight = float3( 1.0f, 0.0f, 0.0f );
		#endif
		Out.BlendShapeInstanceIndex = In.InstanceIndices.z;
		Out.ObjectInstanceIndex = In.InstanceIndices.y;
		Out.VertexID = In.VertexID;
		return Out;
	}
	VS_OUTPUT_PDXMESH PdxMeshVertexShaderStandard( VS_INPUT_PDXMESHSTANDARD In )
	{
		VS_INPUT_PDXMESH C = PdxMeshConvertInput( In );
		float4x4 W = PdxMeshGetWorldMatrix( C.InstanceIndices.y );
		float4 wp = mul( W, float4( C.Position, 1.0f ) );
		VS_OUTPUT_PDXMESH Out;
		Out.WorldSpacePos = wp.xyz;
		Out.Position = mul( ViewProjectionMatrix, wp );
		Out.Normal = normalize( mul( (float3x3)W, C.Normal ) );
		Out.Tangent = normalize( mul( (float3x3)W, C.Tangent.xyz ) );
		Out.Bitangent = cross( Out.Normal, Out.Tangent ) * C.Tangent.w;
		Out.UV0 = C.UV0;
		Out.UV1 = C.UV1;
		Out.UV2 = C.UV2;
		Out.InstanceIndex = C.InstanceIndices.y;
		return Out;
	}
]]
