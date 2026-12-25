#language slang 2026
// Retro CRT Shader for Kitty Terminal Emulator
// Features: CRT Curvature, Curved Text Bloom, Background Edge Preservation,
// Procedural Noise-Textured Scanlines, Phosphor Grain, Rolling Hum Bar, and Specks.

import kitty_custom_shader_types;

static const float WARP = 0.28f;                   // CRT Curvature: 0.0 = flat, 0.28 = classic CRT, 0.40+ = heavy
static const float SCAN = 0.35f;                   // Scanline darkness: 0.0 = none, 0.35 = balanced
static const float ABERRATION = 1.0f;              // Chromatic aberration pixel shift
static const float VIGNETTE = 12.0f;               // Corner glass falloff
static const float BLOOM = 0.50f;                  // Luminous text bloom glow (active in curved state)
static const float BLOOM_THRESHOLD = 0.16f;        // Luminance threshold for text to glow
static const float CRT_ARTIFACTS = 1.0f;           // 1.0 = enable random CRT noise, specks & streaks
static const float4 TINT = float4(0.0f, 0.0f, 0.0f, 0.0f); // Phosphor tint (alpha 0.0 = full color)

// 16-sample golden spiral for circular text bloom
static const float3 samples[16] = {
    float3(0.169376f, 0.985551f, 1.0000f),
    float3(-1.333071f, 0.472146f, 0.7071f),
    float3(-0.846439f, -1.511139f, 0.5773f),
    float3(1.554156f, -1.258809f, 0.5000f),
    float3(1.681364f, 1.474115f, 0.4472f),
    float3(-1.279516f, 2.088741f, 0.4082f),
    float3(-2.457585f, -0.979937f, 0.3780f),
    float3(0.587464f, -2.766746f, 0.3536f),
    float3(2.997716f, 0.117049f, 0.3333f),
    float3(0.413608f, 3.135112f, 0.3162f),
    float3(-3.167150f, 0.984460f, 0.3015f),
    float3(-1.573671f, -3.086026f, 0.2887f),
    float3(2.888203f, -2.158306f, 0.2774f),
    float3(2.715078f, 2.574559f, 0.2673f),
    float3(-2.150407f, 3.221141f, 0.2582f),
    float3(-3.654886f, -1.625364f, 0.2500f)
};

// High-entropy 2D pseudo-random hash
float hash21(float2 p) {
    float3 p3 = frac(float3(p.xyx) * 0.1031f);
    p3 += dot(p3, p3.yzx + 33.33f);
    return frac((p3.x + p3.y) * p3.z);
}

// 1D pseudo-random hash
float hash11(float p) {
    p = frac(p * 0.1031f);
    p *= p + 33.33f;
    p *= p + p;
    return frac(p);
}

// 2D continuous procedural value noise texture
float noise2D(float2 p) {
    float2 i = floor(p);
    float2 f = frac(p);
    float2 u = f * f * (3.0f - 2.0f * f);
    float a = hash21(i);
    float b = hash21(i + float2(1.0f, 0.0f));
    float c = hash21(i + float2(0.0f, 1.0f));
    float d_val = hash21(i + float2(1.0f, 1.0f));
    return lerp(lerp(a, b, u.x), lerp(c, d_val, u.x), u.y);
}

// Warp UV to simulate CRT screen curvature
float2
warp(float2 uv) {
    if (WARP <= 0.001f) return uv;
    float2 dc = abs(0.5f - uv);
    dc *= dc;
    uv.x -= 0.5f;
    uv.x *= 1.0f + (dc.y * (0.35f * WARP));
    uv.x += 0.5f;
    uv.y -= 0.5f;
    uv.y *= 1.0f + (dc.x * (0.45f * WARP));
    uv.y += 0.5f;
    return uv;
}

// Ensure mouse clicks land precisely on the warped characters
public float2
pointer_map(float2 pos, KittyCustomShaderData d) {
    return warp(pos);
}

