# NUVORA COMPONENT LIBRARY

**Versión:** 1.0  
**Estado:** Especificación de diseño  
**Dirección de diseño:** Nuvora Design System  
**Estilo:** Premium Playful  
**Documento relacionado:** `docs/design/NUVORA_VISUAL_LANGUAGE.md`

---

# 1. Propósito

Este documento define la biblioteca visual y funcional de componentes de Nuvora.

Su finalidad es establecer cómo deben verse, comportarse y adaptarse los componentes de la aplicación para garantizar una experiencia coherente, moderna, accesible y de calidad premium.

No se pretende crear todos los componentes desde cero. Se debe aprovechar la infraestructura existente, adaptar los componentes que lo necesiten, unificar duplicidades y crear componentes compartidos únicamente cuando exista una necesidad real.

Este documento es la referencia de diseño para cualquier implementación o rediseño de componentes de Nuvora.

## 1.1 Principios fundamentales

1. **Premium:** acabados cuidados, jerarquía visual clara y consistencia.
2. **Playful:** personalidad, calidez y pequeños detalles visuales que hagan agradable la experiencia.
3. **Claridad:** cada elemento debe comunicar su función sin confundir.
4. **Simplicidad:** evitar decoración innecesaria y complejidad visual.
5. **Consistencia:** componentes equivalentes deben compartir criterios de diseño.
6. **Accesibilidad:** los componentes deben ser cómodos para diferentes capacidades y formas de interacción.
7. **Adaptabilidad:** el diseño debe funcionar en diferentes tamaños de pantalla.
8. **Personalización:** respetar los temas y colores de acento configurables por el usuario.

# 2. Criterios generales de componentes

## 2.1 Superficies

Los componentes deben utilizar las superficies definidas en el sistema visual.

- Superficies principales: limpias y diferenciadas del fondo.
- Superficies secundarias: variaciones suaves para agrupar información.
- Superficies elevadas: reservadas para elementos que necesitan destacar.
- Bordes: sutiles y utilizados para delimitar cuando sea necesario.
- Sombras: ligeras, difusas y no utilizadas indiscriminadamente.

No todos los componentes deben tener sombra. La jerarquía debe conseguirse principalmente mediante color, espacio, tipografía y composición.

## 2.2 Redondez

Criterios orientativos:

| Elemento | Radio |
|---|---:|
| Botones principales | 14–16 px |
| Inputs | 12–14 px |
| Tarjetas | 16–20 px |
| Diálogos | 24 px |
| Bottom sheets | 24 px superiores |
| Chips | Forma pill |
| Iconos dentro de contenedores | 10–14 px |

Los radios definitivos deben utilizar los tokens del sistema visual, evitando valores independientes innecesarios.

## 2.3 Espaciado

Los componentes deben utilizar el sistema de spacing existente.

Como referencia:

- 4 px: separación mínima.
- 8 px: separación entre elementos relacionados.
- 12 px: separación compacta.
- 16 px: separación estándar.
- 20–24 px: separación entre bloques.
- 32 px: separación entre secciones importantes.

## 2.4 Tipografía

- Los títulos deben tener jerarquía y personalidad.
- Los textos principales deben priorizar legibilidad.
- Los textos secundarios deben diferenciarse sin perder contraste.
- Los metadatos deben ser compactos.
- Los botones deben utilizar tipografía de peso medio o semibold.
- Evitar utilizar demasiados tamaños o pesos en un mismo componente.

# 3. Botones

Los botones constituyen el principal mecanismo de interacción de Nuvora.

Deben ser visualmente reconocibles, cómodos y consistentes.

## 3.1 Botón principal

**Uso:** acciones prioritarias de cada pantalla.

Ejemplos:
- Crear tarea.
- Guardar cambios.
- Añadir recordatorio.
- Confirmar una acción.

Diseño:

- Fondo: color de acento activo.
- Texto: color de contraste apropiado.
- Tipografía: semibold.
- Altura estándar: 48–52 px.
- Radio: 14–16 px.
- Padding horizontal: 18–24 px.
- Icono opcional, preferiblemente a la izquierda.

