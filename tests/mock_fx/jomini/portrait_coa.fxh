Code
[[
	void ApplyCoa( VS_OUTPUT_PDXMESHPORTRAIT In, inout float4 Diff, float4 C1, float4 C2, float4 C3, float2 Off, float2 Scale, PdxTextureSampler2D CoaTex, float Mask )
	{
		Diff.rgb = lerp( Diff.rgb, PdxTex2D( CoaTex, In.UV0 * Scale + Off ).rgb * C1.rgb, Mask * 0.25f );
	}
]]
