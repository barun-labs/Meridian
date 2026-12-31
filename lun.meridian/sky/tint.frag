// An app's icon in one colour, light and shade kept: grey, or in `tone`.
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float inked;     // 1 on a light theme, where the dark parts of an icon are the strong ones
  vec4 tone;
};
layout(binding = 1) uniform sampler2D source;

void main() {
  vec4 c = texture(source, qt_TexCoord0);
  float bright = c.a > 0.0 ? dot(c.rgb / c.a, vec3(0.299, 0.587, 0.114)) : 0.0;
  // Kept off both ends, so a black icon can be seen on a dark ground.
  float weight = mix(0.42 + 0.58 * bright, 1.0 - 0.62 * bright, inked);
  vec3 deep = inked > 0.5 ? vec3(1.0) : vec3(0.0);
  fragColor = vec4(mix(deep, tone.rgb, weight) * c.a, c.a) * qt_Opacity;
}
