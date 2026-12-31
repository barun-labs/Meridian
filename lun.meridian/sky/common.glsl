// Shared by every shader here; build.sh puts it in front of each.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

const float TAU = 6.28318530718;

// The sine of the sun's height at a share of the day.
float sunAt(vec4 path, float time) { return path.x + path.y * cos(TAU * (time - path.z)); }

// The colour of the sky under a sun that high.
vec3 skyAt(float height, vec4 night, vec4 dusk, vec4 rose, vec4 gold, vec4 day) {
  vec3 c = mix(night.rgb, dusk.rgb, smoothstep(-0.34, -0.13, height));
  c = mix(c, rose.rgb, smoothstep(-0.15, -0.01, height));
  c = mix(c, gold.rgb, smoothstep(-0.02, 0.12, height));
  return mix(c, day.rgb, smoothstep(0.10, 0.42, height));
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