Debe existir una jerarquía clara: una acción principal por contexto, salvo que la interacción justifique lo contrario.

## 3.2 Botón secundario

**Uso:** acciones importantes que no son prioritarias.

Diseño:
- Fondo de superficie secundaria o tonal.
- Texto con color de acento.
- Sin sombras pronunciadas.
- Mismas dimensiones generales que el botón principal cuando compartan contexto.

## 3.3 Botón terciario

**Uso:** acciones complementarias.

Diseño:
- Fondo transparente.
- Sin borde por defecto.
- Texto o icono con color de contenido secundario.
- Área táctil adecuada.

## 3.4 Botón destructivo

**Uso:** eliminar, borrar o realizar acciones irreversibles.

Diseño:
- Utilizar el color semántico de error.
- No utilizarlo como color decorativo.
- Mostrar confirmación cuando la acción sea destructiva y lo requiera.
- Mantener diferenciación respecto a los botones normales.

## 3.5 Botones de icono

**Uso:** acciones compactas dentro de tarjetas, barras y encabezados.

Ejemplos:
- Editar.
- Eliminar.
- Fijar.
- Más opciones.
- Volver.
- Buscar.

Diseño:
- Área interactiva mínima de 48 × 48 px cuando el contexto lo permita.
- Icono de aproximadamente 20–22 px.
- Tooltip o etiqueta accesible.
- Estados de interacción visibles.
- Fondo tonal únicamente cuando ayude a distinguir la acción.

## 3.6 Estados

Todos los botones deben contemplar:

- Normal.
- Hover, cuando exista puntero.
- Pressed.
- Focused.
- Disabled.
- Loading.

El estado de carga debe impedir acciones duplicadas y conservar una dimensión estable para evitar saltos en la interfaz.

# 4. Campos de entrada y formularios

## 4.1 Campo de texto

Diseño:
- Superficie diferenciada del fondo.
- Bordes discretos.
- Radio de 12–14 px.
- Altura habitual de 48–56 px.
- Padding horizontal cómodo.
- Etiqueta visible.
- Placeholder con contraste secundario.

No depender exclusivamente del placeholder para indicar qué información debe introducirse.

## 4.2 Campo multilínea

Debe mantener los criterios del campo de texto, pero permitir una altura flexible.

- Altura mínima orientativa: 100 px.
- Texto alineado arriba.
- Redimensionamiento controlado.
- Sin alturas excesivas por defecto.

## 4.3 Campos numéricos y de fecha

Deben utilizar controles adecuados al tipo de información.

Los selectores de fecha y hora deben mantener el lenguaje visual de Nuvora y evitar controles improvisados diferentes entre pantallas.

## 4.4 Selectores y desplegables

- Superficie y borde coherentes con los inputs.
- Indicador de apertura reconocible.
- Opciones con altura cómoda.
- Selección claramente identificable.
- Estados de foco y deshabilitado.

## 4.5 Estados de formulario

Cada campo debe contemplar:

- Normal.
- Focused.
- Filled.
- Error.
- Disabled.
- Read-only, cuando corresponda.

Los mensajes de error deben ser concretos y aparecer próximos al campo afectado.

# 5. Chips, etiquetas y badges

Estos componentes permiten representar categorías, estados, prioridades y selecciones.

Es importante distinguir entre elementos informativos y elementos interactivos.

## 5.1 Badges informativos

**Uso:**
- Prioridad.
- Estado.
- Categoría.
- Tipo de recordatorio.
- Información contextual.

Diseño:
- Tamaño compacto.
- Forma pill o radio elevado.
- Fondo tonal.
- Texto legible.
- Icono opcional.

Los colores semánticos deben conservar su significado.

## 5.2 Chips interactivos

**Uso:**
- Filtros.
- Selección de categorías.
- Periodos.
- Opciones de configuración.

Estados:
- Unselected.
- Selected.
- Hover.
- Focused.
- Disabled.

La selección debe diferenciarse mediante más de una señal visual cuando sea necesario, por ejemplo fondo, borde e icono.

## 5.3 Reglas

