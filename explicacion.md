# Shaders
Hay varios tipos de shaders, los 3 principales son `Vertex Shader`, `Fragment Shader` y `Compute Shader`. Con los que trabajamos principalmente para efectos visuales es con vertex y fragment, mientras que compute son utilizados para calculo de particulas y cosas asi.  

# Fragment sahder
Un fragment shader es una funcion que se ejecuta una vez por cada pixel, para todos los pixeles a la vez.  
Cada ejecucion recibe una sola cosa, la posicion `uv` de ese pixel y devuelve una sola cosa, el color de ese pixel.  
Cada pixel no tiene vision de sus vecinos ni recuerda su estado anterior.  
Todo lo que se ve en la pantalla es resultado de matematicas sobre `uv`.  

* El color es un `vec3<f32>` para los 3 numeros RGB y son valores entre 0.0 y 1.0.  
* (0,0,0) puedes verlo como sin color, es negro.  
* (1,1,1) es color blanco.  
* Es bligatorio usar los numeros decimales; se pone 1.0 no 1  
* `let` crea un valor que no cambia y `var` uno que si puedes modificar.  
* `uv` que es la direccion del pixel que se esta pintando, tiene componentes para sus coordenadas:  
  * `uv.x`: Que tan a la izquierda o a la derecha esta.  
  * `uv.y`: Que tan arriba o abajo esta.  
* Para dibujar nuestro shader definimos un "lienzo". Su centro es la coordenada (0,0).  

## WESL
Ten en cuenta que en bevy y sus coordenas uv en una pantalla, el origen (0,0) es el punto que esta en la esquina superior izquierda.  

En este sandbox para practicar shaders utilizamos una estructura un poco extraña con un archivo WESL.
wesl es el estandar de la comunidad para trabajar con shaders webgpu podemos usar imports para utilizar cosas que bevy ya escribio:  
* `import bevy_pbr::render::forward_io::VertexOutput;` es el paquete de datos de cada pixel, contiene cosas como la posicion de los pixeles en la pantalla y sus uv, que son definidas como `in.uv`.  
* `import bevy_pbr::render::mesh_view_bindings::globals;` es un bloque de datos que bevy da a todos los shaders y de este utilizamos `globals.time` que son los segundos desde que arranco el programa.  
* `@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> mouse: vec4<f32>;`: Aqui estamos creando una variable llamada mouse que es un tipo de variables llamadas `uniforms`; variables que valen lo mismo para todos los pixeles en un fotograma, el valor de esta variable no lo calcula el shader, sino que se lo manda bevy. Esta variable es de tipo `vec4<f32>` que es un grupo de 4 numeros decimales y para estos solo usamos los primeros 2 que son las $x$ $y$ de `mouse`. `@group(...) @binding(0)` es la direccion de la variable mouse y esto se llena en el `main.rs` donde usamos `#[uniform(0)]` sobre la variable mouse.  
  * Basicamente lo que hace esta linea es declarar una variable de nombre `mouse` esperando que sea bevy quien le asigne un valor.  
  * Es un vec4 y solo usamos los 2 primeros numeros para coordenadas y podemos usar los otros dos para detectar un click y cosas asi.  
  * En cada frame Rust lee el cursor y actualiza este valor y el shader solo lo lee.  
  * Al ser una variable `uniform`, todos los pixeles saben la ubicacion del mouse y deciden que hacer con ella segun donde este.  
* Tenemos constantes declaradas como PI y TAU. Esto son solo valores en radianes para expresar una media vuelta con pi y una vuelta completa con tau(2 pi) y se usan para rotar y dibujar cosas circulares.  
* Podemos crear funciones para realizar calculos complejos y modular mejor nuestros shaders. Una funcion tiene la siguiente estructura un poco similar a rust:  
```wesl
fn nombre(entrada1: tipo, entrada2: tipo) -> tipo_de_salida {
    // cálculos
    return resultado;
}
```
En la plantilla tenemos definidas un par de funciones utiles que puedes utilizar:  
* `hash21`: Convierte una posición en un número "aleatorio" (siempre el mismo para la misma posición). Sirve para variar cosas: runas distintas, chispas en lugares distintos
* `noise2`: Aleatorio suave, como manchas que cambian poco a poco
* `fbm`: Varias capas de noise2 sumadas. Da aspecto de nubes, humo o fuego
* `sd_seg` Distancia de un punto a una línea recta. Sirve para dibujar líneas, estrellas y runas
* `line_glow`: Convierte una distancia en una línea brillante con halo
* `rotate`: Gira un punto alrededor del centro

