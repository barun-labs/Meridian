// A setting as a small day: a trail that brightens towards a sun, in the colour the
// sky has at that height. Low is dusk, high is noon. Used for sound, light and the
// pop-up that shows them.
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float value;   // 0 to 1
  float off;     // 1 when muted: the sun has set
  float held;    // 1 under the pointer or the cursor
  float unit;    // px per design px
  float inset;   // px from the item's edge to either end of the line
  float inked;   // 1 on a light theme
  vec2 size;     // px
  vec4 ink, dusk, rose, gold, day;
};

float box(vec2 p, vec2 half_, float r) { vec2 q = abs(p) - half_ + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
vec3 sky(float height) {
  vec3 c = mix(dusk.rgb, rose.rgb, smoothstep(0.0, 0.32, height));
  c = mix(c, gold.rgb, smoothstep(0.24, 0.58, height));
  return mix(c, day.rgb, smoothstep(0.62, 0.92, height));
}

void main() {
  vec2 px = qt_TexCoord0 * size; float middle = size.y * 0.5;
  float span = size.x - inset * 2.0, sun = inset + span * value;
  float half_ = mix(1.7, 2.3, held) * unit;
  float track = box(px - vec2(size.x * 0.5, middle), vec2(span * 0.5 + half_, half_), half_);
  float along = clamp((px.x - inset) / max(1.0, sun - inset), 0.0, 1.0);
  vec3 here = mix(sky(value), ink.rgb, off);
  // the trail: the colour a little earlier in the climb, faint where it began
  vec3 trail = mix(sky(value * mix(0.72, 1.0, along)), ink.rgb, off);
  float lit = mix(mix(0.30, 1.0, along * along * (3.0 - 2.0 * along)), 0.40, off);

  float line = smoothstep(0.7, -0.7, track);
  float filled = smoothstep(0.7, -0.7, px.x - sun);
  float alpha = mix(0.15, lit, filled) * line;
  vec3 color = mix(ink.rgb, trail, filled) * alpha;

  float r = length(px - vec2(sun, middle)) / unit;
  float reach = max(0.0, 1.0 - r / 25.0);
  float glow = exp(-r / 7.5) * reach * reach * mix(0.60, 0.80, held) * (1.0 - off);
  color = color * (1.0 - glow) + here * glow; alpha = alpha + (1.0 - alpha) * glow;
  float body = mix(5.6, 6.8, held), disc = smoothstep(body + 0.6, body - 0.6, r);
  vec3 face = mix(mix(here, vec3(1.0), inked > 0.5 ? 0.0 : 0.70), ink.rgb, off * 0.7);
  color = mix(color, face, disc); alpha = mix(alpha, 1.0, disc);
  fragColor = vec4(color, alpha) * qt_Opacity;
}
