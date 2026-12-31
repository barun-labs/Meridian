// The light that rises from the day line under the workspace on screen.
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float side;   // the bar's edge the line runs along: 0 bottom, 1 top, 2 right, 3 left
  vec4 lamp;
};

void main() {
  vec2 uv = qt_TexCoord0;
  float rise = side < 0.5 ? 1.0 - uv.y : side < 1.5 ? uv.y : side < 2.5 ? 1.0 - uv.x : uv.x;
  float off = (side < 1.5 ? uv.x : uv.y) * 2.0 - 1.0;
  float cone = exp(-off * off * mix(9.0, 4.5, rise));
  float light = cone * (0.40 * exp(-rise * 1.7) + 0.55 * exp(-rise * 14.0)) * smoothstep(1.0, 0.7, rise) * smoothstep(1.0, 0.8, abs(off));
  light += (hash(uv * 512.0) - 0.5) / 255.0 * step(0.004, light);
  fragColor = vec4(lamp.rgb, 1.0) * light * qt_Opacity;
}
