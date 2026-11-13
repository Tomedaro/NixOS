#language slang 2026
import kitty_custom_shader_types;

// Linear-light attenuation only: preserve glyph positions, sharpness and alpha.
static const float SCANLINE_STRENGTH = 0.40f;
static const float VIGNETTE_STRENGTH = 0.24f;
static const float SCANLINE_PERIOD_PIXELS = 4.0f;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float row = t.pos.y * float(d.viewport_size_pixels.y);
    // Squared triangle wave: soft scanline bands without a trigonometric lookup.
    float band = abs(frac(row / SCANLINE_PERIOD_PIXELS) - 0.5f) * 2.0f;
    float scanline = 1.0f - SCANLINE_STRENGTH * band * band;
    float2 centered = t.pos * 2.0f - 1.0f;
    float radius = saturate(dot(centered, centered) * 0.5f);
    float vignette = 1.0f - VIGNETTE_STRENGTH * radius * radius;
    return float4(color.rgb * scanline * vignette, color.a);
}
