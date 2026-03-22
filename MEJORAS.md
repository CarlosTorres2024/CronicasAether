# Crónicas de Aether: Registro de Mejoras

Este documento resume todos los cambios y mejoras implementadas para refinar la jugabilidad, el combate y la narrativa.

### 1. Sistema de Combate y Físicas
*   **Colisiones Blindadas:** Se ajustó el radio físico a **8.0 píxeles** para Aldric y enemigos. Esto evita el efecto de "pegamento" y permite que los personajes se deslicen entre sí sin atravesarse.
*   **Ataque vs. Cuerpo:** Se incrementaron los rangos de ataque (**Stalkers: 32, Brutes: 36, Boss: 45**) para asegurar que las sombras puedan golpear antes de chocar físicamente.
*   **Inteligencia de Persecución:** Los enemigos ahora siguen al jugador de forma **implacable** cuando entran en rango de visión, eliminando la dispersión involuntaria durante el combate.
*   **Reculada (Self-Recoil):** Se aumentó la fuerza del rebote un **30%**. Al acertar un golpe, el enemigo sale despedido hacia atrás, abriendo un hueco táctico para el jugador.

### 2. Dinamismo de Cámara y Visuales
*   **Balanceo al Caminar (Bobbing):** Implementado un efecto de vaivén senoidal que da sensación de peso y paso rítmico.
*   **Suavizado de Posición (Smoothing):** Activado el seguimiento fluido de cámara para eliminar tirones al cambiar de dirección.
*   **Ordenamiento de Profundidad (Y-Sort):** Creado un contenedor `Enemies` con Y-Sort habilitado. Ahora el jugador y los enemigos se dibujan correctamente (delante o detrás) según su posición vertical.

### 3. Mecánicas Basadas en la Historia
*   **Absorción de Esencias:** La espada de Aldric ahora absorbe fragmentos de Aether (brillos azules) de los enemigos derrotados.
*   **Crecimiento de la Espada:** Cada **10 esencias**, la espada sube de nivel, aumenta su daño y el HUD muestra el progreso `(X/10)`.
*   **Feedback de Poder:** Se añadió un destello visual azulado al absorber esencias y un mensaje de resonancia al subir de nivel.

### 4. Personajes y Narrativa
*   **Lyra Ashcombe (NPC):** Incorporada como el núcleo emocional al inicio del juego, con diálogos que dan contexto al peligro del Érebo.
*   **Sistema de Diálogos:** Implementado un sistema secuencial para NPCs, permitiendo a personajes como Serel y Lyra decir múltiples frases seguidas al interactuar.
*   **Limpieza de Entorno:** Se eliminaron todos los objetos grises decorativos (ruinas, pilares, obstáculos) para un área de combate limpia y despejada, manteniendo solo las mallas y límites necesarios para la jugabilidad.

### 5. Estabilidad Técnica
*   **Corrección de Tipos:** Se migró el daño de ataque de `int` a `float` para permitir un crecimiento de poder progresivo y preciso.
*   **Fix de Errores Críticos:** Resueltos fallos de punteros nulos en el spawn de enemigos y funciones inexistentes en el sistema de NPCs.

---
*Estado actual: Sólido, dinámico y alineado con el documento de historia.*
