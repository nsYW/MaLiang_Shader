ConstantBuffer( PdxCameraMock )
{
	float4x4 ViewProjectionMatrix;
	float4x4 ViewMatrix;
	float4x4 ProjectionMatrix;
	float4x4 InvViewProjectionMatrix;
	float3   CameraPosition;
	float    ZNear;
	float3   CameraRightDir;
	float    ZFar;
	float3   CameraUpDir;
	float    CameraFov;
	float3   CameraLookAtDir;
	float    CameraAspect;
};
