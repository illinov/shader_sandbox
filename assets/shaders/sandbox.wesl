// ─────────────────────────────────────────────────────────────
//  SANDBOX DE SHADERS - edita `shade()` y guarda para ver el cambio
// ─────────────────────────────────────────────────────────────

import bevy_pbr::render::forward_io::VertexOutput;
import bevy_pbr::render::mesh_view_bindings::globals;

// xy = mouse (mismo sistema de coordenadas que uv), zw = libres
@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> mouse: vec4<f32>;

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

// ───────────── CAJA DE HERRAMIENTAS ─────────────

fn hash21(p_in: vec2<f32>) -> f32 {
    var p = fract(p_in * vec2<f32>(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

fn noise2(p: vec2<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = hash21(i);
    let b = hash21(i + vec2<f32>(1.0, 0.0));
    let c = hash21(i + vec2<f32>(0.0, 1.0));
    let d = hash21(i + vec2<f32>(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn fbm(p_in: vec2<f32>) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    for (var i = 0; i < 4; i++) {
        v += a * noise2(p);
        p = p * 2.03 + vec2<f32>(17.0, 9.0);
        a *= 0.5;
    }
    return v;
}

// Distancia de un punto a un segmento a-b
fn sd_seg(p: vec2<f32>, a: vec2<f32>, b: vec2<f32>) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h);
}

// Línea con brillo a partir de su distancia
fn line_glow(d: f32, w: f32) -> f32 {
    return (1.0 - smoothstep(0.0, w, d)) + 0.0015 / (d + 0.003);
}

// Rota un vector 2D por un ángulo (radianes)
fn rotate(p: vec2<f32>, a: f32) -> vec2<f32> {
    let s = sin(a);
    let c = cos(a);
    return vec2<f32>(c * p.x - s * p.y, s * p.x + c * p.y);
}

// ───────────── TU CÓDIGO AQUÍ ─────────────
// uv: posición del píxel. (0,0) = centro, va de -0.5 a 0.5. OJO: y crece hacia ABAJO.
// t:  segundos desde que arrancó el programa.
// m:  posición del mouse en el mismo sistema que uv.
// Devuelve el color RGB del píxel.

fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    // LECCIÓN 1: disco con halo que late
    let r = length(uv);                                  // distancia al centro
    let disc = 1.0 - smoothstep(0.20, 0.22, r);          // 1 dentro, 0 fuera
    let glow = exp(-r * 6.0);                            // resplandor que decae
    let pulse = 0.7 + 0.3 * sin(t * 3.0);                // late
    var col = vec3<f32>(0.1, 1.0, 0.4) * (disc + glow) * pulse;

    // Punto blanco que sigue al mouse (bórralo cuando no lo necesites)
    col += vec3<f32>(1.0) * (1.0 - smoothstep(0.0, 0.01, length(uv - m)));

    return col;
}

// ───────────── NO NECESITAS TOCAR ESTO ─────────────

@fragment
fn fragment(in: VertexOutput) -> @location(0) vec4<f32> {
    let uv = in.uv - vec2<f32>(0.5);
    let col = shade(uv, globals.time, mouse.xy);
    return vec4<f32>(col, 1.0);
}
