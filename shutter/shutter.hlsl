// Carbon Shutters — motorized anodized-carbon louver lockscreen (format=32)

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

    // Weighted architectural slide that still shows a clear mid-close opening.
    float close = smoothstep(0.0, 1.0, progress);
    float slat_n = max(6.0, round(opt_slats));
    float sheen = saturate(opt_sheen);
    float3 c_tint = max(opt_tint, float3(0.04, 0.05, 0.08));
    float3 c_hi = lerp(float3(0.88, 0.93, 1.0), highlight, 0.65);

    // Horizontal interlock sits slightly above the clock band (0.02..0.28).
    float seam_y = -0.06;

    // Both halves start just outside the picture. With one shared anchor the
    // canvas can reach past the anchor monitor (taller or stacked monitors).
    float top_start = -0.505;
    float bot_start = 0.505;
    if (wx_curtain_single > 0.5)
    {
        top_start = min(top_start, p.y - px.y * aa - 0.005);
        bot_start = max(bot_start, p.y + (resolution.y - px.y) * aa + 0.005);
    }
    float top_edge = lerp(top_start, seam_y, close);
    float bot_edge = lerp(bot_start, seam_y, close);

    float dist_top = top_edge - p.y;
    float dist_bot = p.y - bot_edge;
    float dist_in = max(dist_top, dist_bot);
    float sealed = smoothstep(0.97, 1.0, progress); // no see-through line at the seam once shut
    float shutter_mask = saturate(0.5 + dist_in / (aa * 1.4) + sealed);
    float is_top = step(dist_bot, dist_top);
    float local_y = max(dist_in, 0.0);

    // Recessed edge guide rails pinned to the monitor/frame edges.
    float edge_d = min(p.x + span_L, span_R - p.x);
    float rail_w = 0.044;
    float rail_alpha_in = smoothstep(0.0, 0.14, progress);
    float rail_mask = saturate(0.5 + (rail_w - edge_d) / (aa * 1.3)) * rail_alpha_in;
    float rail_slot = smoothstep(0.008, 0.014, edge_d) * smoothstep(0.032, 0.025, edge_d);
    float rail_bevel = exp(-pow((edge_d - rail_w) / (aa * 1.4), 2.0));
    float rail_inner_lip = exp(-pow((edge_d - 0.033) / (aa * 1.1), 2.0));
    float rail_outer_lip = exp(-pow((edge_d - 0.011) / (aa * 1.1), 2.0));

    // Subtle vertical brushed texture on guide rails.
    float rail_brush = (noise(float2(edge_d * 520.0, p.y * 26.0)) - 0.5) * 0.016;
    // Recessed detent ticks along the inner guide channel.
    float detent_y = frac((p.y + 0.5) * slat_n) - 0.5;
    float detent = exp(-pow(detent_y / 0.055, 2.0)) * smoothstep(0.017, 0.021, edge_d) * smoothstep(0.028, 0.024, edge_d);

    float3 rail_col = float3(0.016, 0.019, 0.026) + rail_brush;
    rail_col *= 1.0 - 0.52 * rail_slot;
    rail_col += lerp(c_hi, c_tint, 0.30) * (rail_bevel * (0.14 + 0.16 * sheen) + rail_inner_lip * 0.07 + rail_outer_lip * 0.05);
    rail_col += c_tint * detent * (0.14 + 0.18 * close);
    rail_col += c_tint * rail_slot * exp(-abs(p.y - seam_y) * 14.0) * (0.20 + 0.45 * seal_flash);

    // --- Louver geometry (moving rigidly with each shutter half) ---
    float slat_h = 1.0 / slat_n;
    float bar_h = slat_h * 0.58;
    float in_bar = step(local_y, bar_h);
    float body_y = max(local_y - bar_h, 0.0);
    float s_idx = floor(body_y / slat_h);
    float sv = frac(body_y / slat_h); // 0 = leading edge toward seam, 1 = trailing edge

    // Cascading louver tilt: angled while moving, snapping flush when sealed.
    float slat_lock = smoothstep(0.55, 1.0, progress + (s_idx * 0.025) * (1.0 - progress));
    float tilt = (1.0 - slat_lock) * 0.55;

    // Anodized carbon weave + horizontal brushed grain.
    float weave_a = sin(p.x * 260.0 + local_y * 260.0) * 0.5 + 0.5;
    float weave_b = sin(p.x * 260.0 - local_y * 260.0) * 0.5 + 0.5;
    float weave = (weave_a * 0.5 + weave_b * 0.5 - 0.5) * 0.011;
    float brush = (noise(float2(p.x * 20.0, local_y * 380.0)) - 0.5) * 0.019;
    float macro_tone = (hash(float2(s_idx + is_top * 31.0, 3.7)) - 0.5) * 0.011;

    // Curved anodized slat profile and chamfered edge lighting.
    float face_tilt = (sv - 0.5) * 2.0; // -1 at leading edge, +1 at trailing edge
    float light_dir = lerp(-0.55, 0.35, is_top); // subtle overhead key light
    float slat_norm = saturate(0.54 + (face_tilt * light_dir - tilt * 0.35) * 0.48);
    float crease = smoothstep(0.0, 0.085, sv) * smoothstep(1.0, 0.90, sv);
    float contact_shadow = 1.0 - 0.68 * exp(-sv * 18.0) - 0.42 * exp(-(1.0 - sv) * 24.0);

    // Metallic bevel specular along each slat's chamfered leading edge.
    float chamfer_lead = exp(-pow((sv - 0.085) / 0.032, 2.0)) * (0.72 + 0.28 * (1.0 - is_top));
    float chamfer_trail = exp(-pow((sv - 0.915) / 0.028, 2.0)) * 0.38;
    float broad_spec = pow(max(1.0 - abs(face_tilt + 0.25 + (1.0 - is_top) * 0.35), 0.0), 2.8);

    // Subtle horizontal sweep highlight along X (gives curved anodized depth).
    float x_falloff = 1.0 - 0.26 * saturate(abs(p.x) / max(max(span_L, span_R), 0.2));
    float3 base_carbon = float3(0.027, 0.031, 0.042) + c_tint * 0.014;
    float3 slat_col = (base_carbon * (0.72 + 0.62 * slat_norm) + weave + brush + macro_tone) * contact_shadow * x_falloff;

    float3 spec_col = lerp(c_hi, c_tint, 0.26);
    slat_col += spec_col * (
        chamfer_lead * (0.068 + 0.115 * sheen)
        + chamfer_trail * (0.028 + 0.048 * sheen)
        + broad_spec * (0.022 + 0.044 * sheen) * crease
    ) * x_falloff;

    // Tiny subtle status accent line tucked inside the gap behind slats when tilted open.
    float tilt_glow = exp(-sv * 16.0) * tilt * 0.08;
    slat_col += c_tint * tilt_glow;

    // --- Heavier machined leading interlock bar on both shutters ---
    float bv = saturate(local_y / max(bar_h, 1e-4));
    float bar_groove = exp(-pow((bv - 0.52) / 0.08, 2.0));
    float bar_hi_line = exp(-pow((bv - 0.22) / 0.06, 2.0));
    float bar_back_crease = exp(-(1.0 - bv) * 18.0);
    float3 bar_col = (float3(0.022, 0.026, 0.036) + c_tint * 0.020 + brush * 0.8) * x_falloff;
    bar_col *= 1.0 - 0.55 * bar_groove - 0.42 * bar_back_crease;
    bar_col += spec_col * bar_hi_line * (0.06 + 0.10 * sheen) * x_falloff;
    // Slight dark chamfer at top/bottom edge of interlock bar.
    bar_col *= 1.0 - 0.35 * exp(-pow((bv - 0.96) / 0.05, 2.0));

    float3 shutter_col = lerp(slat_col, bar_col, in_bar);

    // Calm legibility recess around the clock / date / prompt band when sealed.
    float clock_zone = smoothstep(0.62, 0.98, progress)
        * smoothstep(0.29, 0.08, abs(p.x))
        * smoothstep(-0.02, 0.05, p.y)
        * smoothstep(0.44, 0.26, p.y);
    float quiet_factor = 1.0 - 0.62 * clock_zone;
    shutter_col = lerp(float3(0.011, 0.013, 0.019) + c_tint * 0.008, shutter_col, lerp(1.0, 0.42, clock_zone));

    // Leading edge accent light bar and seal flash along the interlock seam.
    float breath = 0.5 + 0.5 * sin(fmod(time, 62.83185) * 1.15);
    float x_center_bias = 0.35 + 0.65 * exp(-p.x * p.x * 1.8);
    float seam_core = exp(-local_y * 280.0) * (0.62 + 0.72 * seal_flash) * x_center_bias;
    float seam_bloom = exp(-local_y * 26.0) * (0.14 + 0.34 * seal_flash + 0.03 * breath) * x_center_bias * quiet_factor;
    shutter_col += lerp(c_tint, c_hi, 0.58) * seam_core * (1.0 - 0.30 * clock_zone);
    shutter_col += c_tint * seam_bloom;

    // Gentle shadow cast by the vertical guide rails onto the ends of the louvers.
    float rail_ao = smoothstep(rail_w, rail_w + 0.065, edge_d);
    shutter_col *= 0.62 + 0.38 * rail_ao;

    // --- Open gap atmosphere while closing (soft translucent veil + cast shadows) ---
    float gap_dist = max(-dist_in, 0.0);
    float gap_shadow = exp(-gap_dist * 16.0) * 0.45 + exp(-gap_dist * 4.5) * 0.18;
    float gap_alpha = saturate((0.12 + 0.24 * gap_shadow) * close);
    float3 gap_col = float3(0.006, 0.008, 0.013) + c_tint * exp(-gap_dist * 24.0) * (0.12 + 0.18 * seal_flash);

    // Subtle vignette framing the whole closed shutter.
    float vig = 1.0 - 0.24 * saturate(sq(p.x / max(max(span_L, span_R), 0.3)) * 0.55 + sq(p.y * 1.35) * 0.55);
    shutter_col *= vig;

    // Composite shutters under edge guide rails.
    float body_a = max(shutter_mask, gap_alpha);
    float3 body_col = lerp(gap_col, shutter_col, shutter_mask);

    float3 col = lerp(body_col, rail_col, rail_mask);
    float alpha = saturate(max(body_a, rail_mask));

    // Smooth entry fade at very start of opening/closing.
    float master_fade = smoothstep(0.0, 0.06, progress);
    alpha *= master_fade;

    // Anti-banding dither.
    col += (hash(px + frac(time)) - 0.5) / 255.0;
    return float4(saturate(col), alpha);
}
