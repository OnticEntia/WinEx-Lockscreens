// Aperture Iris — precision overlapping dark-titanium blade lockscreen (format=32)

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

    // Focal aperture center as specified.
    float2 c = float2(0.0, -0.02);
    float2 q = p - c;
    float r = length(q);

    // Extent used for shading falloff.
    float max_r = length(float2(max(span_L, span_R), 0.56)) + 0.12;

    // Option decoding: choice values are 0-based indices (0 -> 6, 1 -> 8, 2 -> 12).
    int n_blades = (opt_blades < 0.5) ? 6 : ((opt_blades < 1.5) ? 8 : 12);
    float fn = (float)n_blades;
    float glow_amt = saturate(opt_glow);
    float3 c_tint = max(opt_tint, float3(0.04, 0.05, 0.08));
    float3 c_hi = lerp(float3(0.88, 0.93, 1.0), highlight, 0.65);

    // Smooth closing motion that shows an iconic circular/polygonal iris at mid-close.
    float close = smoothstep(0.0, 1.0, progress);
    float open_t = 1.0 - close;
    float twist = open_t * 0.92;

    // The picture's edges around the aperture centre: the monitor, or with one
    // shared anchor the whole canvas (taller, offset or stacked monitors).
    float2 lo = float2(-span_L, -0.5);
    float2 hi = float2(span_R, 0.5);
    if (wx_curtain_single > 0.5)
    {
        lo.y = min(lo.y, p.y - px.y * aa);
        hi.y = max(hi.y, p.y + (resolution.y - px.y) * aa);
    }
    lo -= c;
    hi -= c;

    // Start with every blade edge just outside the farthest corner it faces,
    // so nothing is covered at 0 and the first blade enters right away.
    float reach = 0.0;
    [unroll]
    for (int b = 0; b < 12; b++)
    {
        if (b < n_blades)
        {
            float start_ang = 0.92 + (float)b * (WX_TAU / fn);
            float2 start_dir = float2(cos(start_ang), sin(start_ang));
            float2 far_corner = max(start_dir * lo, start_dir * hi);
            reach = max(reach, far_corner.x + far_corner.y);
        }
    }
    // Across several monitors the blades travel faster at first, so the one with
    // the clock (reach about 1.02 on 16:9) does not wait long for its turn.
    float ease = 1.25 + clamp(log2(reach / 1.02), 0.0, 1.5);
    float r_open = pow(max(open_t, 0.0), ease) * (reach + 0.004);

    // Subtle logarithmic swirl on blade overlap seams while keeping the aperture opening crisp.
    float swirl = 0.24 * (smoothstep(0.0, 0.90, r) - smoothstep(0.0, 0.90, r_open));
    float cs = cos(swirl);
    float ss = sin(swirl);
    float2 qs = float2(q.x * cs - q.y * ss, q.x * ss + q.y * cs);

    // Evaluate signed distances against all n blades (cyclic half-planes tangent to r_open).
    // For any point outside the aperture opening, there is a unique contiguous cyclic arc
    // of blades with s_k >= 0; the blade at the transition s_k >= 0 && s_{k+1} < 0 is on top.
    float s_vals[12];
    float ap_d = -10.0;
    [unroll]
    for (int i = 0; i < 12; i++)
    {
        if (i < n_blades)
        {
            float ang = twist + (float)i * (WX_TAU / fn);
            float2 dir = float2(cos(ang), sin(ang));
            float s = dot(qs, dir) - r_open;
            s_vals[i] = s;
            ap_d = max(ap_d, s);
        }
        else
        {
            s_vals[i] = -10.0;
        }
    }

    int top_k = 0;
    float lead_d = max(ap_d, 0.0);
    float overlap_d = 10.0; // distance to next blade overlapping on top of top_k
    float seam_top_d = 10.0; // distance from top_k's own overlapping edge
    [unroll]
    for (int k = 0; k < 12; k++)
    {
        if (k < n_blades)
        {
            int next_k = (k + 1 < n_blades) ? (k + 1) : 0;
            int prev_k = (k > 0) ? (k - 1) : (n_blades - 1);
            if (s_vals[k] >= 0.0 && s_vals[next_k] < 0.0)
            {
                top_k = k;
                lead_d = max(s_vals[k], 0.0);
                overlap_d = -s_vals[next_k];
                seam_top_d = max(s_vals[prev_k], 0.0);
            }
        }
    }

    float sealed = smoothstep(0.97, 1.0, progress); // no see-through pixel at the hub once shut
    float blade_mask = saturate(0.5 + ap_d / (aa * 1.35) + sealed);

    // --- Blade surface shading (dark brushed titanium) ---
    float fk = (float)top_k;
    float blade_ang = twist + fk * (WX_TAU / fn);
    float2 b_dir = float2(cos(blade_ang), sin(blade_ang));
    float2 b_tan = float2(-b_dir.y, b_dir.x);
    float bu = dot(qs, b_dir);
    float bv = dot(qs, b_tan);

    // Directional brushed metal aligned perpendicular to each blade's edge.
    float brush = (noise(float2(bu * 36.0, bv * 320.0)) - 0.5) * 0.022;
    float micro = (noise(float2(bu * 180.0 + fk * 7.3, bv * 42.0)) - 0.5) * 0.011;
    float blade_tone = 0.80 + 0.38 * hash(float2(fk * 3.17, 1.9));

    // Subtle directional lighting catching blades around the ring.
    float key_light = saturate(0.38 + 0.62 * dot(b_dir, normalize(float2(-0.55, -0.82))));
    float radial_shade = 1.0 - 0.32 * saturate(r / max(max_r, 0.2));

    float3 titanium = (float3(0.032, 0.037, 0.049) + c_tint * 0.010) * blade_tone * (0.64 + 0.62 * key_light) * radial_shade;
    titanium += (brush + micro) * radial_shade;

    // Contact shadow cast by the overlapping neighbor blade along overlap_d -> 0.
    float contact = 1.0 - 0.72 * exp(-max(overlap_d, 0.0) * 62.0) - 0.24 * exp(-max(overlap_d, 0.0) * 14.0);
    titanium *= contact;

    // Crisp metallic bevel highlight along each blade's overlapping seam (cool titanium, subtly tinted).
    float top_seam_bevel = exp(-pow((seam_top_d - 0.0020) / (aa * 1.65), 2.0)) * smoothstep(0.0, 0.010, lead_d);
    float overlap_edge_ao = exp(-pow(overlap_d / (aa * 1.8), 2.0));
    float lead_bevel = exp(-pow(max(ap_d, 0.0) / (aa * 2.1), 2.0)) * smoothstep(0.01, 0.0, ap_d - 0.01);
    float3 metal_hi = lerp(c_hi, c_tint, 0.16);

    // Subtle fine machined curve groove strictly parallel to the actual aperture opening.
    float inner_groove = exp(-pow((max(ap_d, 0.0) - 0.030) / (aa * 1.25), 2.0))
        * smoothstep(0.0, 0.012, ap_d)
        * smoothstep(0.0, 0.012, overlap_d)
        * smoothstep(0.0, 0.012, seam_top_d)
        * smoothstep(0.02, 0.10, r_open)
        * 0.075;
    titanium *= 1.0 - 0.35 * overlap_edge_ao;
    titanium += metal_hi * (
        top_seam_bevel * (0.12 + 0.11 * key_light)
        + lead_bevel * (0.16 + 0.14 * key_light)
        + inner_groove
    );

    // --- Machined concentric outer housing rings & radial f-stop ticks ---
    float ang_p = atan2(q.y, q.x);
    float r_ring1 = 0.44;
    float r_ring2 = 0.505;
    float r_ring3 = 0.64;

    float housing_zone = smoothstep(r_ring1 - 0.008, r_ring1 + 0.008, r);
    // Dark recessed channel between ring 1 and ring 2.
    float channel = smoothstep(r_ring1, r_ring1 + 0.008, r) * smoothstep(r_ring2, r_ring2 - 0.008, r);
    titanium *= 1.0 - 0.22 * channel;

    float ring1_hi = exp(-pow((r - r_ring1) / (aa * 1.6), 2.0));
    float ring2_hi = exp(-pow((r - r_ring2) / (aa * 1.6), 2.0));
    float ring3_hi = exp(-pow((r - r_ring3) / (aa * 1.4), 2.0));
    float ring_light = 0.45 + 0.55 * saturate(-q.y / max(r, 0.1));

    // Radial precision tick marks seated inside the concentric housing channel.
    float tick_phase = abs(sin(ang_p * 24.0));
    float major_phase = abs(sin(ang_p * 6.0));
    float minor_tick = smoothstep(0.96, 0.992, tick_phase) * smoothstep(0.454, 0.458, r) * smoothstep(0.486, 0.482, r);
    float major_tick = smoothstep(0.985, 0.997, major_phase) * smoothstep(0.446, 0.450, r) * smoothstep(0.496, 0.492, r);
    float ticks = max(minor_tick * 0.48, major_tick * 0.95) * housing_zone;

    // Subtle concentric lathe-turned sheen outside the main aperture ring.
    float lathe = sin(r * 460.0) * 0.004 * housing_zone;
    titanium += lathe;

    // Calm legibility cushion in the lower-center clock & prompt band when sealed.
    float clock_zone = smoothstep(0.62, 0.98, progress)
        * smoothstep(0.30, 0.09, abs(p.x))
        * smoothstep(-0.01, 0.06, p.y)
        * smoothstep(0.45, 0.26, p.y);
    float ui_quiet = 1.0 - 0.78 * clock_zone;

    titanium += metal_hi * (ring1_hi * 0.14 + ring2_hi * 0.105 + ring3_hi * 0.065) * ring_light * ui_quiet;
    titanium += lerp(c_hi, c_tint, 0.28) * ticks * (0.19 + 0.13 * close) * ui_quiet;

    // Quiet the blades slightly behind the clock/date/prompt digits so text pops effortlessly.
    titanium = lerp(float3(0.012, 0.014, 0.020) + c_tint * 0.005, titanium, lerp(1.0, 0.34, clock_zone));

    // --- Inner aperture rim light & closed center seal jewel ---
    float breath = 0.5 + 0.5 * sin(fmod(time, 62.83185) * 1.2);
    float ap_edge = max(ap_d, 0.0);
    // Keep rim glow strictly hugging the aperture opening (never firing down outer blade seams!).
    float open_rim_env = smoothstep(0.0, 0.05, r_open);
    float rim_glow = exp(-ap_edge * 145.0) * open_rim_env * (0.45 + 0.55 * glow_amt) * (0.68 + 0.62 * seal_flash);
    float rim_bloom = exp(-ap_edge * 24.0) * open_rim_env * glow_amt * (0.14 + 0.30 * seal_flash + 0.03 * breath);
    // Subtle glint traveling into the hub only along the very inner seam tips when closed.
    float seam_tip_glint = exp(-max(lead_d, 0.0) * 160.0) * exp(-r * 8.5) * glow_amt * 0.35;
    titanium += lerp(c_tint, c_hi, 0.58) * (rim_glow + seam_tip_glint) * (1.0 - 0.50 * clock_zone);
    titanium += c_tint * rim_bloom * ui_quiet;

    // Subtle sealed concentric pin ring around focal anchor (0, -0.02) when shut.
    float lock_t = smoothstep(0.84, 1.0, progress);
    float seal_ring = exp(-pow((r - 0.028) / (aa * 1.8), 2.0)) * lock_t;
    float seal_halo = exp(-r * 20.0) * lock_t * (0.18 + 0.36 * seal_flash + 0.04 * breath) * glow_amt;
    float seal_dot = saturate(0.5 - (r - 0.0060) / (aa * 1.3)) * lock_t;
    titanium += lerp(c_tint, c_hi, 0.68) * (seal_ring * (0.58 + 0.48 * glow_amt) + seal_dot * 0.42);
    titanium += c_tint * seal_halo * (1.0 - 0.35 * clock_zone);

    // Subtle outer vignette.
    float vig = 1.0 - 0.24 * saturate(sq(r / max(max_r * 0.92, 0.2)));
    titanium *= vig;

    // --- Translucent dark aperture opening while mid-closing ---
    float open_d = max(-ap_d, 0.0);
    float ap_ao = exp(-open_d * 24.0) * 0.42;
    float open_alpha = saturate((0.08 + 0.26 * ap_ao) * close);
    float3 open_col = float3(0.005, 0.007, 0.012) + c_tint * exp(-open_d * 34.0) * glow_amt * (0.18 + 0.20 * seal_flash);

    float3 col = lerp(open_col, titanium, blade_mask);
    float alpha = saturate(max(blade_mask, open_alpha));

    // Smooth entry fade at very start.
    float master_fade = smoothstep(0.0, 0.06, progress);
    alpha *= master_fade;

    col += (hash(px + frac(time)) - 0.5) / 255.0;
    return float4(saturate(col), alpha);
}