La funcion principal es `shade`, que recibe los `uv`(ubicacion de cada pixel), el tiempo `t` y en este caso tambien un tercer parametro `m` que es la ubicacion del mouse por si queremos tambien hacer algo con esto:  
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {

}
```

Finalmente la GPU lo que hace es llamar la funcion etiquetada con `@fragment`:  
```wesl
@fragment
fn fragment(in: VertexOutput) -> @location(0) vec4<f32> {
    let uv = in.uv - vec2<f32>(0.5);
    let col = shade(uv, globals.time, mouse.xy);
    return vec4<f32>(col, 1.0);
}
```
* `@fragment`: le dice a la gpu que ejecute esta funcion una vez por cada pixel 
* `in: VertexOutput`: es el paquete de datos del pixel que importamos que nos otorga bevy y contiene los `uv`.  
* `-> @location(0) vec4<f32>`: significa que la funcion devuelve 4 numeros, rojo, verde, azul y transparencia y los manda al destino 0 que es la pantalla.  
* `let uv = in.uv - vec2<f32>(0.5);`: `in,uv`: nos da los `uv` con un valor de de 0 a 1, si restamos 0.5 a todos los `uv` ahora tenemos un valor de -0.5 a 0.5, de esta manera el pixel central pasa de ser 0.5 a 0. Hacer esto simplifica mucho los calculos para que todo quede simetrico y centrado. Por ejemplo, para dibujar un circulo ocupas saber la disntancia hacia el centro de todos los puntos y para esto necesitas saber donde esta centro, si este es simplemente (0,0) esta free... el radio del circulo no es mas que `let r = length(uv);` sin tener que andar restando 0.5 a cada rato.  
Pero esto deja algo curioso causa de lo que mencione al inicio, en bevy el origen es la esquina superior izquierda, entonces, ahora con nuestro origen en 0,0 el eje Y crece hacia abajo... la esquina superior izquierda ahora tiene la coordenada -0.5,-0.5  
* `let col = shade(...)`: manda a llamar a la funcion principal de nuestro shader pasandole los argumentos que definimos.  
* `return vec4<f32>(col, 1.0);`: en este ejemplo simple, lo que hace es tomar el output de nuestra funcion shade y agregarle la opacidad establecidad en 1.0 siempre, claro que esto lo puedes cambiar y no debe ser asi.  

Como nota, ademas de las funciones que hacemos nosotros, WGSL tiene built-in functions, como step, smoothstep, length, mix... puedes verlas aqui:  
https://www.w3.org/TR/WGSL/#builtin-functions  
https://google.github.io/tour-of-wgsl/
https://thebookofshaders.com
https://iquilezles.org/articles/

Algunas interesantes:  
* Mezclar	`mix(a, b, f)`	Mezcla a y b según f (0 a 1)
* Bordes	`step(borde, x)`, `smoothstep(a, b, x)`	Corte brusco o transición suave
* Limitar	`clamp(x, min, max)`, `saturate(x)`, `min`, `max`	Mantener un valor en un rango
* Redondear	`floor`, `ceil`, `fract`, `round`	Parte entera, parte decimal
* Signos	`abs`, `sign`	Valor absoluto, -1/0/1
* Curvas	`sin`, `cos`, `pow(x, n)`, `exp`, `sqrt`	Ondas, potencias, caídas
* Vectores	`length`, `distance(a, b)`, `dot`, `normalize`	Distancias y direcciones
* Ángulos	`atan2(y, x)`	Ángulo de un punto (en WGSL se llama atan2)
* Elegir	`select(falso, verdadero, condición)`	Un if sin ramas

## Ejemplos
### Color solido
Si hacemos que nuestro shader simplemente regrese un color sin importar que, vamos a obtener toda la pantalla de ese color:  
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    return vec3<f32>(1.0, 0.0, 0.0);
}
```

