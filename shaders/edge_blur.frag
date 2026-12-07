#version 460 core
#include <flutter/runtime_effect.glsl>

// Sfocatura progressiva sotto le barre (vedi lib/widgets/edge_blur.dart).
//
// Ogni pixel si sfoca con una forza diversa a seconda dell'altezza: piena
// fino a u_edge (il bordo interno della barra), poi cala con una curva
// morbida fino a zero in u_end. È una sfocatura gaussiana in una sola
// direzione (u_dir): il widget ne mette due in fila, orizzontale e
// verticale, che insieme fanno la sfocatura completa.
//
// Le coordinate sono pixel fisici dello schermo: con BackdropFilter la
// texture in ingresso è tutto lo schermo.

uniform vec2 u_size;    // dimensione della texture, la mette Flutter
uniform float u_edge;   // y dove la sfocatura è piena
uniform float u_end;    // y dove la sfocatura è zero
uniform float u_sigma;  // forza massima, in pixel fisici
uniform vec2 u_dir;     // (1, 0) orizzontale, (0, 1) verticale
uniform sampler2D u_input;

out vec4 frag_color;

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 uv = p / u_size;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif

  // 0 lontano dalla barra, 1 attaccato alla barra (vale nei due versi:
  // per la barra in basso u_edge è più grande di u_end)
  float t = clamp((p.y - u_end) / (u_edge - u_end), 0.0, 1.0);
  t = t * t * (3.0 - 2.0 * t);
  float sigma = u_sigma * t;

  if (sigma < 0.3) {
    frag_color = texture(u_input, uv);
    return;
  }

  // Campioni ogni ~2 px fino a ±3 sigma. Se fossero più distanti
  // (all'inizio erano a mezzo sigma, cioè 9 px con la sfocatura piena) sul
  // testo si vedrebbero copie sfasate, una specie di griglia. Il numero di
  // campioni segue la forza: pochi dove la sfocatura è leggera, al massimo
  // 24 per lato. Il filtro lineare della texture media tra i pixel vicini.
  float reach = 3.0 * sigma;
  float n = min(24.0, ceil(reach / 2.0));
  float spacing = reach / n;
  vec2 stepUv = u_dir * spacing / u_size;
  float k = spacing / sigma;
  vec4 sum = texture(u_input, uv);
  float total = 1.0;
  for (int i = 1; i <= 24; i++) {
    if (float(i) > n) break;
    float x = k * float(i);
    float w = exp(-0.5 * x * x);
    sum += w * (texture(u_input, uv + stepUv * float(i)) +
                texture(u_input, uv - stepUv * float(i)));
    total += 2.0 * w;
  }
  frag_color = sum / total;
}
