//! Sandbox de shaders: un lienzo cuadrado que ocupa la altura de la ventana.
//! Edita `assets/shaders/sandbox.wesl`, guarda, y mira el resultado en vivo.

use bevy::prelude::*;
use bevy::render::render_resource::AsBindGroup;
use bevy::shader::ShaderRef;
use bevy::window::PrimaryWindow;

fn main() {
    App::new()
        .add_plugins(DefaultPlugins)
        .add_plugins(MaterialPlugin::<SandboxMaterial>::default())
        .add_systems(Startup, setup)
        .add_systems(Update, update_mouse)
        .run();
}

#[derive(Asset, TypePath, AsBindGroup, Debug, Clone)]
struct SandboxMaterial {
    // xy = posición del mouse en coordenadas del lienzo (centro = 0,0, altura = 1)
    // zw = libres para tus experimentos
    #[uniform(0)]
    mouse: Vec4,
}

impl Material for SandboxMaterial {
    fn fragment_shader() -> ShaderRef {
        "shaders/sandbox.wesl".into()
    }
}

fn setup(
    mut commands: Commands,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<SandboxMaterial>>,
) {
    // Lienzo de 2x2 mirando a +Z
    commands.spawn((
        Mesh3d(meshes.add(Rectangle::new(2.0, 2.0))),
        MeshMaterial3d(materials.add(SandboxMaterial { mouse: Vec4::ZERO })),
    ));

    // Cámara a la distancia justa para que el lienzo llene la altura de la ventana
    // (FOV vertical por defecto = 45°)
    let distance = 1.0 / std::f32::consts::FRAC_PI_8.tan();
    commands.spawn((
        Camera3d::default(),
        Transform::from_xyz(0.0, 0.0, distance).looking_at(Vec3::ZERO, Vec3::Y),
    ));
}

/// Pasa la posición del mouse al shader
fn update_mouse(
    window: Single<&Window, With<PrimaryWindow>>,
    mut materials: ResMut<Assets<SandboxMaterial>>,
) {
    let Some(cursor) = window.cursor_position() else {
        return;
    };
    let size = window.size();
    let m = (cursor - size * 0.5) / size.y;

    for (_, mat) in materials.iter_mut() {
        mat.mouse = Vec4::new(m.x, m.y, 0.0, 0.0);
    }
}