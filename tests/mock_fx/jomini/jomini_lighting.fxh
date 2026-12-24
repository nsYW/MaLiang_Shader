ConstantBuffer( JominiLightingMock )
{
	float3   SunDirection;
	float    CubemapIntensity;
	float3   SunDiffuse;
	float    _MockLightPad;
	float4x4 CubemapYRotation;
	float3   AmbientColor;
	float    ShadowFade;
};

struct SMaterialProperties
{
	float3 _DiffuseColor;
	float3 _SpecularColor;
	float3 _Normal;
	float  _PerceptualRoughness;
	float  _Roughness;
	float  _Metalness;
	float  _Specular;
};

struct SLightingProperties
{
	float3   _ToCameraDir;
	float3   _ToLightDir;
	float3   _LightIntensity;
	float    _ShadowTerm;
	float    _CubemapIntensity;
	float4x4 _CubemapYRotation;
};

Code
[[
	SMaterialProperties GetMaterialProperties( float3 Diff, float3 Nrm, float Rough, float Spec, float Metal )
	{
		SMaterialProperties M;
		M._DiffuseColor = Diff * ( 1.0f - Metal );
		M._SpecularColor = lerp( float3( 0.04f, 0.04f, 0.04f ) * Spec * 2.0f, Diff, Metal );
		M._Normal = Nrm;
		M._PerceptualRoughness = Rough;
		M._Roughness = max( Rough * Rough, 0.002f );
		M._Metalness = Metal;
		M._Specular = Spec;
		return M;
	}
	SLightingProperties GetSunLightingProperties( float3 WorldPos, PdxTextureSampler2DCmp ShadowMap )
	{
		SLightingProperties L;
		L._ToCameraDir = normalize( CameraPosition - WorldPos );
		L._ToLightDir = normalize( -SunDirection );
		L._LightIntensity = SunDiffuse;
		L._ShadowTerm = PdxTex2DCmpLod0( ShadowMap, WorldPos.xz * 0.001f, 0.5f );
		L._CubemapIntensity = CubemapIntensity;
		L._CubemapYRotation = CubemapYRotation;
		return L;
	}
	float BurleyToMipSimple( float PerceptualRoughness ) { return PerceptualRoughness * 7.0f; }
	float3 GetSpecularDominantDir( float3 N, float3 R, float Roughness ) { return normalize( lerp( R, N, Roughness * Roughness ) ); }
	float CalcLightFalloff( float Dist, float Radius, float Falloff ) { float d = saturate( 1.0f - Dist / max( Radius, 1e-4f ) ); return d * d / ( 1.0f + Falloff * Dist ); }
	void ApplyClothFresnel( inout float3 Diff, float3 N, float3 V, float Strength ) { Diff += Strength * 0.02f * ( 1.0f - saturate( dot( N, V ) ) ); }
]]
