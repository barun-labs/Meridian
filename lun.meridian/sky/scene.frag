// The sky over this place at one moment, with the sun's whole path across it:
// the hours run along x between `track.x` and `track.y`, the horizon lies at
// `horizon`. Below it the picture thins out into the panel.
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float now;      // the moment shown, as a share of the day
  float horizon;  // px
  vec2 size;      // px
  vec2 track;     // px
  float lift;     // px from the horizon to a sun straight up
  float radius;   // px, the panel's top corners
  float inked;    // 1 on a light theme
  float unit;     // px per design px
  vec4 path;
  vec4 scenery;   // terrain, star density, disc size and path opacity
  vec4 air;       // the sky's shares overhead and along the land, its step back behind the date
  vec4 ground, ink, night, dusk, rose, gold, day;
};

vec3 skyIn(float height) { return skyAt(height, night, dusk, rose, gold, day); }

// Far hills, one ridge per seed.
float ridge(float x, float seed) {
  return sin(x * 1.7 + seed) * 0.5 + sin(x * 3.9 + seed * 2.3) * 0.27 + sin(x * 8.3 + seed * 4.1) * 0.11 + sin(x * 17.0 + seed * 7.7) * 0.05;
}

void main() {
  vec2 px = qt_TexCoord0 * size;
  float height = sunAt(path, now);
  float daylight = smoothstep(-0.18, 0.22, height), low = smoothstep(-0.30, -0.02, height) * (1.0 - smoothstep(0.10, 0.55, height));
  vec3 here = skyIn(height);
  float up = clamp((horizon - px.y) / horizon, 0.0, 1.0);

  // The air: the hour's own colour along the land, the deep sky overhead, and a
  // rosy belt between them while the sun is low. Sky.js has the same sums.
  vec3 zenith = mix(ground.rgb, mix(night.rgb, day.rgb, smoothstep(-0.12, 0.45, height) * 0.8), air.x);
  vec3 rim = mix(ground.rgb, mix(here, vec3(1.0), 0.12 * daylight * (1.0 - inked)), air.y);
  vec3 belt = mix(ground.rgb, mix(rose.rgb, dusk.rgb, 0.5), air.y * 0.75);
  float rise = pow(up, 0.55);
  vec3 color = mix(mix(rim, zenith, rise), belt, low * 0.75 * smoothstep(0.05, 0.45, rise) * (1.0 - smoothstep(0.45, 1.0, rise)));
  float aside = smoothstep(track.x * 0.72, track.x * 1.85, px.x);
  color = mix(color, ground.rgb, air.z * (1.0 - aside));

  // The sun's light: a pool around it, and while it is low, a band along the land.
  // A light theme has it printed: a disc of ink in a halo of bare paper.
  vec2 sun = vec2(mix(track.x, track.y, now), horizon - height * lift);
  vec2 d = (px - sun) / unit;
  float r = length(d), risen = smoothstep(-0.13, 0.02, height);
  vec3 warm = mix(rose.rgb, gold.rgb, smoothstep(-0.05, 0.16, height));
  vec3 lamp = mix(mix(here, vec3(1.0), 0.35), mix(warm, vec3(1.0), 0.72), inked);
  float pool = (exp(-r / 20.0) * 0.55 + exp(-r / 90.0) * 0.34) * risen;
  float band = exp(-abs(px.y - horizon) / (30.0 * unit)) * exp(-abs(d.x) / 330.0) * low * 0.75;
  color = mix(color, lamp, pool * mix(0.8, 1.0, inked));
  color = mix(color, warm, band);

  // Stars, a few of them bright, as the light goes.
  float dark = (1.0 - smoothstep(-0.26, -0.06, height)) * smoothstep(0.02, 0.30, up);
  if (dark > 0.0 && scenery.y > 0.0) {
    vec2 cell = floor(px / (13.0 * unit)); vec2 at = vec2(hash(cell), hash(cell + 7.3)) * 0.8 + 0.1;
    float size_ = mix(0.45, 1.25, pow(hash(cell + 3.1), 5.0)) * unit;
    float star = smoothstep(size_ + 0.7, size_ - 0.3, length(fract(px / (13.0 * unit)) - at) * 13.0 * unit) * step(1.0 - 0.38 * scenery.y, hash(cell + 1.7));
    dark *= aside * smoothstep(100.0, 190.0, length((px - vec2(track.y - 60.0 * unit, 30.0 * unit)) * vec2(1.0, 3.0)) / unit);
    color = mix(color, mix(ink.rgb, vec3(1.0), inked), star * dark * mix(0.25, 0.95, hash(cell + 5.9)));
  }

  // The path: lit as far as the day has come, faint where it runs under the land.
  float time = (px.x - track.x) / (track.y - track.x);
  if (scenery.w > 0.0 && time > -0.002 && time < 1.002) {
    float h = sunAt(path, time);
    float slope = path.y * sin(TAU * (time - path.z)) * TAU * lift / (track.y - track.x);
    float off = abs(px.y - (horizon - h * lift)) / sqrt(1.0 + slope * slope) / unit;
    float gone = smoothstep(0.6, -0.6, (px.x - mix(track.x, track.y, now)) / unit);
    float above = smoothstep(-0.02, 0.03, h);
    vec3 tint = mix(skyIn(h), vec3(1.0), inked > 0.5 ? 0.0 : 0.25);
    float dash = smoothstep(0.35, 0.15, abs(fract(time * 96.0) - 0.5));
    float stroke = smoothstep(1.35, 0.55, off) * mix(0.28 * dash, mix(0.42, 1.0, gone), above);
    color = mix(color, tint, scenery.w * (stroke + exp(-off / 3.5) * 0.30 * gone * above));
  }

  // The land: two ridges in the panel's own colour, touched by the light.
  float farIn = 0.0, nearIn = 0.0;
  if (scenery.x < 1.5) {
    float x = px.x / (170.0 * unit);
    float far = 9.0 + 9.0 * ridge(x, 1.3), near = -3.0 + 6.0 * ridge(x * 1.3, 4.7);
    if (scenery.x > 0.5) {
      float crest = abs(fract(x * 1.43) - 0.5);
      far = 6.0 + (0.5 - crest) * 42.0 + 9.0 * ridge(x * 3.0, 2.3);
      near = 3.0 + 11.0 * ridge(x * 2.4, 5.2);
    }
    farIn = smoothstep(-0.7, 0.7, px.y - horizon + far * unit);
    nearIn = smoothstep(-0.7, 0.7, px.y - horizon + near * unit);
    color = mix(color, mix(ground.rgb, rim, 0.52) + warm * band * 0.25, farIn * 0.88);
    color = mix(color, mix(ground.rgb, rim, 0.20), nearIn);
  } else if (scenery.x < 2.5 && px.y >= horizon) {
    // Broken horizontal reflections on the water.
    float drop = (px.y - horizon) / unit;
    float ripple = hash(floor(vec2(px.x / (14.0 * unit), drop * 0.65)));
    float reflected = exp(-abs(d.x) / (15.0 + drop)) * low * smoothstep(0.35, 1.0, ripple);
    color = mix(mix(ground.rgb, rim, 0.38 + 0.14 * ripple), lamp, reflected * 0.8);
    nearIn = 1.0;
  }

  // The sun over it all while it is up; by night, the moon in its own place.
  float disc = step(0.01, scenery.z) * smoothstep(0.5, -0.5, r - 6.9 * scenery.z) * smoothstep(-0.05, 0.0, height);
  color = mix(color, mix(mix(lamp, vec3(1.0), 0.75), warm, inked), disc * (1.0 - nearIn) * (1.0 - farIn * 0.6));

  float alpha = mix(1.0, 0.0, smoothstep(horizon + 4.0 * unit, size.y, px.y));
  vec2 corner = max(vec2(radius) - vec2(min(px.x, size.x - px.x), px.y), 0.0);
  alpha *= smoothstep(radius + 0.5, radius - 0.5, length(corner));
  color += (hash(px) - 0.5) / 255.0;
  fragColor = vec4(color, 1.0) * alpha * qt_Opacity;
}
