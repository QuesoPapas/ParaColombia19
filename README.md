# Paracolombia19 · Godot

Importa project.godot en Godot 4.5.1 estándar y pulsa F5. No requiere npm.

Incluye eventos, mejoras, seis finales, guardado automático y galería. El celular tiene mensajes, mejoras e Inicio: contactos, canal de memes, escritorio e historial. Los eventos pausan el calendario mientras decides; las aplicaciones recreativas no. Usa II para pausar manualmente.

Los cameos son parodias con diálogos inventados. Los personajes de los eventos delictivos son ficticios. El tigre es una mascota original. Los memes rotan según el mes y no modifican el balance ni el azar.

core/ contiene reglas RefCounted sin escenas ni archivos; adapters/ carga configuración y guarda; ui/ muestra el estado y envía acciones. Lee ESTRUCTURAS_DE_DATOS.md para la explicación de las estructuras.

Guardado en user://paracolombia19.json, normalmente %APPDATA%/Paracolombia19/ en Windows. El menú permite exportar/importar JSON. Nueva partida conserva la galería. Admite convertir exportaciones de la campaña completa de la versión web.

La interfaz usa una base de 880 × 495 y filtro de textura nearest. El relieve ilustrado sigue el contorno de la plantilla geográfica del proyecto.

Pruebas desde esta carpeta, con Godot en PATH:

	godot --headless --path . --editor --import --quit
	godot --headless --path . --script res://tests/run_tests.gd
	godot --path . --script res://tests/ui_test.gd -- --qa
	godot --headless --path . --script res://tests/run_simulator.gd

El simulador solicita 1.000 partidas por cada una de cinco estrategias en dos escenarios. Su ejecución solo está completa cuando genera reports/native-balance.json. Las capturas de UI usan datos de prueba, incluido el final romántico preparado para comprobar la galería.


## Teléfono y mapa · actualización visual

ui/phone_shell.gd muestra la carcasa ilustrada del teléfono. ui/main.gd anima la llegada de burbujas y la escritura con Tween. Los Tween pertenecen a sus nodos, por lo que se eliminan al salir de la pantalla.

Inicio → El rugido → Enviar sticker del tigre: alterna tres expresiones con entrada y rebote. También disponible en Contactos → Tigre. El sticker anterior se reemplaza para no acumular nodos. Son reacciones locales; no se envían por internet ni modifican el estado económico.

El mapa usa art/relieve.png. El shader ui/relief.gdshader sombrea las regiones bloqueadas, y Godot dibuja los marcadores de decisiones políticas. Usa la rueda para acercar, arrastra para desplazar el mapa y pulsa un marcador para abrir la decisión en el celular. Guardar celular amplía el mapa.

## Chats persistentes y notificaciones

core/inbox.gd mantiene las conversaciones, pendientes, no leídos y preferencias. Se guardan junto a la partida cada segundo, al recibir mensajes, al abrir un chat y al cerrar con la ventana del juego. Cada conversación conserva sus 32 mensajes más recientes. Los pendientes reanudan su tiempo restante al abrir el juego: no se simulan mensajes durante el tiempo que estuvo cerrado.

Los personajes envían mensajes aun fuera de su pantalla. Llegan avisos dentro del celular con sonido y un contador CHATS (n). Pulsar el aviso abre su conversación; abrir un chat marca sus mensajes como leídos. Los eventos vencidos conservan su historial en Archivo. Las respuestas con stickers permanecen en el historial y la contestación puede llegar mientras estás en otra pantalla.

El menú ☰ permite desactivar avisos sonoros y animación Matrix por separado. Las notificaciones suenan aunque la música esté apagada. Estas preferencias también persisten. Importar/exportar JSON incluye el celular; Nueva partida borra sus conversaciones y conserva la galería. Guardados anteriores sin el campo phone siguen siendo compatibles.

ui/conversation.gd presenta avatar, cabecera verde, indicador de escribiendo, burbujas y selector de stickers. Las decisiones siguen pasando por Resolver: un sticker no gasta recursos ni resuelve un evento. Los checks son decoración de entrega local; no hay conexión con WhatsApp ni envío a personas reales.

## Jhonathan y NODO 404

Jhonathan / NODO 404 aparece en los chats del celular. Jonatan Gómez aparece en los tres encuentros morados y en el final romántico. Se mantienen los identificadores de guardado. Las vistas ilustradas se encuentran en art/vistas. El resumen del final muestra las cifras de la partida actual.

Jhonathan y NODO 404 son la misma identidad. Su retrato enmascarado está en art/anonymous.png y tiene movimiento suave. Los chats antiguos de NODO se fusionan al cargar. El retrato personal sigue pendiente de la imagen del usuario. El efecto de intrusión de ui/intrusion.gd dibuja lluvia de código y un aviso durante cuatro segundos, sin bloquear los clics ni consumir el azar del núcleo. Se reduce la opacidad sobre el teléfono para mantener la lectura.

Prueba adicional de persistencia en disco:

	godot --headless --path . --script res://tests/inbox_test.gd
