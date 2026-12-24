float2 vec2( float x ) { return float2( x, x ); }
float2 vec2( float x, float y ) { return float2( x, y ); }
float3 vec3( float x ) { return float3( x, x, x ); }
float3 vec3( float x, float y, float z ) { return float3( x, y, z ); }
float3 vec3( float2 xy, float z ) { return float3( xy, z ); }
float3 vec3( float x, float2 yz ) { return float3( x, yz ); }
float4 vec4( float x ) { return float4( x, x, x, x ); }
float4 vec4( float x, float y, float z, float w ) { return float4( x, y, z, w ); }
float4 vec4( float3 xyz, float w ) { return float4( xyz, w ); }
float4 vec4( float2 xy, float2 zw ) { return float4( xy, zw ); }
#define mod(x,y) ((x) - (y) * floor((x) / (y)))
#define PDX_POSITION SV_Position
#define PDX_COLOR SV_Target
#define PDX_COLOR0 SV_Target0
#define PDX_COLOR1 SV_Target1
#define PDX_MAIN float4 _unused_pdx_main()
#define Create3x3(a,b,c) float3x3(a,b,c)
#define CastTo3x3(m) ((float3x3)(m))
#define GetMatrixData(m,r,c) ((m)[r][c])
#define FixProjectionAndMul(m,v) mul(m,v)
#define PDXMESH_USER_DATA_OFFSET 4
#define PDXMESH_MAX_INFLUENCE 4
#define PDX_MESH_SKINNED_BONES_PER_VERTEX 4
#define PDX_MAX_LIGHT_COUNT 4

#ifdef __spirv__
#define PdxTextureSampler2D Texture2D
#define PdxTextureSamplerCube TextureCube
#define PdxTextureSampler3D Texture3D
#define PdxTextureSampler2DArray Texture2DArray
#define PdxTextureSampler2DCmp Texture2D

#define PdxTex2D(s,uv) ((s).Sample(_ml_shared_samp,(uv)))
#define PdxTex2DLod(s,uv,l) ((s).SampleLevel(_ml_shared_samp,(uv),(l)))
#define PdxTex2DLod0(s,uv) ((s).SampleLevel(_ml_shared_samp,(uv),0))
#define PdxTex2DBias(s,uv,b) ((s).SampleBias(_ml_shared_samp,(uv),(b)))
#define PdxTex2DGrad(s,uv,dx,dy) ((s).SampleGrad(_ml_shared_samp,(uv),(dx),(dy)))
#define PdxTexCube(s,v) ((s).Sample(_ml_shared_samp,(v)))
#define PdxTexCubeLod(s,v,l) ((s).SampleLevel(_ml_shared_samp,(v),(l)))
#define PdxTexCubeLod0(s,v) ((s).SampleLevel(_ml_shared_samp,(v),0))
#define PdxTex2DCmpLod0(s,uv,d) ((s).SampleCmpLevelZero(_ml_shared_cmp_samp,(uv),(d)))
#define PdxTex2DSize(s,sz) ((s).GetDimensions((sz).x,(sz).y))
#else
struct PdxTextureSampler2D { Texture2D _Texture; SamplerState _Sampler; };
struct PdxTextureSamplerCube { TextureCube _Texture; SamplerState _Sampler; };
struct PdxTextureSampler3D { Texture3D _Texture; SamplerState _Sampler; };
struct PdxTextureSampler2DArray { Texture2DArray _Texture; SamplerState _Sampler; };
struct PdxTextureSampler2DCmp { Texture2D _Texture; SamplerComparisonState _Sampler; };

#define PdxTex2D(s,uv) ((s)._Texture.Sample((s)._Sampler,(uv)))
#define PdxTex2DLod(s,uv,l) ((s)._Texture.SampleLevel((s)._Sampler,(uv),(l)))
#define PdxTex2DLod0(s,uv) ((s)._Texture.SampleLevel((s)._Sampler,(uv),0))
#define PdxTex2DBias(s,uv,b) ((s)._Texture.SampleBias((s)._Sampler,(uv),(b)))
#define PdxTex2DGrad(s,uv,dx,dy) ((s)._Texture.SampleGrad((s)._Sampler,(uv),(dx),(dy)))
#define PdxTexCube(s,v) ((s)._Texture.Sample((s)._Sampler,(v)))
#define PdxTexCubeLod(s,v,l) ((s)._Texture.SampleLevel((s)._Sampler,(v),(l)))
#define PdxTexCubeLod0(s,v) ((s)._Texture.SampleLevel((s)._Sampler,(v),0))
#define PdxTex2DCmpLod0(s,uv,d) ((s)._Texture.SampleCmpLevelZero((s)._Sampler,(uv),(d)))
#define PdxTex2DSize(s,sz) ((s)._Texture.GetDimensions((sz).x,(sz).y))
#endif