No utilizar el mismo estilo indiscriminadamente para badges y chips.

Un badge informa; un chip permite interactuar.

# 6. Tarjetas

Las tarjetas son una pieza fundamental de la interfaz de Nuvora.

Deben compartir un lenguaje visual, pero no convertirse en un único componente universal que obligue a que todos los contenidos tengan la misma estructura.

## 6.1 Tarjetas de tareas

Deben priorizar:

1. Nombre de la tarea.
2. Estado.
3. Fecha o información temporal.
4. Categoría.
5. Prioridad, cuando corresponda.
6. Acciones disponibles.

Diseño:
- Superficie limpia.
- Radio de 16–18 px.
- Padding orientativo de 14–16 px.
- Jerarquía clara entre título y metadatos.
- Acciones secundarias discretas.
- Estado completado reconocible sin ocultar el contenido.

Las tareas prioritarias pueden utilizar un pequeño acento visual, evitando fondos intensos en toda la tarjeta.

## 6.2 Tarjetas de notas

Deben transmitir una experiencia algo más editorial y flexible.

Diseño:
- Mayor protagonismo del texto.
- Título claramente visible.
- Vista previa del contenido cuando corresponda.
- Indicador de nota fijada.
- Metadatos discretos.
- Variantes para notas normales y fijadas.

Las notas fijadas pueden tener una diferenciación tonal sutil, no un diseño completamente distinto.

## 6.3 Tarjetas de recordatorios

Deben priorizar la información temporal.

Diseño:
- Título.
- Fecha y hora.
- Tipo de recordatorio.
- Estado.
- Relación con la tarea o nota, cuando exista.
- Acciones secundarias.

La proximidad temporal puede destacarse mediante indicadores semánticos.

## 6.4 Tarjetas de dashboard

Son tarjetas de resumen y deben tener un tratamiento algo más expresivo.

Ejemplos:
- Progreso diario.
- Tareas pendientes.
- Recordatorios próximos.
- Resumen de productividad.

Deben ofrecer información rápida sin obligar al usuario a leer demasiado.

## 6.5 Reglas comunes

- Mantener coherencia en radios y padding.
- Evitar sombras fuertes.
- No sobrecargar de metadatos.
- No utilizar colores de fondo saturados indiscriminadamente.
- Mantener áreas de interacción claramente diferenciadas.
- Adaptar la densidad al contexto.

# 7. Indicadores de progreso y métricas

## 7.1 Indicador circular

Uso:
- Progreso diario.
- Objetivos.
- Porcentajes de finalización.

Diseño:
- Anillo limpio.
- Grosor equilibrado.
- Valor central legible.
- Animación breve y suave.
- Color de progreso de acento.

## 7.2 Indicador lineal

Uso:
- Avance de objetivos.
- Progreso de actividades.
- Resúmenes compactos.

Diseño:
- Altura orientativa de 6–8 px.
- Fondo tonal.
- Extremo redondeado.
- Animación discreta.

## 7.3 Métricas

Las métricas deben utilizar:

- Valor destacado.
- Etiqueta explicativa.
- Icono opcional.
- Variación temporal cuando tenga sentido.

No utilizar gráficos o indicadores para información que se pueda comunicar mejor con texto.

Los cálculos y reglas de negocio deben permanecer en sus respectivas capas; el componente visual solo debe representar los datos recibidos.

# 8. Estados de interfaz

## 8.1 Estado vacío

Debe explicar:

- Qué falta.
- Por qué esa sección está vacía, cuando sea útil.
- Qué acción puede realizar el usuario.

Diseño:
- Icono o ilustración sencilla.
- Título claro.
- Descripción breve.
- Acción principal opcional.

Evitar ilustraciones excesivas y grandes espacios vacíos sin propósito.

## 8.2 Estado de carga

- Indicador discreto.
- Mensaje contextual cuando aporte información.
- Evitar saltos de layout.
- Respetar reduced motion.

## 8.3 Estado de error

- Icono semántico.
- Título breve.
- Descripción comprensible.
- Acción de recuperación cuando exista.

