// ─────────────────────────────────────────────────────────────
//  VERTEX SHADER de ejemplo: ondas circulares en un plano
//  Un solo archivo con las dos etapas: vertex (por vértice) y fragment (por píxel)
// ─────────────────────────────────────────────────────────────

import bevy_pbr::render::mesh_functions::{get_world_from_local, mesh_position_local_to_clip};
import bevy_pbr::render::mesh_view_bindings::globals;

// x = amplitud, y = frecuencia, z = velocidad
@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> params: vec4<f32>;

// Lo que llega de la malla, un vértice a la vez
struct Vertex {
    @builtin(instance_index) instance_index: u32,
    @location(0) position: vec3<f32>,
    @location(2) uv: vec2<f32>,
};

// Lo que el vertex shader entrega; la GPU lo INTERPOLA entre vértices
// y se lo pasa al fragment shader en cada píxel
struct VOut {
    @builtin(position) clip_position: vec4<f32>,
    @location(0) height: f32,
    @location(1) normal: vec3<f32>,
    @location(2) uv: vec2<f32>,
};

// Altura de la superficie en el punto p (plano XZ) y tiempo t
fn wave(p: vec2<f32>, t: f32) -> f32 {
    let d = length(p);
    return params.x * sin(d * params.y - t * params.z) / (1.0 + d * 2.0);
}


@vertex
fn vertex(v: Vertex) -> VOut {
    var pos = v.position;

    let h = wave(pos.xz, globals.time);
    pos.y += h;

    let e = 0.01;
    let t = globals.time;
    let dx = wave(pos.xz + vec2<f32>(e, 0.0), t) - wave(pos.xz - vec2<f32>(e, 0.0), t);
    let dz = wave(pos.xz + vec2<f32>(0.0, e), t) - wave(pos.xz - vec2<f32>(0.0, e), t);

    var out: VOut;
    out.clip_position = mesh_position_local_to_clip(
        get_world_from_local(v.instance_index),
        vec4<f32>(pos, 1.0),
    );
    out.height = h;
    // out.normal = vec3<f32>(0.0, 1.0, 0.0);
    out.normal = normalize(vec3<f32>(-dx / (2.0 * e), 1.0, -dz / (2.0 * e)));

    out.uv = v.uv;
    return out;
}



@fragment
fn fragment(in: VOut) -> @location(0) vec4<f32> {
    let light = normalize(vec3<f32>(0.4, 1.0, 0.3));
    let diff = max(dot(normalize(in.normal), light), 0.0);

    // Color según la altura: azul oscuro en los valles, celeste en las crestas
    let k = clamp(in.height / params.x * 0.5 + 0.5, 0.0, 1.0);
    let base = mix(vec3<f32>(0.02, 0.10, 0.25), vec3<f32>(0.25, 0.85, 1.0), k);

    return vec4<f32>(base * (0.25 + 0.75 * diff), 1.0);
}
