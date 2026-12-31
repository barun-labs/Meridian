// One city's day on this desktop's clock: a thread in the colour of its sky, and
// thicker for the hours it is at work.
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  float shift;   // its clock minus ours, as a share of a day
  vec2 size;     // px
  vec2 work;     // its working hours, as shares of its own day
  float unit;
  float inked;
  vec4 path;     // its sun, on our clock
  vec4 ground, night, dusk, rose, gold, day;
};

float box(vec2 p, vec2 half_, float r) { vec2 q = abs(p) - half_ + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }

void main() {
  vec2 px = qt_TexCoord0 * size; float middle = size.y * 0.5, time = px.x / size.x;
  float thread = box(px - vec2(size.x * 0.5, middle), vec2(size.x * 0.5, 1.6 * unit), 1.6 * unit);
  float worked = 1e5;
  for (int day_ = -1; day_ <= 1; day_++) {
    float from = (work.x - shift + float(day_)) * size.x, to = (work.y - shift + float(day_)) * size.x;
    from = max(from, 0.0); to = min(to, size.x);
    if (to > from) worked = min(worked, box(px - vec2((from + to) * 0.5, middle), vec2((to - from) * 0.5, 6.0 * unit), 4.0 * unit));
  }
  float height = sunAt(path, time);
  vec3 color = skyAt(height, night, dusk, rose, gold, day);
  float lit = smoothstep(-0.25, 0.10, height);
  float thin = smoothstep(0.6, -0.6, thread) * mix(0.55, 0.85, lit), thick = smoothstep(0.6, -0.6, worked) * mix(0.72, 0.96, lit);
  float alpha = max(thin, thick);
  fragColor = vec4(color, 1.0) * alpha * qt_Opacity;
}
