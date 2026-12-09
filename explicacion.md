# Shaders
Hay varios tipos de shaders, los 3 principales son `Vertex Shader`, `Fragment Shader` y `Compute Shader`. Con los que trabajamos principalmente para efectos visuales es con vertex y fragment, mientras que compute son utilizados para calculo de particulas y cosas asi.  

Un shader es una funcion que se ejecuta una vez por cada pixel, para todos los pixeles a la vez.  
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