### Gradiente
Podemos usar la posicion del pixel como base para calcular su color y asi obtenemos un gradiente.  
En este ejemplo, el lienzo mide 1 de ancho, y dijimos antes sus bordes son -0.5 y 0.5, si restamos 0.5 obtenemos valores posibles de 0 a 1.  
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    return vec3<f32>(uv.x + 0.5, uv.y + 0.5, 0.0);
}
```

### Distancia hacia el centro
Si ahora calculamos la disntancia hacia el centro y solo usamos esta para definir los 3 componentes de color de cada pixel, obtenemos un centro oscuro que va aclarandose conforme te alejas del centro.  
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    let r = length(uv);
    return vec3<f32>(r);
}
```

### Formas con bordes
Ahora, la funcion `step(a,b)` recibe dos argumentos y regresa 0 o 1:  
* 0: b es menor que a.  
* 1: b es mayor que a.  
Si calculamos la distancia hacia el centro y ademas redondeamos de esta manera, vamos a obtener un circulo negro sobre un fondo blanco, pues en el centro la distancia es casi 0 y esta mas cerca de ese threshold de 0.25 y se redondea a 0.  
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    let r = length(uv);
    let disc = step(0.25, r);
    return vec3<f32>(disc);
}
```
### Invertir color para invertir figura y fondo
Si ahora previamente a 1 le restamos ese valor redondeado, invertimos los colores, ahora es un circulo blanco sobre un fondo negro, pues dado que en el centro tenemos un valor de distancia muy cercano a cero, restarle esto a 1 esta muy por encima del threshol de 0.25 y se redondeara a 1.  
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    let r = length(uv);
    let disc = 1.0 - step(0.25, r);
    return vec3<f32>(disc);
}
```

### Transiciones suaves
Si ahora usamos `smoothstep(a,b,x)`, este hace una transicion suave entre a y b y ya no tenemos un borde tan marcado
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    let r = length(uv);
    let disc = 1.0 - smoothstep(0.24, 0.26, r);
    return vec3<f32>(disc);
}
```

### Dibujar un anillo
Ahora en vez de usar la distancia hacia el centro de cada pixel, podemos medir la distancia del pixel hacia un anillo de radio n.  
Esto lo logramos calculando la diferencia entre el radio n que queremos y la distancia del pixel hacia el centro (r).
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    let r = length(uv);
    let ring = 1.0 - smoothstep(0.0, 0.01, abs(r - 0.25));
    return vec3<f32>(ring);
}
```