Los errores no deben limitarse a mostrar un mensaje genérico.

## 8.4 Estado de éxito

Debe comunicar que la acción se ha completado sin interrumpir innecesariamente el flujo.

# 9. Feedback y notificaciones

## 9.1 Snackbar

Uso:
- Confirmaciones.
- Avisos.
- Errores recuperables.
- Acciones completadas.

Diseño:
- Superficie elevada.
- Radio de 12–16 px.
- Texto breve.
- Icono opcional.
- Acción contextual opcional.

Variantes:
- Success.
- Info.
- Warning.
- Error.

El color debe seguir el sistema semántico.

## 9.2 Diálogos

Diseño:
- Superficie diferenciada.
- Radio aproximado de 24 px.
- Título claro.
- Descripción breve.
- Acciones bien diferenciadas.

Los diálogos destructivos deben priorizar la claridad y evitar que el usuario confirme accidentalmente.

## 9.3 Bottom sheets

Diseño:
- Superficie elevada.
- Esquinas superiores redondeadas.
- Indicador de arrastre cuando corresponda.
- Padding interior consistente.
- Contenido desplazable si es necesario.
- Acciones accesibles.

Deben adaptarse al espacio disponible sin cubrir innecesariamente la pantalla.

# 10. Navegación

## 10.1 Barra inferior

La navegación inferior debe mantener una apariencia moderna y ligera.

Criterios:
- Fondo limpio.
- Iconos consistentes.
- Estado activo claramente visible.
- Etiqueta del elemento activo.
- Transiciones breves.
- Áreas táctiles suficientes.

No destacar todos los destinos con fondos o colores diferentes.

## 10.2 Navegación lateral

En espacios de pantalla amplios debe utilizarse una navegación lateral cuando resulte más apropiada.

Debe mantener los mismos criterios de iconografía, selección y jerarquía que la navegación inferior.

## 10.3 Navegación responsive

La transición entre barra inferior y navegación lateral debe depender del espacio disponible y del contexto de la interfaz, no de una decisión arbitraria por dispositivo.

# 11. Calendario

El calendario requiere componentes específicos.

## 11.1 Celdas de fecha

Deben diferenciar claramente:

- Día normal.
- Día actual.
- Día seleccionado.
- Día con actividad.
- Día fuera del periodo visible.

La selección debe ser clara sin convertir toda la cuadrícula en una superficie de colores intensos.

## 11.2 Indicadores de actividad

Los indicadores de tareas y recordatorios deben ser pequeños y consistentes.

No utilizar demasiados puntos, colores o etiquetas en una misma celda.

## 11.3 Resumen diario

Debe presentar tareas y recordatorios de forma ordenada, manteniendo las diferencias entre ambos tipos de contenido.

# 12. Gráficos e insights

Los gráficos deben mantener una estética minimalista y legible.

Criterios:
- Colores coherentes con el tema.
- Ejes discretos.
- Etiquetas legibles.
- Contraste suficiente.
- Animaciones moderadas.
- Información adicional accesible sin depender exclusivamente del color.

Las tarjetas de métricas y gráficos deben compartir criterios de superficie, tipografía y espaciado.

# 13. Filtros y ordenación

Los filtros deben utilizar una estructura visual compartida.

Elementos habituales:
- Título.
- Opciones de filtrado.
- Selecciones actuales.
- Restablecer.
- Aplicar o cerrar, cuando corresponda.

Las reglas de filtrado de tareas, notas y recordatorios deben permanecer independientes.

Compartir el patrón visual no significa compartir la lógica de negocio.

# 14. Componentes de onboarding

El onboarding debe resultar acogedor, moderno y sencillo.

Criterios:
- Mensajes breves.
- Una idea principal por paso.
- Indicador de progreso.
- Selecciones visualmente claras.
- Acciones principales destacadas.
- Adaptación a pantallas pequeñas.

Debe mantener la identidad Premium Playful sin convertirse en una experiencia infantil.

# 15. Responsive

Todos los componentes deben adaptarse a los breakpoints establecidos en `NUVORA_VISUAL_LANGUAGE.md`.

