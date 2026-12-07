shader_type canvas_item;
// THE PAINTED WAR MAPS UP CLOSE (docs/war_map_zoom.md): the sheets are 1536 x 1024 paintings, shown up to 4x
// (campaign) and 9x (world war) their size. Drawn plain they turned into blocks of colour. Here:
//  - magnified: a Catmull-Rom (bicubic) sample from 5 bilinear taps: smooth, no blocks, edges kept;
//    then a light unsharp mask so the brush and ink lines stay crisp, and a fine paper grain
//    (finer than one sheet pixel, fixed to the sheet so it pans with it) fading in as the zoom grows,
//    so a close look reads as paper and paint, not as a stretched photo;
//  - shrunk (a phone shows the whole sheet smaller than its pixels): 4 bilinear taps over the pixel's
//    footprint instead of 1, so fine ink lines don't shimmer.
// How much a sheet pixel is stretched comes from the screen derivatives: no uniform to keep in step with the camera.

uniform float detail : hint_range(0.0, 2.0) = 1.0;     // grain and sharpening strength (0 = plain bicubic)

// (the fragment's COLOR already holds the texture times the vertex colour: the vertex colour alone is kept here)
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

float hash(highp vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(highp vec2 p) {
	highp vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	highp vec2 ts = vec2(textureSize(TEXTURE, 0));
	vec2 fw = fwidth(UV) * ts;                      // sheet pixels under one screen pixel
	float tpp = max(max(fw.x, fw.y), 1e-4);
	vec4 c;
	if (tpp > 1.05) {
		vec2 d = fwidth(UV) * 0.25;
		c = (textureLod(TEXTURE, UV + vec2(-d.x, -d.y), 0.0) + textureLod(TEXTURE, UV + vec2(d.x, -d.y), 0.0)
			+ textureLod(TEXTURE, UV + vec2(-d.x, d.y), 0.0) + textureLod(TEXTURE, UV + vec2(d.x, d.y), 0.0)) * 0.25;
	} else {
		// (inline: the Compatibility renderer refuses TEXTURE passed to a function)
		// (highp: a phone's mediump floats cannot tell one sheet pixel from the next at 1536)
		highp vec2 sp0 = UV * ts;
		highp vec2 t1 = floor(sp0 - 0.5) + 0.5;
		highp vec2 f = sp0 - t1;
		vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
		vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
		vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
		vec2 w3 = f * f * (-0.5 + 0.5 * f);
		vec2 w12 = w1 + w2;
		highp vec2 p0 = (t1 - 1.0) / ts;
		highp vec2 p3 = (t1 + 2.0) / ts;
		highp vec2 p12 = (t1 + w2 / w12) / ts;
		// (5 taps, the four corners' tiny weights left out and the rest scaled back up: as sharp, cheaper on a phone)
		vec4 cc = textureLod(TEXTURE, p12, 0.0);
		vec4 cl = textureLod(TEXTURE, vec2(p0.x, p12.y), 0.0);
		vec4 cr = textureLod(TEXTURE, vec2(p3.x, p12.y), 0.0);
		vec4 cu = textureLod(TEXTURE, vec2(p12.x, p0.y), 0.0);
		vec4 cd = textureLod(TEXTURE, vec2(p12.x, p3.y), 0.0);
		float wc = w12.x * w12.y;
		float wl = w0.x * w12.y;
		float wr = w3.x * w12.y;
		float wu = w12.x * w0.y;
		float wd = w12.x * w3.y;
		c = (cc * wc + cl * wl + cr * wr + cu * wu + cd * wd) / (wc + wl + wr + wu + wd);
		c = clamp(c, 0.0, 1.0);
		float mag = 1.0 / tpp;                      // screen pixels per sheet pixel
		float g = smoothstep(1.4, 4.0, mag) * detail;
		if (g > 0.0) {
			// a light unsharp mask: against the plain average of the taps already made (a blur about two pixels wide)
			vec3 blur = (cc.rgb * 2.0 + cl.rgb + cr.rgb + cu.rgb + cd.rgb) / 6.0;
			c.rgb = clamp(c.rgb + (c.rgb - blur) * 0.5 * g, 0.0, 1.0);
			// the paper's grain: two octaves finer than a sheet pixel, plus faint fibres along the sheet
			highp vec2 sp = UV * ts;
			float n = vnoise(sp * 3.1) * 0.6 + vnoise(sp * 8.3 + 17.0) * 0.4;
			float fib = vnoise(vec2(sp.x * 0.9, sp.y * 7.0) + 3.0);
			float k = (n - 0.5) * 0.10 + (fib - 0.5) * 0.04;
			c.rgb = clamp(c.rgb * (1.0 + k * g), 0.0, 1.0);
		}
	}
	COLOR = c * vcol;
}
