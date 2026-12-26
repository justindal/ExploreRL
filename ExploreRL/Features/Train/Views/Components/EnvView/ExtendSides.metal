#include <metal_stdlib>
using namespace metal;

[[ stitchable ]] float2 extendSides(float2 position, float4 bounds, float inset) {
    float left = bounds.x + inset + 3;
    float right = max(left, bounds.x + bounds.z - inset - 3);
    return float2(clamp(position.x, left, right), position.y);
}