### Colorear fondo y figura
Ahora que ya podemos definir los bordes y con ello formar una "figura" la cual podemos distinguir del "background" siendo colores blanco y negro, podemos usar la funcion `mix(a,b,f)` la cual regresa `a` si `f` es cero y `b` si f es 1, para cambiar el color que queremos regresar mas alla de blanco o negro:  
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    let r = length(uv);
    let disc = 1.0 - smoothstep(0.24, 0.26, r);
    let fondo = vec3<f32>(0.0, 0.05, 0.1);
    let forma = vec3<f32>(0.1, 1.0, 0.4);
    return mix(fondo, forma, disc);
}
``` 

### Glow/brillo
Ahora podemos conseguir un efecto de glow o brillo usando la funcion exponencial de un numero negativo, pues e^-n = 1/e^n da un valor que decrece conforme aumenta n y en n=0 da 1, que es color blanco.  
Si usamos esto con el disco que calculamos anteriormente cuyo color era blanco con valor numerico 1, y con un fondo negro con valor numerico 0, en el centro del circulo vamos a tener el valor de color mas grande posible que va a ir decresiendo conforme nos alejamos del centro. Teniendo entonces el valor de brillo por pixel y el valor de "color" que distingue la figura del fondo, sumamos ambas y las multiplicamos por el vector de color que queremos hacer brillar:  
```wesl
fn shade(uv: vec2<f32>, t: f32, m: vec2<f32>) -> vec3<f32> {
    let r = length(uv);
    let disc = 1.0 - smoothstep(0.19, 0.21, r);
    let glow = exp(-r * 6.0);
    return vec3<f32>(0.1, 1.0, 0.4) * (disc + glow);
}
```


# Vertex shader
Un vertex shader es una funcion que la GPU ejecuta en paralelo una vez por cada vertice.   
Una malla es un conjunto de vertices unidos en forma de triangulos.  
La funcion de un vertex shader recibe un vertice y devuelve donde sera dibujado en la pantalla (ademas de los datos extras que quieras procesar para cambiar el comportamiento).  
Cada vertice desconoce el estado de los otros vertices y su estado anterior.  

Tenemos 3 espacios distintos al rededor de los cuales vamos a trabajar:  
1.- `Local`: La posicion del vertice dentro de su propia malla. Es un vector que apunta desde el centro de la malla hasta la posicion local del vertice.  
2.- `Mundo`: Donde queda esa malla en la escena despues de aplicarle su transform (posicion, rotacion y escala).  
3.- `Clip(pantalla)`: Donde cae en la imagen vista por la camara.  

Otros conceptos a tener en cuenta para recordar:  
* `normal`: o vector normal, es un vector que apunta hacia donde mira la superficie de ese punto, es perpendicular a el. Sirve para la luz, pues una superficie recibe mas luz cuando la normal de su superficie apunta hacia la luz. Las normales permiten  saber hacia que direccion esta inclinado cada punto.  
* `uv`: son coordenadas dentro de una superficie que van de 0 a 1. Puedes pensarlo como un mapa pegado a una malla, se utilizan para texturas tambien pues dice que punto de la imagen va en cada vertice de la malla.  
    * `u` significa de izquierda a derecha y `v` de arriba a abajo.  

* Una malla tiene vertices, que son puntos en esa malla y tiene 3 listas que de forma enumerada describen informacion de cada vertice:  
   * Lista 0 (position/local)
   * Lista 1 (normal)
   * Lista 2 (uv)
   * Se accede a cada una de esas listas con `@location(n)`

Primero vamos por partes con el codigo de `vertex.wesl`, es similar al que vimos para fragment shaders:  

Primero pedimos las funciones que bevy ya tiene implementadas para trabajar con shaders
```wesl
import bevy_pbr::render::mesh_functions::{get_world_from_local, mesh_position_local_to_clip};
import bevy_pbr::render::mesh_view_bindings::globals;
```
`get_world_from_local`: Devuelve una matriz que convierte posiciones de local a mundo. Esta matriz depende de su transform.  
`mesh_position_local_to_clip`: Toma esa matriz y una posicion local para aplicar la transformacion y despues la lleva a la pantalla(clip space). local → mundo → cámara → pantalla.  
`globals`: Es una variable que bevy mantiene actualizada con datos globales, como el tiempo o segundos desde que arranco el programa.  

Despues declaramos una variable uniform; variable de solo lectura que es igual para todos los vertices y pixeles de esa malla:  
```wesl
@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> params: vec4<f32>;
```
Con `@group(...) @binding(0)` declaramos la direccion donde la GPU guarda ese dato, el numero usado en `binding(0)` debe coincidir con el que usaste en la variable a la que le asignaste la macro `#[uniform(0)]` en rust para compartir este dato.  
Esta variable es un vector de 4 valores, donde params.x o el primer valor es una amplitud, params.y es la frecuencia y params.z es la velocidad


Despues tenemos una estructura la cual define la informacion que nuestro shader va a recibir de nuestro programa por cada vertice de la malla:  
```wesl
struct Vertex {
    @builtin(instance_index) instance_index: u32,
    @location(0) position: vec3<f32>,
    @location(2) uv: vec2<f32>,
};
```
`@location(N)`: Como mencione al inicio de esta seccion, las mallas tienen ranuras donde almacenan informacion de cada vertice de forma enumerada. Por convención de Bevy, la 0 es la posición/local(vector desde el centro de la malla hasta la posicion del vertice), la 1 la normal (vector perpendicular al vertice) y la 2 el uv(una especie de "coordenadas" relativas que se asignan a cada vertice y van entre 0 y 1). Aquí no pedimos la 1 (normal) porque la calculamos nosotros, y por eso salta del 0 al 2. Pedir solo lo que usas está permitido.  
`position: vec3<f32>`: es la posición local del vértice (x, y, z).  
`uv` son las coordenadas de textura del vértice. Ahora no lo usamos para nada visible, pero lo pasamos.  
`@builtin(instance_index)`: es un dato que genera la propia GPU, no la malla: qué copia de la malla se está dibujando. Se lo das a get_world_from_local para que sepa de qué entidad sacar el Transform.  