## 15.1 Móvil compacto

- Priorizar contenido.
- Reducir elementos secundarios.
- Evitar desbordamientos.
- Mantener áreas táctiles adecuadas.
- Permitir que los textos largos se distribuyan correctamente.

## 15.2 Móvil estándar

- Utilizar las dimensiones habituales.
- Mantener padding cómodo.
- Evitar espacios innecesarios.

## 15.3 Tablet

- Aprovechar el ancho adicional.
- Ajustar la composición.
- Utilizar columnas cuando aporten claridad.
- Evitar componentes excesivamente estirados.

## 15.4 Pantallas amplias

- Establecer anchos máximos para formularios y contenidos cuando sea apropiado.
- Utilizar navegación lateral cuando corresponda.
- Distribuir el contenido sin generar grandes espacios vacíos.
- Mantener una jerarquía visual consistente.

Los componentes no deben depender de dimensiones rígidas que provoquen problemas en pantallas distintas.

# 16. Accesibilidad e interacción

Todos los componentes deben contemplar:

- Contraste adecuado.
- Semántica correcta.
- Etiquetas accesibles.
- Foco visible.
- Navegación por teclado cuando corresponda.
- Áreas táctiles adecuadas.
- Compatibilidad con escalado de texto.
- Estados no comunicados exclusivamente mediante color.
- Respeto a las preferencias de movimiento reducido.

Los efectos visuales nunca deben impedir la comprensión o utilización del componente.

# 17. Temas y personalización

Los componentes deben integrarse con el sistema de temas de Nuvora.

Deben contemplar:

- Tema claro.
- Tema oscuro.
- Color de acento configurable.
- Colores semánticos.
- Superficies y contenidos adaptados.

No se deben introducir colores hexadecimales directamente en componentes cuando exista un token equivalente.

El color de acento personalizado del usuario debe respetarse.

Los colores semánticos de error, advertencia y éxito no deben confundirse con el color de acento.

# 18. Arquitectura e implementación Flutter

Este documento define el resultado visual esperado, pero no autoriza a introducir abstracciones innecesarias.

Reglas:

1. Reutilizar componentes existentes cuando cumplan los criterios.
2. Modificar componentes compartidos antes de duplicar soluciones.
3. Mantener las particularidades funcionales de tareas, notas y recordatorios.
4. Crear componentes genéricos solo cuando exista una reutilización real.
5. Utilizar los tokens de `core/theme`.
6. Evitar valores visuales duplicados.
7. Mantener la lógica de negocio fuera de los componentes puramente visuales.
8. Preservar navegación, persistencia, accesibilidad y comportamiento existente.
9. No eliminar componentes sin revisar sus usos.
10. No realizar cambios funcionales que no sean necesarios para el rediseño.

# 19. Validación

Cada componente modificado debe validarse en:

- Tema claro.
- Tema oscuro.
- Diferentes tamaños de pantalla.
- Estados principales.
- Contenido largo.
- Escalado de texto.
- Interacción táctil.
- Interacción con teclado o puntero cuando corresponda.

La validación debe incluir:

- Tests pertinentes.
- `flutter analyze --no-pub`.
- Revisión de regresiones.
- Capturas reales para inspección visual cuando sea posible.

Una implementación que compila no implica automáticamente que el resultado visual sea correcto.

# 20. Evolución de la biblioteca

La biblioteca es un documento vivo.

Cuando se incorpore un nuevo componente o se modifique significativamente uno existente:

1. Definir su propósito.
2. Identificar sus variantes.
3. Establecer sus estados.
4. Definir sus criterios visuales.
5. Revisar su comportamiento responsive.
6. Actualizar este documento.
7. Validar su coherencia con el lenguaje visual general.

No introducir variantes sin una necesidad real.

---

**Principio final de diseño**

Nuvora debe sentirse como una herramienta premium que hace que organizar la vida resulte sencillo y agradable.

Cada componente debe contribuir a esa experiencia. Ningún elemento debe existir únicamente por decoración, y ninguna decisión visual debe perjudicar la claridad, la accesibilidad o la funcionalidad.