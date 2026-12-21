# Anexo H — Inteligencia artificial y balance

## 1. Principios de la IA

1. **Honesta por defecto.** La IA ve lo que un jugador vería, salvo en dificultades marcadas como tramposas.
2. **Legible.** Sus decisiones deben tener sentido para un observador. Si acumula un ejército y ataca, debe haber una razón reconstruible.
3. **Determinista.** La IA usa el mismo RNG de la simulación, con su propio flujo. Dos partidas con la misma semilla y los mismos comandos deben producir el mismo comportamiento.
4. **Sin bloqueos.** La IA nunca debe quedarse sin gastar recursos ni con aldeanos ociosos más de un umbral.

## 2. Arquitectura

### 2.1 Gestor económico

- Mantiene una distribución objetivo de aldeanos por recurso según era y plan.
- Recalcula cada 2 segundos simulados.
- Ajusta si hay escasez de un recurso crítico para el plan actual.
- Nunca deja más de 3 aldeanos ociosos si hay recursos disponibles.

### 2.2 Planificador de construcción

- Lista de prioridades por era: casas, edificios económicos, militares, defensas, edificio de poder.
- Verifica que haya aldeanos libres antes de ordenar una construcción.
- Reconstruye edificios destruidos según prioridad.
- Coloca edificios con reglas de distancia a recursos y a la base.

### 2.3 Gestor militar

- Compone ejércitos según civilización y contra-unidades observadas.
- Mantiene un ejército mínimo de defensa en la base.
- Decide atacar cuando alcanza una masa crítica o detecta debilidad enemiga.
- Retira unidades heridas si la dificultad lo permite.

### 2.4 Gestor de exploración

- Mantiene al menos un explorador activo.
- Prioriza zonas no exploradas y recursos.
- Actualiza el mapa de conocimiento con lo observado.

### 2.5 Gestor de era

- Define un objetivo de tiempo por era según dificultad.
- Decide avanzar si la economía lo permite y no hay amenaza inmediata.
- Si la civilización tiene `era_fin`, planifica alcanzarla y activar el Legado.

### 2.6 Máquina de estados

Estados: apertura, crecimiento, agresión, defensa, asedio final. La transición se decide por tiempo, tamaño de ejército, recursos y amenazas.

## 3. Dificultades

| Dificultad | Retraso de decisión | Bonificación de recursos | Visión | Notas |
|---|---|---|---|---|
| Fácil | 4 s | 0 % | Normal | Defensiva, expansión lenta |
| Normal | 2 s | 0 % | Normal | Equilibrada |
| Difícil | 1 s | 10 % | Normal | Agresiva y adaptativa |
| Experta | 0,5 s | 20 % | Reducida | Muy agresiva |
| Tramposa | 0,25 s | 50 % | Completa | Marcada como tramposa |

La bonificación de recursos se aplica solo a la recolección, no a los costos, para que la IA siga jugando con las mismas reglas económicas.

## 4. Balance

### 4.1 Metodología

1. Simulaciones masivas con semillas fijas: 500 partidas por civilización y dificultad en su rango de eras.
2. Enfrentamientos cruzados entre todas las parejas de civilizaciones en su rango común.
3. Informes en `reports/balance/<fecha>/` con winrate, duración media, composición de ejércitos y curvas de recursos.
4. Ajustes en `data/balance/` con informe antes y después.

### 4.2 Objetivos

| Métrica | Objetivo |
|---|---|
| Winrate por civilización | 45 % a 55 % |
| Duración media de partida | 25 a 60 minutos |
| Porcentaje de partidas decididas antes del minuto 20 | Menos del 25 % |
| Porcentaje de partidas que llegan a era 12 o superior | Al menos el 40 % |
| Unidades más usadas | Ninguna por encima del 30 % del total |

### 4.3 Ajustes permitidos

1. Costos y tiempos de unidades y edificios.
2. Bonificaciones de civilización.
3. Estadísticas de unidades únicas.
4. Costos de tecnologías y de avance de era.
5. Tasas de recolección.

### 4.4 Ajustes prohibidos

1. Cambiar la regla de extinción.
2. Eliminar una civilización por bajo winrate: se ajusta, no se borra.
3. Introducir aleatoriedad no determinista para «equilibrar».
4. Modificar el orden de sistemas de simulación.

## 5. Pruebas de IA

1. Partida completa en cada una de las 24 civilizaciones, sin errores.
2. Prueba de no bloqueo: la IA no acumula más de 3 minutos sin gastar.
3. Prueba de determinismo: misma semilla, mismo comportamiento.
4. Prueba de estrés: 8 IA en mapa máximo durante 2 horas simuladas.
5. Prueba de rendimiento: la IA no debe consumir más de 2 ms por tick en el peor caso.

## 6. Criterios de aceptación del anexo H

1. Los informes de balance existen y están actualizados.
2. Ninguna civilización queda fuera del rango 42 % a 58 %.
3. La IA completa partidas en todas las civilizaciones.
4. El modo espectador funciona a 1×, 2×, 4× y 8×.
