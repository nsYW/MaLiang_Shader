Code
[[
	float3 UnpackNormal( float4 s ) { float3 n = s.rgb - 0.5f; n.g = -n.g; return n; }
	float3 UnpackRRxGNormal( float4 s ) { float x = s.g * 2.0f - 1.0f; float y = -(s.a * 2.0f - 1.0f); return float3( x, y, sqrt( saturate( 1.0f - x*x - y*y ) ) ); }
	float3 Overlay( float3 a, float3 b ) { return lerp( 2.0f * a * b, 1.0f - 2.0f * (1.0f - a) * (1.0f - b), step( 0.5f, a ) ); }
	float3 ToLinear( float3 c ) { return c * c; }
	float3 ToGamma( float3 c ) { return sqrt( max( c, 0.0f ) ); }
	float3x3 BuildTangentFrame( float3 n, float3 p, float2 uv )
	{
		float3 dp1 = ddx( p );
		float3 dp2 = ddy( p );
		float3 t = normalize( dp1 + float3( 1e-4f, 0.0f, 0.0f ) );
		float3 b = normalize( cross( n, t ) );
		return Create3x3( t, b, n );
	}
]]
