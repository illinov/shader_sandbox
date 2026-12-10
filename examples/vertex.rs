//! Sandbox de VERTEX shader: un plano subdividido con ondas.
//! Ejecuta con:  cargo run --example vertex
//! Edita `assets/shaders/vertex.wesl` y guarda para ver el cambio en vivo.

use bevy::prelude::*;
use bevy::render::render_resource::AsBindGroup;
use bevy::shader::ShaderRef;

fn main() {
    App::new()
        .add_plugins((DefaultPlugins, MaterialPlugin::<WaveMaterial>::default()))
        .add_systems(Startup, setup)
        .add_systems(Update, orbit_camera)
        .run();
}

#[derive(Asset, TypePath, AsBindGroup, Debug, Clone)]
struct WaveMaterial {
    // x = amplitud, y = frecuencia, z = velocidad, w = libre
    #[uniform(0)]
    params: Vec4,
}

impl Material for WaveMaterial {
    fn vertex_shader() -> ShaderRef {
        "shaders/vertex.wesl".into()
    }
    fn fragment_shader() -> ShaderRef {
        "shaders/vertex.wesl".into()
    }
}

fn setup(
    mut commands: Commands,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<WaveMaterial>>,
) {
    // Un vertex shader solo puede mover vértices que existen:
    // por eso el plano lleva 100 subdivisiones (~10 000 vértices). (pd: No le pongas muchos o se rompe y se calienta jejeje)
    commands.spawn((
        Mesh3d(meshes.add(Plane3d::default().mesh().size(4.0, 4.0).subdivisions(100))),
        MeshMaterial3d(materials.add(WaveMaterial {
            params: Vec4::new(0.12, 10.0, 3.0, 0.0),
        })),
    ));

    commands.spawn((
        Camera3d::default(),
        Transform::from_xyz(0.0, 2.5, 3.0).looking_at(Vec3::ZERO, Vec3::Y),
    ));
}

/// La cámara da vueltas para que veas el relieve desde varios ángulos
fn orbit_camera(time: Res<Time>, mut camera: Single<&mut Transform, With<Camera3d>>) {
    let a = time.elapsed_secs() * 0.3;
    **camera = Transform::from_xyz(a.sin() * 3.5, 2.5, a.cos() * 3.5).looking_at(Vec3::ZERO, Vec3::Y);
}