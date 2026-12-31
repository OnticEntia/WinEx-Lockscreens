// Frosted Veil — minimalist smoked & frosted prism-glass lockscreen (format=32)

float4 lockscreen(float2 uv, float2 px)
{
    float progress = saturate(wx_curtain_progress);
    float seal_flash = saturate(wx_curtain_seal);

    if (progress <= 0.0005)
        return float4(0.0, 0.0, 0.0, 0.0);

    float2 p;
    float aa;
    float span_L;
    float span_R;
    wx_curtain_frame(px, p, aa, span_L, span_R);

    float frost = saturate(opt_frosted);
    float caustic_amt = saturate(opt_caustics);
    float3 c_tint = max(opt_tint, float3(0.04, 0.06, 0.10));
    float3 c_hi = lerp(float3(0.90, 0.95, 1.0), highlight, 0.60);

    // Smooth curtain sweep inward from left & right edges (clear translucent gap at 0.65).
    float close = smoothstep(0.0, 1.0, progress);
    float edge_L = -span_L * (1.0 - close);
    float edge_R = span_R * (1.0 - close);
    float half_w = max(span_L, span_R);

    float dist_left = edge_L - p.x;
    float dist_right = p.x - edge_R;
    float dist_in = max(dist_left, dist_right);
    float sealed = smoothstep(0.97, 1.0, progress); // no see-through line at the seam once shut
    float door_mask = saturate(0.5 + dist_in / (aa * 1.4) + sealed);
    float dist_seam = max(dist_in, 0.0);
    float is_left = step(dist_right, dist_left);
    float side_sign = (is_left > 0.5) ? -1.0 : 1.0;

    // Smoothly wrapped periodic clock so caustic ribbons drift forever without jumps.
    float t = fmod(time, 125.6637);
    float2 drift_a = float2(sin(t * 0.05) * 0.55, cos(t * 0.05) * 0.35);
    float2 drift_b = float2(cos(t * 0.10) * 0.42, sin(t * 0.10) * 0.38);

    // --- 1. Smoked glass base & quiet deep vignette ---
    float edge_dark = 1.0 - 0.34 * saturate(dist_seam / max(half_w, 0.15));
    float v_grad = 1.0 - 0.28 * saturate(abs(p.y) * 1.45);
    float r_norm = length(float2(p.x / max(half_w, 0.2), p.y * 1.65));
    float vignette = 1.0 - 0.38 * saturate(r_norm * r_norm * 0.65);
    float3 glass = (float3(0.015, 0.019, 0.029) + c_tint * 0.032) * edge_dark * v_grad * vignette;

    // --- 2. Soft layered volumetric caustic light ---
    float2 cp1 = float2(p.x * 1.55 + p.y * 0.95, p.y * 2.1 - p.x * 0.45) + drift_a;
    float warp1 = fbm(cp1 * 1.15);
    float ridge1 = 1.0 - abs(fbm(cp1 + warp1 * 1.25) * 2.0 - 1.0);
    float caus1 = pow(saturate(ridge1), 3.4);

    float2 cp2 = float2(p.x * 1.1 - p.y * 1.3, p.y * 1.65 + p.x * 0.55) + drift_b;
    float warp2 = fbm(cp2 * 1.35 + 4.2);
    float ridge2 = 1.0 - abs(fbm(cp2 - warp2 * 0.95 + 8.7) * 2.0 - 1.0);
    float caus2 = pow(saturate(ridge2), 4.0);

    // Soft diagonal sheen riding rigidly with each glass panel.
    float sheet_pos = dist_seam * 0.85 + p.y * 0.48 * side_sign - 0.18;
    float sheen_band = exp(-sheet_pos * sheet_pos * 10.0) * 0.055 + exp(-pow(sheet_pos - 0.26, 2.0) * 42.0) * 0.032;

    float caus_mask = (0.42 + 0.58 * smoothstep(1.25, 0.08, r_norm));
    float3 caus_col = lerp(c_tint, c_hi, 0.50) * caus1 * 0.22
        + lerp(float3(0.42, 0.68, 0.98), c_tint, 0.45) * caus2 * 0.16;
    glass += caus_col * caustic_amt * caus_mask;
    glass += lerp(c_hi, c_tint, 0.28) * sheen_band * (0.55 + 0.55 * caustic_amt);

    // --- 3. Frosted-glass micro-grain & subtle optical bevel ---
    float grain_hi = (hash(floor(px * 0.5)) - 0.5) * 0.036;
    float grain_soft = (noise(p * 115.0 + float2(side_sign * 9.0, 0.0)) - 0.5) * 0.022;
    float edge_frost = exp(-dist_seam * 7.5);
    float frost_strength = frost * (0.28 + 0.72 * edge_frost);
    glass += lerp(c_hi, c_tint, 0.35) * (0.042 * frost * edge_frost + (grain_hi + grain_soft) * frost_strength);

    // Soft frosted thickness bevel along each curtain edge.
    float bevel = exp(-pow((dist_seam - 0.030) / 0.016, 2.0)) * 0.055 * (0.4 + 0.6 * frost);
    float bevel_line = exp(-pow((dist_seam - 0.058) / (aa * 1.6), 2.0)) * 0.065;
    // Quiet legibility cushion behind the clock / date / wake prompt band when sealed:
    // the seam and its fine lines fade out here and return above and below the text.
    float clock_zone = smoothstep(0.62, 0.98, progress)
        * smoothstep(0.30, 0.07, abs(p.x))
        * smoothstep(-0.04, 0.06, p.y)
        * smoothstep(0.50, 0.41, p.y); // the wake prompt sits near 0.37
    glass += lerp(c_hi, c_tint, 0.35) * (bevel + bevel_line * (1.0 - clock_zone));

    // Delicate prism dispersion fringes hugging each vertical glass edge.
    float disp_w = max(aa * 3.8, 0.0045);
    float disp_r = exp(-pow((dist_seam - 0.0035) / disp_w, 2.0));
    float disp_g = exp(-pow((dist_seam - 0.0085) / (disp_w * 1.25), 2.0));
    float disp_b = exp(-pow((dist_seam - 0.0145) / (disp_w * 1.55), 2.0));
    float3 prism = float3(disp_r * 0.14, disp_g * 0.11, disp_b * 0.17) + c_tint * disp_g * 0.12;
    float disp_env = (0.35 + 0.65 * frost) * (0.65 + 0.35 * (1.0 - saturate(abs(p.y) * 1.15)));
    glass += prism * disp_env * (1.0 - clock_zone);

    float quiet_factor = 1.0 - 0.88 * clock_zone;
    glass = lerp(float3(0.011, 0.014, 0.022) + c_tint * 0.010, glass, lerp(1.0, 0.38, clock_zone));

    // Fine vertical glass edge hairline + hushed seal bloom.
    float breath = 0.5 + 0.5 * sin(t * 0.8);
    float hairline = exp(-dist_seam * 340.0) * (0.58 + 0.62 * seal_flash) * (1.0 - clock_zone);
    float edge_bloom = exp(-dist_seam * 22.0) * (0.14 + 0.32 * seal_flash + 0.03 * breath) * quiet_factor;
    glass += lerp(c_tint, c_hi, 0.66) * hairline;
    glass += c_tint * edge_bloom;

    // --- 4. Translucent open gap with delicate frosted-edge bloom ---
    float gap_dist = max(-dist_in, 0.0);
    float gap_bloom = exp(-gap_dist * 16.0);
    float gap_mist = exp(-gap_dist * 5.0) * (0.35 + 0.65 * frost);
    float gap_alpha = saturate((0.06 + 0.22 * gap_bloom + 0.10 * gap_mist) * close);
    float3 gap_col = lerp(float3(0.008, 0.011, 0.018), c_tint * 0.28 + c_hi * 0.06, gap_bloom * 0.55)
        + lerp(c_tint, c_hi, 0.55) * exp(-gap_dist * 90.0) * (0.20 + 0.18 * frost + 0.18 * seal_flash);

    float3 col = lerp(gap_col, glass, door_mask);
    float alpha = saturate(max(door_mask, gap_alpha));

    // Smooth entry fade at very start.
    float master_fade = smoothstep(0.0, 0.06, progress);
    alpha *= master_fade;

    col += (hash(px + frac(time)) - 0.5) / 255.0;
    return float4(saturate(col), alpha);
}
