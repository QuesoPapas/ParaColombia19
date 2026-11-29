# Estructuras de datos usadas

Las implementaciones reutilizables están en core/structures.gd. Array es un arreglo dinámico y Dictionary un mapa clave-valor. Las demás clases se construyen sobre estas primitivas.

| Estructura | Dónde | Cómo se usa |
|---|---|---|
| Arreglos | state.gd, event_db.gd, spawner.gd; data/phone.json | Puntos activos, eventos, opciones, contactos y mensajes. Se recorren en orden y se accede por índice. |
| Lista enlazada | structures.gd: LinkedLog y LogEntry; session.gd: record; ui/main.gd: show_history | Historial cronológico. Cada nodo guarda mes/texto y next. first y last permiten agregar al final sin recorrer todos los nodos. |
| Pila | structures.gd: Stack; ui/main.gd: navigation, show_tab, _open, go_back | Navegación del celular. Guarda la pantalla anterior; Volver extrae la última (LIFO). No deshace decisiones económicas. |
| Cola | structures.gd: Queue; session.gd: notifications; ui/main.gd: _process | Avisos mostrados en orden de llegada (FIFO), uno cada tres segundos. También se utiliza en BFS. |
| Clave-valor | core/state.gd: s; save_system.gd; JSON | Estado identificado por claves: mes, F, C, R, A, levels. levels["bodegas_redes"] identifica el nivel independientemente de su posición visual. |
| Arreglo disperso | structures.gd: SparseArray; session.gd: ledger y record | Resumen económico indexado por mes. Solo almacena meses registrados. Varias acciones en el mismo mes reemplazan su resumen; el historial enlazado conserva todas las acciones. |
| Matriz dispersa | structures.gd: SparseMatrix; ui/map.gd: refresh | Celdas ocupadas por puntos. Clave Vector2i(fila,columna), celdas de 12 píxeles. Busca otra celda si está ocupada para separar marcadores. No almacena toda la imagen del mapa. |
| Árbol | structures.gd: CatalogTree; session.gd: tree; ui/main.gd: show_upgrades | Gobierno → grupo → mejora → niveles. La UI consulta groups() y branches(). Los requisitos se validan aparte en upgrades.gd. |
| Conjunto | structures.gd: IdSet; event_db.gd: eligible; RegionGraph.route | IDs únicos: evita repetir eventos morados vistos y revisitar regiones en BFS. Dictionary implementa la pertenencia; añadir el mismo ID dos veces no duplica elementos. |
| Grafo | structures.gd: RegionGraph; data/connections.json; session.gd: route_for | Regiones como vértices, conexiones bidireccionales como aristas. BFS encuentra el camino con menos conexiones desde Andina al evento, pasando por regiones desbloqueadas. Son conexiones de juego, no rutas reales de transporte. |

## Ejemplo de una decisión

1. Spawner añade un punto al arreglo de eventos activos.
2. La matriz dispersa asigna una celda libre al marcador.
3. Abrir un mensaje apila la pantalla anterior del celular.
4. El grafo calcula la ruta usando una cola y un conjunto de visitados.
5. Resolver actualiza el Dictionary del estado.
6. Session añade un nodo al historial, actualiza el resumen disperso y encola un aviso.
7. SaveSystem serializa los datos y FileStorage escribe el archivo. La UI solo presenta el resultado.

## Costos y límites reales

- Arreglo: índice O(1), recorrido y búsqueda O(n), append amortizado O(1). La búsqueda de eventos por ID actualmente recorre el catálogo; no es un índice hash.
- Lista enlazada: añadir al final O(1), recorrer/exportar O(n), memoria O(n). No tiene acceso directo eficiente por índice.
- Pila: push/pop al final del Array, amortizado O(1).
- Cola: usa un índice head; compacta periódicamente. Amortizado O(1), pero una compactación individual cuesta O(n).
- Dictionary y conjunto: consulta/inserción O(1) promedio, sin garantía de ese costo en el peor caso.
- Arreglo disperso: memoria O(k) para k meses presentes. En 48 meses el ahorro es pequeño; su utilidad aquí es representar meses sin datos y permitir campañas extensibles.
- Matriz dispersa: memoria O(p) para p puntos, consulta de celda O(1) promedio. Buscar espacio recorre celdas por anillos cuadrados; no garantiza la distancia euclidiana mínima ni comprueba fronteras geográficas.
- Árbol: construcción proporcional a grupos, mejoras y niveles. Buscar un grupo recorre sus hermanos; no es un árbol binario de búsqueda.
- Grafo: listas de adyacencia, memoria O(V+E). BFS clásico cuesta O(V+E), pero esta implementación tiene costos adicionales: allowed es Array y reconstruye con push_front. Para muchas regiones convendría un IdSet de permitidos y reconstruir al revés.

## Persistencia y arquitectura

Se guardan estado, galería, historial y resumen económico. La lista enlazada se serializa como Array y se reconstruye al cargar. La navegación y los avisos temporales no persisten. Árbol y grafo se reconstruyen desde configuración; la matriz se recalcula al dibujar.

core/ no depende de controles, escenas ni FileAccess. adapters/ se ocupa de archivos y ui/ de presentación. El celular consume estos servicios. Contactos y memes son contenido recreativo: no modifican las reglas económicas ni la semilla aleatoria y no se conectan a servicios externos.

Las pruebas de tests/run_tests.gd comprueban estructuras, reglas, rutas y persistencia. tests/ui_test.gd comprueba navegación del celular, contactos, decisiones, compras y galería, y genera capturas reales.

## Estructuras en los chats persistentes

core/inbox.gd mantiene threads, unread y registered como Dictionary por ID. Cada historial es un Array acotado a 32 entradas. registered actúa como conjunto de conversaciones ya sembradas para impedir mensajes iniciales duplicados.

pending es un Array de entregas programadas con tiempo restante; se recorre en cada avance y se extraen las listas para entregar. No es la Queue FIFO genérica: distintos chats pueden tener plazos diferentes. Su costo es O(p) por actualización para p pendientes. La Queue de structures.gd sigue usándose en avisos del juego y BFS.

SaveSystem serializa estos diccionarios y arreglos como phone junto a la partida y valida tipos, tamaños, índices de stickers y contadores al importar. El estado de pantalla active se reinicia al cargar. Las respuestas pendientes continúan al cambiar de vista y se conservan al cerrar. La pila sigue gobernando Volver. ui/conversation.gd solo representa el modelo y solicita respuestas; no modifica las reglas económicas.