Despues definimos la estructura de lo que va a regresar nuestro vertex shader que es despues tambien el input de un fragment shader:  
```wesl
struct VOut {
    @builtin(position) clip_position: vec4<f32>,
    @location(0) height: f32,
    @location(1) normal: vec3<f32>,
    @location(2) uv: vec2<f32>,
};
```
`@builtin(position) clip_position`: Lo utiliza la GPU para dibujar los triangulos, dice donde cae el vertice en la pantalla.  
`@location(n)`: Ahora con location definimos una tabla diferente de salida a la que accede el fragment shader despues para los que definimos height, normal y uv.  
Tambien ocurre interpolacion, si bien el vertex shader corre una vez por cada vertice, cuando esto se pasa a un fragment shader, este corre una vez por cada pixel, y en cada pixel hay varios triangulos y por ende hay varios vertices, por lo que la gpu mezca automaticamente los valores de los vertices, por esta razon `height` llega suavizado.  

Ahora simplemente tenemos funciones auxiliares como las que teniamos en el fragment shader, la funcion `wave` lo que hace es calcular la altura de la superficie en un punto `p` para un tiempo `t`:
```wesl
fn wave(p: vec2<f32>, t: f32) -> f32 {
    let d = length(p);
    return params.x * sin(d * params.y - t * params.z) / (1.0 + d * 2.0);
}
```
`length(p)` es la distancia al centro (la misma idea de siempre).  
`sin(d * frecuencia - t * velocidad)` crea ondas que viajan: el tiempo se resta para que se muevan hacia afuera.  
`params.x * ...` escala la altura con la amplitud.  
`/ (1.0 + d * 2.0)` hace que las ondas se debiliten con la distancia, como en agua de verdad.  

Ahora con `@vertex` definimos la funcion del vertex shader, en general, recibe la estructura `Vertex` que definimos y regresa la estructura `VOut` que tambien definimos.  
```wesl
@vertex
fn vertex(v: Vertex) -> VOut {
}
```

Y posteriormente el fragment shader recibe ese `VOut` y regresa lo normal, el vector RGBA  
```wesl
@fragment
fn fragment(in: VOut) -> @location(0) vec4<f32> {
}
```
## Ejemplos
Primero partamos de una base para modificar nuestro vertex shader:  
```wesl
@vertex
fn vertex(v: Vertex) -> VOut {
    var pos = v.position;

    // Aqui cambiamos cosas

    var out: VOut;
    out.clip_position = mesh_position_local_to_clip(
        get_world_from_local(v.instance_index),
        vec4<f32>(pos, 1.0),
    );
    out.height = 0.0;
    out.normal = vec3<f32>(0.0, 1.0, 0.0);
    out.uv = v.uv;
    return out;
}
```
* Con `var pos = v.position;` definimos una copia de coordenadas locales del vertice.  
* Despues inicializamos la estructura que vamos a retornar `var out: VOut;`  
Ahora en la siguiente seccion de codigo:  
```wesl
out.clip_position = mesh_position_local_to_clip(
    get_world_from_local(v.instance_index),
    vec4<f32>(pos, 1.0),
);
```
`vec4<f32>(pos, 1.0),` lo que hace es tomar la posicion final (x,y,z) y convertirla en 4 dimensiones agregandole un 1 para asi permitir trasladar ese punto matematicamente.  
`get_world_from_local(v.instance_index)` pide la matriz de esta entidad llamada world_from_local, que es su transform (coordenadas, rotacion, escala), esta matriz al mutiplicarla por una posicion, la mueve, la rota y la escala de golpe. Convierte asi un punto local (dentro de la malla) a mundo (en la escena).  
En todos los frames bevy sube al buffer una lista de las matrices de transform de todas las entidades, con `instance_index` le indicamos cual de todas esas es la que queremos, para referirnos a la entidad a la que pertenece el vertice actual.  
`mesh_position_local_to_clip(matriz, posición)` multiplica tu posición por esa matriz y por la de la cámara. El resultado es la posición en pantalla.
En resumen, esta porcion de codigo toma la posición que ya modifiqué, la pone en el mundo según el Transform de la entidad y la proyecta en la cámara.  

