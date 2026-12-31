// The whole day as one line of light along the bar, midnight to midnight, in the
// colour the sky has at each hour. It is lit up to now, where the sun or the moon
// stands and shines on the bar above and the desktop below.
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float upright;   // 1 on a vertical bar
  float mirrored;  // 1 on the bottom or right edge
  float bar;       // how deep the bar is, px
  vec2 size;       // px
  float now;       // share of the day
  float veil;      // how solid the bar's ground is
  float inked;     // 1 on a light theme, where light is painted, not added
  float unit;      // px per design px
  vec4 path;
  vec4 ground, ink, night, dusk, rose, gold, day;
};

void main() {
  vec2 px = qt_TexCoord0 * size;
  float along = upright > 0.5 ? px.y : px.x, across = upright > 0.5 ? px.x : px.y;
  float length_ = upright > 0.5 ? size.y : size.x, depth = upright > 0.5 ? size.x : size.y;
  if (mirrored > 0.5) across = depth - across;

  float time = along / length_;
  float height = sunAt(path, time);
  vec3 tint = skyAt(height, night, dusk, rose, gold, day);
  float sunHeight = sunAt(path, now);
  vec3 lamp = mix(mix(ink.rgb, night.rgb, 0.15), mix(skyAt(sunHeight, night, dusk, rose, gold, day), vec3(1.0), inked > 0.5 ? 0.0 : 0.45), smoothstep(-0.12, 0.02, sunHeight));

  float line = bar + 1.0 * unit;                 // the line's middle, just clear of the bar
  float off = abs(across - line);
  float past = smoothstep(1.5, -1.5, along - now * length_);
  float dx = (along - now * length_) / unit, dy = (across - line) / unit;

  // The bar's own ground, a little of the sky in it, thinning below the text towards the line.
  float shade = step(across, bar) * veil * mix(1.0, 0.86, smoothstep(bar * 0.75, bar, across));
  vec3 color = mix(ground.rgb, tint, 0.05) * shade;
  float alpha = shade;

  // Light: a soft glow the length of the day so far, and a pool around the lamp.
  float fade = smoothstep(depth, depth * 0.55, across);
  float glow = exp(-off / (5.0 * unit)) * mix(0.05, 0.30, past);
  float r = length(vec2(dx * 0.30, dy));
  float pool = (exp(-r / 9.0) * 0.55 + exp(-r / 34.0) * 0.26) * fade;
  // The line itself, a hair thinner where the day is still to come.
  float core = smoothstep(mix(0.5, 1.0, past) * unit + 0.6, mix(0.5, 1.0, past) * unit - 0.4, off) * mix(0.42, 1.0, past);
  // Every third hour is a notch, every sixth a longer one.
  float hour = time * 24.0, nearest = floor(hour + 0.5);
  float notch = step(0.5, nearest) * step(nearest, 23.5) * step(mod(nearest, 3.0), 0.1) * smoothstep(0.9 * unit, 0.4 * unit, abs(hour - nearest) / 24.0 * length_);
  notch *= step(line, across) * smoothstep(1.0, 0.0, (across - line) / unit - (mod(nearest, 6.0) < 0.1 ? 5.0 : 3.0)) * mix(0.35, 0.8, past);

  vec3 light = tint * glow + lamp * pool;
  float lit = min(1.0, glow + pool);
  color = color * (1.0 - lit * inked) + light;
  alpha = alpha + (1.0 - alpha) * lit * mix(0.35, 1.0, inked);
  float mark = max(core, notch);
  color = mix(color, tint, mark); alpha = mix(alpha, 1.0, mark);

  // The sun, or the moon by night.
  float disc = smoothstep(3.6, 2.8, length(vec2(dx, dy)));
  color = mix(color, lamp, disc); alpha = mix(alpha, 1.0, disc);

  // Half a step of noise keeps the long gradients from banding.
  color += (hash(px) - 0.5) / 255.0 * step(0.004, alpha);
  fragColor = vec4(color, alpha) * qt_Opacity;
}