float
lum(float3 c) {
    return dot(c, float3(0.299f, 0.587f, 0.114f));
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    // Unwarped background sample and color for the current screen pixel
    float4 bg_sample = t.backbuffer.Sample(t.pos);
    float bg_alpha = bg_sample.a;
    float3 bg_color = d.background.rgb;

    float2 uv = warp(t.pos);

    // If outside curved bounds, preserve the solid terminal background color
    if (uv.x < 0.0f || uv.x > 1.0f || uv.y < 0.0f || uv.y > 1.0f) {
        return float4(bg_color, bg_alpha);
    }

    // Sample backbuffer at warped coordinates for curved text
    float4 center = t.backbuffer.Sample(uv);
    float alpha = center.a;

    // Chromatic aberration (subtle electron beam RGB split)
    float2 pixel_step = float2(ABERRATION / float(d.viewport_size_pixels.x), 0.0f);
    float r = t.backbuffer.Sample(uv + pixel_step).r;
    float g = center.g;
    float b = t.backbuffer.Sample(uv - pixel_step).b;
    float3 col = float3(r, g, b);

    // Text Bloom / Phosphor Glow: active in curved state (WARP > 0.0)
    // Disperses light outward from curved text using golden-spiral sampling
    if (WARP > 0.001f && BLOOM > 0.0f) {
        float2 b_step = float2(2.0f) / float2(d.viewport_size_pixels);
        float3 glow = float3(0.0f);
        float total_weight = 0.0f;

        [ForceUnroll]
        for (int i = 0; i < 16; i++) {
            float3 s = samples[i];
            float4 sc = t.backbuffer.Sample(uv + s.xy * b_step);
            float l = lum(sc.rgb);
            float factor = max(0.0f, l - BLOOM_THRESHOLD);
            glow += sc.rgb * (s.z * factor);
            total_weight += s.z;
        }

        if (total_weight > 0.0f) {
            glow /= total_weight;
            col += glow * (BLOOM * 4.0f);
            alpha = clamp(alpha + lum(glow) * BLOOM * 0.4f, 0.0f, 1.0f);
        }
    }

    // Glass Tube Vignette (darkens gently towards corners)
    if (VIGNETTE > 0.0f) {
        float2 vigUV = uv * (1.0f - uv.yx);
        float vig = vigUV.x * vigUV.y * VIGNETTE;
        vig = clamp(pow(vig, 0.16f), 0.0f, 1.0f);
        col *= vig;
    }

    // Phosphor Tint (Monochrome Amber / Green or subtle warmth)
    if (TINT.a > 0.0f) {
        float l = lum(col);
        float3 tinted = l * TINT.rgb;
        col = lerp(col, tinted, TINT.a);
    }

    // -------------------------------------------------------------------------
    // NOISE-TEXTURED SCANLINES & PHOSPHOR SHADOW MASK
    // -------------------------------------------------------------------------
    if (SCAN > 0.0f) {
        float line_y = uv.y * float(d.viewport_size_pixels.y) * t.viewport.w;

        // Sample continuous 2D procedural noise texture along the scanline
        float2 scan_noise_uv = float2(
            uv.x * float(d.viewport_size_pixels.x) * 0.25f,
            line_y * 0.75f
        );
        float noise_tex = noise2D(scan_noise_uv);

        // Analog raster jitter on scanline phase
        float phase_noise = (hash21(float2(floor(line_y), floor(d.timestamp * 12.0f))) - 0.5f) * 0.08f;
        float scanline_base = abs(sin((line_y + phase_noise) * 3.14159265f));

        // The noise texture modulates the depth and profile of each electron beam pass
        float scanline_profile = scanline_base * (0.65f + 0.70f * noise_tex);
        float scanline_darkness = scanline_profile * 0.32f * SCAN;

        // Subtle vertical phosphor grille / shadow mask (Trinitron sub-pixel pitch)
        float grille = 0.93f + 0.07f * sin(uv.x * float(d.viewport_size_pixels.x) * 3.14159265f);
        col = lerp(col * grille, float3(0.0f), clamp(scanline_darkness, 0.0f, 1.0f));
    }

    // -------------------------------------------------------------------------
    // AUTHENTIC CRT RANDOM ARTIFACTS
    // -------------------------------------------------------------------------
    if (CRT_ARTIFACTS > 0.0f) {
        float2 pixel_coord = t.pos * float2(d.viewport_size_pixels);

        // 1. Subtle rolling hum bar (ground-loop refresh drift)
        float hum_phase = t.pos.y - (d.timestamp * 0.10f);
        float hum_bar = sin(hum_phase * 6.2831853f * 2.0f);
        col += col * ((hum_bar * 0.5f + 0.5f) * 0.025f);

        // 2. Micro-phosphor grain (non-repeating subtle shimmer per frame)
        float grain = (hash21(pixel_coord + float2(float(d.frame_counter) * 0.173f, d.timestamp * 13.7f)) - 0.5f) * 0.025f;
        col += col * grain;

        // 3. Faint stuck glass specks (static imperfections on the CRT tube)
        float2 speck_cell = floor(pixel_coord / 4.0f);
        float is_speck = step(0.9993f, hash21(speck_cell));
        col *= (1.0f - is_speck * 0.07f);

        // 4. Random intermittent scanline streak / transient electron blip
        float line_idx = floor(pixel_coord.y);
        float time_bucket = floor(d.timestamp * 7.0f);
        float streak_rnd = hash21(float2(line_idx * 0.37f, time_bucket * 1.61f));
        if (streak_rnd > 0.993f) {
            float streak_center = hash11(time_bucket * 3.17f);
            float dist_x = abs(t.pos.x - streak_center);
            float streak = exp(-dist_x * 9.0f) * 0.07f;
            col += float3(streak);
        }
    }

    return float4(col, alpha);
}