Despues llenamos las casillas extras que va a usar el fragment shader:  
```wesl
out.height = 0.0;
out.normal = vec3<f32>(0.0, 1.0, 0.0);
out.uv = v.uv;
```
`height = 0.0`: Lo usamos mas adelante cuando calculamos una altura.  
`normal = (0, 1, 0)`: "esta superficie mira hacia arriba" es lo unico que dice hasta ahora, mas adelante lo calculamos.  
`uv = v.uv`: simplemente reenvía el uv que llegó con el vértice, sin cambios.
Finalmente simplemente se retorna toda la estructura para que la consuma el fragment shader.  

Ahora si comencemos

### Mover todos los vertices por igual
Si simplemente cambiamos la posicion en y de los vertices, lo unico que hacemos es desplazar la malla medio metro hacia arriba:  
```wesl
pos.y += 0.5;
```

### Mover de acuerdo a su posicion
Podemos hacer que la altura en `y` de cada vertice dependa de su posicion en `x`, de esta manera generamos una "rampa":  
```wesl
pos.y += pos.x * 0.5;
```

### Ondas estaticas
Ahora vamos ondular la malla de una forma fija.  
Para ello sacamos la distancia desde el centro en el eje `x` y `z` (recordemos que `y` es la altura)
La funcion seno da un valor entre -1 y 1, si simplemente le pasamos `d` vamos a tener unas curvas muy suaves y separadas, pero si lo multiplicamos por otro valor constante, estamos aumentando la frecuencia de la onda; disminuyendo la longitud de onda y por ende, creando muchas mas oscilaciones por cada pequeño cambio de `d`, por eso `sin(d * 10.0)`. Ahora si este valor lo multiplicamos por otra constante, en este caso 0.1, lo que hacemos es controlar la amplitud de la onda; que tan alta respecto al punto de equilibrio de la onda es. k * sin(x) hace que ahora en vez de obtener valores entre -1 y 1, nos de valores entre -k y k.  
Finalmente simplemente hacemos que estos valores sean los que actualicen la altura o valor en `y`:  
```wesl
let d = length(pos.xz);
pos.y += 0.1 * sin(d * 10.0);
```

### Ondas animadas
Ahora si utilizamos el diferencial de tiempo que nos da bevy dentro de la funcion seno, podemos obtener un valor que cambia en cada frame, si este tiempo lo multiplicamos por otra constante podemos modificar la velocidad de la ondulacion, y si el tiempo lo restamos o sumamos cambiamos la direccion de la ondulacion.  
```wesl
let d = length(pos.xz);
pos.y += 0.1 * sin(d * 10.0 - globals.time * 3.0);
```

De esta forma es como ya sabemos que para generar movimiento simplemente hacemos operaciones con las coordenadas de los vertices y los diferenciales de tiempo y jugamos con ellos con hiperparametros que podemos ajustar a nuestro gusto.  
La funcion `wave()` de la plantilla hace esto mismo pero esta separado en una funcion diferente para modular mas el codigo.  

### Combinar con fragment shader
Ahora usando nuestra funcion `wave()` que hace lo mismo que ya vimos, podemos ademas de actualizar el valor de la altura en el eje `y`, guardarlo en la estructura que recibe el fragment shader, para que de esta forma, el fragment shader dibuje con un color mas oscuro las partes bajas de las ondas
```wesl
let h = wave(pos.xz, globals.time);
pos.y += h;
///
out.height = h;
```

### normales e iluminacion
Ahora, el paso anterior simplemente dibujaba dos colores con pequeño gradiente suave simplemente para diferenciar los valles de las crestas, pero ahora, si bien el cambio lo vas a notar muy sutil, ahora vamos a crear una iluminacion mas realista.  
Fijate el codigo anterior y recuerda que vector retornabamos como normal, que era simplemente un vector que pauntaba hacia arriba (0,1,0) y esto era asi para todos y cada uno de los vertices, ahora vamos a agregar mas detalle calculando el normal real de cada vertice, tomando en cuenta ahora las inclinaciones

```wesl
let e = 0.01;
let t = globals.time;
let dx = wave(pos.xz + vec2<f32>(e, 0.0), t) - wave(pos.xz - vec2<f32>(e, 0.0), t);
let dz = wave(pos.xz + vec2<f32>(0.0, e), t) - wave(pos.xz - vec2<f32>(0.0, e), t);
out.normal = normalize(vec3<f32>(-dx / (2.0 * e), 1.0, -dz / (2.0 * e)));
```