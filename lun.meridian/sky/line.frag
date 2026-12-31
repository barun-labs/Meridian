// The whole day as one line of light along the bar, midnight to midnight, in the
// colour the sky has at each hour. It is lit up to now, where the sun or the moon
// stands and shines on the bar and the desktop beside it.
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
  float rim;       // px from the screen's edge to the middle of the line
  float wide;      // how wide the line is, px; 0 for none
  vec2 reach;      // px, where the day starts and ends along the bar
  float glow;      // how strongly it shines, 1 as designed
  float ahead;     // how strongly the hours to come are drawn
  float hours;     // a notch every so many hours, 0 for none
  float disc;      // the sun's size, 1 as designed, 0 for none
  float sky;       // how much of the sky's colour is in the ground
  float plain;     // 1 when the line has one colour, `tone`
  float inset;     // px between the screen and a ground that stands apart
  float bend;      // its corners, px
  float rimmed;    // how strongly its outline is drawn
  vec4 isleA;      // where it starts and ends along the bar, px: one, or one for each section
  vec4 isleB;
  vec4 path;
  vec4 ground, ink, tone, night, dusk, rose, gold, day;
};

// How far outside a piece of ground a point is, px; 0 for a piece that is not there.
float beyond(vec2 at, vec2 ends) {
  if (ends.y - ends.x < 1.0) return 1e4;
  vec2 half_ = vec2(ends.y - ends.x, bar - inset * 2.0) * 0.5, off = abs(at - vec2(ends.x + half_.x, bar * 0.5)) - half_ + bend;
  return length(max(off, 0.0)) + min(max(off.x, off.y), 0.0) - bend;
}

void main() {
  vec2 px = qt_TexCoord0 * size;
  float along = upright > 0.5 ? px.y : px.x, across = upright > 0.5 ? px.x : px.y;
  float depth = upright > 0.5 ? size.x : size.y;
  if (mirrored > 0.5) across = depth - across;

  float span = reach.y - reach.x, time = clamp((along - reach.x) / span, 0.0, 1.0);
  float height = sunAt(path, time);
  vec3 light_ = skyAt(height, night, dusk, rose, gold, day), tint = mix(light_, tone.rgb, plain);
  float sunHeight = sunAt(path, now);
  vec3 lamp = mix(mix(ink.rgb, night.rgb, 0.15), mix(skyAt(sunHeight, night, dusk, rose, gold, day), vec3(1.0), inked > 0.5 ? 0.0 : 0.45), smoothstep(-0.12, 0.02, sunHeight));

  float off = abs(across - rim), at = reach.x + now * span;
  float past = smoothstep(1.5, -1.5, along - at);
  float dx = (along - at) / unit, dy = (across - rim) / unit;
  // The ends of a line that does not run into the screen's corners thin out.
  float ends = reach.x < 0.5 ? 1.0 : smoothstep(0.0, 14.0 * unit, along - reach.x) * smoothstep(0.0, 14.0 * unit, reach.y - along);

  // The bar's own ground, a little of the sky in it, thinning below the text towards the line.
  float shade = step(across, bar) * veil * mix(1.0, 0.86, smoothstep(bar * 0.75, bar, across) * step(veil, 0.995)), edge = 0.0;
  if (inset > 0.0) {
    vec2 at = vec2(along, across);
    float d = min(min(beyond(at, isleA.xy), beyond(at, isleA.zw)), min(beyond(at, isleB.xy), beyond(at, isleB.zw)));
    shade = smoothstep(0.5, -0.5, d) * veil;
    edge = smoothstep(0.5, -0.5, d) * smoothstep(-1.5, -0.5, d) * rimmed;
  }
  vec3 color = mix(ground.rgb, light_, sky) * shade;
  float alpha = shade;
  color = mix(color, ink.rgb, edge); alpha = mix(alpha, 1.0, edge);

  if (wide > 0.0) {
    // Light: a soft glow the length of the day so far, and a pool around the lamp.
    float fade = smoothstep(depth, depth * 0.55, across);
    float shine = exp(-off / (5.0 * unit)) * mix(0.05, 0.30, past) * glow * ends;
    float r = length(vec2(dx * 0.30, dy));
    float pool = (exp(-r / 9.0) * 0.55 + exp(-r / 34.0) * 0.26) * fade * glow;
    // The line itself, a hair thinner where the day is still to come.
    float half_ = wide * mix(0.35, 0.5, past);
    float core = smoothstep(half_ + 0.6, half_ - 0.4, off) * mix(ahead, 1.0, past) * ends;
    float hour = time * 24.0, nearest = floor(hour + 0.5), notch = 0.0;
    if (hours > 0.0) {
      // Every so often a notch, at every sixth hour a longer one.
      notch = step(0.5, nearest) * step(nearest, 23.5) * step(mod(nearest, hours), 0.1) * smoothstep(0.9 * unit, 0.4 * unit, abs(hour - nearest) / 24.0 * span);
      notch *= step(rim, across) * smoothstep(1.0, 0.0, (across - rim) / unit - wide * 0.5 - (mod(nearest, 6.0) < 0.1 ? 4.0 : 2.0)) * mix(ahead * 0.8, 0.8, past) * ends;
    }

    vec3 light = tint * shine + lamp * pool;
    float lit = min(1.0, shine + pool);
    color = color * (1.0 - lit * inked) + light;
    alpha = alpha + (1.0 - alpha) * lit * mix(0.35, 1.0, inked);
    float mark = max(core, notch);
    color = mix(color, tint, mark); alpha = mix(alpha, 1.0, mark);

    // The sun, or the moon by night.
    float body = 3.2 * disc, ball = step(0.01, disc) * smoothstep(body + 0.4, body - 0.4, length(vec2(dx, dy)));
    color = mix(color, lamp, ball); alpha = mix(alpha, 1.0, ball);
  }

  // Half a step of noise keeps the long gradients from banding.
  color += (hash(px) - 0.5) / 255.0 * step(0.004, alpha);
  fragColor = vec4(color, alpha) * qt_Opacity;
}
