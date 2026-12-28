# NUVORA — Visual Language & Design System

**Versión:** 1.1  
**Estado:** Documento maestro de identidad visual y experiencia de usuario  
**Producto:** Nuvora  
**Framework:** Flutter  
**Lenguaje:** Dart  
**Plataforma principal:** Android  
**Plataformas contempladas:** Android, iOS y pantallas de mayor tamaño compatibles con Flutter.

---

# 1. Identidad y filosofía visual

## 1.1. Visión

Nuvora es una aplicación de productividad personal que ayuda a las personas a organizar sus tareas, notas, recordatorios y objetivos cotidianos de una manera sencilla, agradable y motivadora.

Su interfaz debe transmitir que organizar la vida personal no tiene por qué ser una actividad aburrida, complicada o visualmente monótona.

La experiencia debe combinar:

- Claridad y sencillez.
- Personalidad visual.
- Sensación de progreso.
- Cercanía.
- Modernidad.
- Confianza.
- Motivación equilibrada.

Nuvora debe sentirse como un producto cuidado, agradable y reconocible.

## 1.2. Concepto visual

La identidad se define como:

**Premium Playful Productivity.**

Este concepto combina tres características:

**Premium**
- Interfaz cuidada.
- Buena jerarquía visual.
- Tipografía elegante y legible.
- Espaciado equilibrado.
- Superficies bien diferenciadas.
- Acabados consistentes.

**Playful**
- Colores vivos utilizados con criterio.
- Iconografía expresiva.
- Indicadores visuales atractivos.
- Microinteracciones agradables.
- Elementos que transmiten progreso y satisfacción.

**Productivity**
- Información fácil de interpretar.
- Acciones accesibles.
- Jerarquía funcional.
- Poca fricción.
- Contenido organizado.

Ninguna de estas características debe imponerse sobre las demás.

## 1.3. Referencias conceptuales

Se pueden tomar como inspiración determinados principios de:

- Duolingo: motivación, personalidad y uso expresivo del color.
- Notion: claridad, organización y jerarquía.
- Todoist: productividad y simplicidad funcional.
- Headspace: cercanía, tranquilidad y experiencia visual agradable.

Estas referencias son inspiración conceptual. Nuvora debe desarrollar una identidad propia y no reproducir sus interfaces, ilustraciones ni elementos distintivos.

---

# 2. Personalidad de marca y dirección artística

## 2.1. Personalidad

Nuvora debe ser:

- Cercana.
- Optimista.
- Moderna.
- Inteligente.
- Clara.
- Dinámica.
- Confiable.
- Motivadora.

No debe ser:

- Infantil.
- Excesivamente corporativa.
- Fría.
- Recargada.
- Estridente.
- Monótona.
- Visualmente genérica.

## 2.2. Dirección artística

La interfaz debe combinar fondos neutros con elementos cromáticos expresivos.

Se priorizarán:

- Fondos limpios.
- Superficies diferenciadas.
- Acentos cromáticos.
- Tarjetas con personalidad.
- Iconos expresivos.
- Indicadores visuales.
- Contrastes bien controlados.
- Composiciones con variedad.

No todas las pantallas deben utilizar la misma estructura de tarjetas.

Cada sección debe mantener una identidad reconocible dentro del lenguaje visual general.

## 2.3. Equilibrio visual

La interfaz debe evitar tanto la monotonía como la saturación.

Reglas:

1. Los colores de acento deben tener una función.
2. Los elementos principales deben destacar sin competir entre sí.
3. Los fondos no deben dominar visualmente.
4. Los espacios vacíos deben utilizarse intencionadamente.
5. Las tarjetas deben tener una jerarquía clara.
6. No se deben añadir elementos decorativos sin aportar valor.

---

# 3. Sistema cromático

## 3.1. Paleta principal

La paleta inicial de Nuvora se construye alrededor de cinco colores.

| Color | Valor | Función |
|---|---|---|
| Verde | `#286B55` | Identidad, acciones principales y progreso |
| Azul | `#3979D8` | Información, planificación y elementos secundarios |
| Amarillo | `#F4B942` | Atención, destacados y objetivos |
| Coral | `#E98261` | Acentos cálidos y elementos expresivos |
| Fondo | `#F5F7F4` | Superficie general clara |

Estos valores son referencias iniciales. Deben integrarse en el sistema de temas y comprobarse en contexto real.

## 3.2. Función semántica

Los colores deben mantener un significado coherente.

- Verde: éxito, progreso y acciones positivas.
- Azul: información, planificación y navegación secundaria.
- Amarillo: atención, objetivos y destacados.
- Coral: acentos, elementos importantes y avisos no críticos.
- Rojo: errores y acciones destructivas.
- Gris: información secundaria, divisores y estados neutros.

No se debe utilizar un color únicamente porque resulte atractivo.

## 3.3. Colores semánticos

El sistema debe contemplar tokens para:

- Primary.
- Secondary.
- Tertiary.
- Success.
- Warning.
- Error.
- Information.
- Background.
- Surface.
- Surface variant.
- Outline.
- Text primary.
- Text secondary.
- Disabled.
- Scrim.

Los colores semánticos deben ser independientes de la sección que los utilice.

## 3.4. Reglas de utilización

- Los fondos deben mantener una apariencia limpia.
- Las superficies deben diferenciarse del fondo.
- El color primario debe reservarse para acciones y elementos relevantes.
- Los acentos deben utilizarse con moderación.
- Los estados semánticos no deben confundirse con los colores decorativos.
- El texto debe conservar contraste suficiente.
- No se debe transmitir información exclusivamente mediante el color.

## 3.5. Modo oscuro

El modo oscuro debe tener una identidad propia.

No consiste en invertir los colores del modo claro.

Debe contemplar:

- Fondos oscuros con matices neutros.
- Superficies diferenciadas mediante luminosidad.
- Colores de acento adaptados.
- Texto con contraste adecuado.
- Sombras reducidas o sustituidas por bordes y diferencias tonales.
- Estados semánticos legibles.

La paleta oscura debe mantener la personalidad cromática de Nuvora.

## 3.6. Acento personalizado

Si el sistema permite elegir un color de acento, este debe integrarse correctamente.

No debe alterar arbitrariamente:

- Los colores de error.
- Los colores de éxito.
- Los avisos.
- La legibilidad.
- La identidad de las secciones.

El acento personalizado debe aplicarse mediante tokens y no mediante sustituciones indiscriminadas.

---

# 4. Tipografía

## 4.1. Principios

La tipografía debe transmitir modernidad, claridad y cercanía.

Debe ser legible en pantallas pequeñas y mantener una jerarquía evidente.

No se incorporará una dependencia tipográfica nueva sin una justificación clara.

## 4.2. Escala tipográfica orientativa

| Nivel | Tamaño |
|---|---:|
| Display | 32–36 |
| Título principal | 28–30 |
| Título de sección | 21–24 |
| Título de tarjeta | 17–20 |
| Texto principal | 15–16 |
| Texto secundario | 13–14 |
| Etiquetas | 11–12 |

Los tamaños se expresan en píxeles lógicos.

## 4.3. Pesos

Se utilizarán de forma consistente:

- Regular.
- Medium.
- Semibold.
- Bold.

Los pesos fuertes deben reservarse para títulos, cifras importantes y acciones principales.

## 4.4. Reglas

- Evitar demasiados tamaños diferentes.
- Evitar bloques largos de texto en tamaños pequeños.
- No utilizar mayúsculas de forma indiscriminada.
- Mantener alturas de línea cómodas.
- No utilizar el peso tipográfico como único recurso de jerarquía.
- Respetar la escala de texto del sistema operativo.

## 4.5. Adaptación

La tipografía debe admitir:

- Español.
- Inglés.
- Textos largos.
- Fechas y números localizados.
- Ampliación de texto.
- Variaciones de contenido.

Los textos no deben quedar cortados por asumir una longitud fija.

---

# 5. Sistema de tokens

## 5.1. Objetivo

Todos los componentes deben utilizar valores compartidos.

No se deben definir colores, dimensiones, radios o animaciones arbitrariamente dentro de cada pantalla.

## 5.2. Categorías de tokens

El sistema debe contemplar:

| Categoría | Contenido |
|---|---|
| Color | Paleta y colores semánticos |
| Typography | Tamaños, pesos y alturas |
| Spacing | Separaciones y márgenes |
| Radius | Redondeos |
| Elevation | Sombras y profundidad |
| Border | Grosor y colores |
| Size | Dimensiones de componentes |
| Opacity | Estados y elementos secundarios |
| Motion | Duraciones y curvas |
| Breakpoints | Adaptación responsive |

## 5.3. Espaciado

La escala base debe utilizar múltiplos de cuatro.

| Token | Valor |
|---|---:|
| 1 | 4 |
| 2 | 8 |
| 3 | 12 |
| 4 | 16 |
| 5 | 24 |
| 6 | 32 |
| 7 | 40 |
| 8 | 48 |

Valores en píxeles lógicos.

Se podrán utilizar valores intermedios cuando exista una razón de diseño.

## 5.4. Radios

Valores orientativos:

| Elemento | Radio |
|---|---:|
| Tarjetas principales | 24 |
| Tarjetas secundarias | 18 |
| Botones | 14–18 |
| Campos | 14 |
| Diálogos | 24 |
| Elementos pequeños | 8–12 |

Los radios deben formar una familia coherente.

## 5.5. Elevación

Definir niveles de profundidad:

- Nivel 0: fondo.
- Nivel 1: superficie.
- Nivel 2: tarjeta elevada.
- Nivel 3: diálogo, menú o elemento flotante.

Las sombras deben ser suaves y discretas.

No se deben utilizar sombras intensas para todos los componentes.

## 5.6. Dimensiones

Definir tamaños compartidos para:

- Alturas de botones.
- Alturas de campos.
- Iconos.
- Controles táctiles.
- Avatares e indicadores.
- Anchos máximos.
- Dimensiones de diálogos.

Las dimensiones deben poder adaptarse al espacio disponible.

---

# 6. Espaciado y composición

## 6.1. Principios

La composición debe favorecer la lectura y la comprensión.

Los espacios deben ayudar a distinguir grupos de información.

## 6.2. Reglas

- Mantener márgenes laterales coherentes.
- Separar visualmente secciones.
- Agrupar elementos relacionados.
- Evitar elementos demasiado juntos.
- Evitar espacios vacíos accidentales.
- No forzar todas las tarjetas a tener la misma altura.
- Priorizar la alineación.
- Mantener una jerarquía clara.

## 6.3. Densidad visual

Cada pantalla debe encontrar un equilibrio entre información y espacio.

Una pantalla no debe parecer vacía por utilizar demasiados márgenes ni saturada por intentar mostrar toda la información simultáneamente.

La densidad puede variar según la sección.

Por ejemplo:

- Home: composición visual y motivadora.
- Tasks: mayor densidad funcional.
- Notes: protagonismo del contenido.
- Calendar: organización temporal.
- Insights: visualización de datos.
- Settings: estructura clara y ordenada.

---

# 7. Layouts y rejillas

## 7.1. Principios

Los layouts deben adaptarse al espacio disponible.

No se debe construir una pantalla asumiendo que siempre existirá una anchura o altura determinada.

## 7.2. Composición

Se deben definir reglas para:

- Columnas.
- Filas.
- Rejillas.
- Alineación.
- Distribución de tarjetas.
- Anchos máximos.
- Márgenes.
- Separaciones.
- Contenido desplazable.

## 7.3. Ancho de contenido

En pantallas grandes, el contenido no debe expandirse indefinidamente.

Debe existir un ancho máximo adecuado para cada tipo de pantalla.

Los formularios, textos y listas deben conservar una anchura que facilite su lectura.

## 7.4. Variación de composición

Las secciones pueden utilizar diferentes estructuras.

No se debe convertir todo el producto en una colección de tarjetas con idéntica apariencia.

La coherencia debe proceder de los tokens, la tipografía, el color y las reglas compartidas.

---

# 8. Tarjetas y superficies

## 8.1. Filosofía

Las tarjetas son elementos importantes de Nuvora, pero no deben dominar todas las composiciones.

Cada tarjeta debe tener una finalidad clara.

## 8.2. Tipos

Se contemplan:

- Tarjetas de resumen.
- Tarjetas de progreso.
- Tarjetas de tarea.
- Tarjetas de nota.
- Tarjetas de recordatorio.
- Tarjetas de estadísticas.
- Tarjetas de acceso rápido.
- Tarjetas informativas.

## 8.3. Apariencia

Deben utilizar:

- Radios coherentes.
- Fondos diferenciados.
- Espaciado interior adecuado.
- Jerarquía tipográfica.
- Iconografía contextual.
- Bordes o sombras discretos.

## 8.4. Reglas

- No todas las tarjetas deben tener el mismo color.
- No todas necesitan sombra.
- No todas necesitan borde.
- Los elementos importantes deben destacar.
- La información secundaria debe permanecer accesible.
- Las acciones deben ser fáciles de identificar.

---

# 9. Botones y acciones

## 9.1. Jerarquía

Se contemplan:

**Primary**
Acción principal de una pantalla o flujo.

**Secondary**
Acción complementaria.

**Tertiary**
Acción de menor relevancia.

**Destructive**
Acciones que eliminan o modifican información de forma irreversible.

**Icon button**
Acciones representadas mediante iconos.

## 9.2. Accesos rápidos

Los accesos rápidos deben ser expresivos y fáciles de reconocer.

No deben parecer botones genéricos repetidos.

Pueden utilizar:

- Iconos.
- Acentos de color.
- Fondos diferenciados.
- Etiquetas breves.
- Formas coherentes con la identidad.

## 9.3. Estados

Cada botón debe contemplar:

- Normal.
- Hover.
- Focus.
- Pressed.
- Disabled.
- Loading.
- Selected, cuando corresponda.

## 9.4. Comportamiento

- Evitar dobles envíos.
- Mostrar estados de carga cuando proceda.
- Mantener una zona táctil adecuada.
- No ocultar acciones importantes.
- Solicitar confirmación en acciones destructivas cuando corresponda.

---

# 10. Iconografía

## 10.1. Estilo

La iconografía debe ser moderna, reconocible y consistente.

Debe transmitir personalidad sin resultar infantil.

## 10.2. Reglas

- Mantener una familia visual coherente.
- Evitar mezclar estilos incompatibles.
- Utilizar iconos expresivos con moderación.
- Evitar iconos ambiguos.
- Acompañar con texto las acciones que puedan resultar poco evidentes.

## 10.3. Tamaños orientativos

- Pequeño: 16.
- Normal: 20.
- Principal: 24.
- Destacado: 28–32.

## 10.4. Semántica

Los iconos deben mantener el mismo significado en toda la aplicación.

Por ejemplo, el icono de edición no debe representar acciones distintas según la pantalla.

---

# 11. Indicadores y gráficos

## 11.1. Indicadores

Los indicadores deben facilitar la comprensión del estado de una actividad.

Se contemplan:

- Progreso circular.
- Barras de progreso.
- Contadores.
- Indicadores de prioridad.
- Estados de tareas.
- Resúmenes numéricos.
- Indicadores temporales.

## 11.2. Gráficos

La sección Insights debe utilizar un lenguaje visual coherente.

Se contemplan:

- Gráficos de barras.
- Gráficos de líneas.
- Gráficos circulares.
- Distribuciones por categorías.
- Comparativas temporales.

## 11.3. Reglas

- Los gráficos deben ser legibles.
- Las leyendas deben ser claras.
- Las cifras importantes deben destacar.
- No utilizar demasiados colores.
- No utilizar efectos tridimensionales innecesarios.
- No distorsionar escalas.
- No ocultar información importante.
- No transmitir información exclusivamente mediante colores.

## 11.4. Estados sin información

Cuando no existan datos suficientes, debe mostrarse un estado vacío explicativo.

No se deben mostrar gráficos engañosos o valores inventados.

---

# 12. Formularios y campos de entrada

## 12.1. Filosofía

Los formularios deben ser sencillos, claros y rápidos de completar.

## 12.2. Componentes

Se contemplan:

- Campos de texto.
- Campos multilínea.
- Selectores.
- Casillas.
- Opciones.
- Selectores de fecha.
- Selectores de hora.
- Controles de prioridad.
- Controles de repetición.

## 12.3. Estados

- Normal.
- Focus.
- Filled.
- Error.
- Disabled.
- Read-only.
- Loading, cuando proceda.

## 12.4. Validación

- Mostrar errores cerca del campo correspondiente.
- Explicar cómo corregirlos.
- No utilizar únicamente el color.
- Evitar mensajes técnicos.
- Mantener el contenido introducido cuando sea posible.
- Evitar validaciones innecesariamente agresivas.

## 12.5. Teclado

Los campos deben solicitar el teclado adecuado a su contenido.

Se debe contemplar:

- Navegación entre campos.
- Acción de siguiente o finalizar.
- Desplazamiento automático cuando el teclado cubra contenido.
- Conservación del foco de forma lógica.

---

# 13. Estados de interfaz

Todos los componentes y pantallas deben contemplar los estados que correspondan a su funcionalidad.

## 13.1. Estados generales

- Initial.
- Loading.
- Loaded.
- Empty.
- Error.
- Disabled.
- Selected.
- Focused.
- Updating.
- Completed.

## 13.2. Estados de dominio

Los elementos deben representar correctamente sus estados funcionales.

Ejemplos:

**Tareas**
- Pendiente.
- Completada.
- Vencida.
- Prioritaria.

**Notas**
- Normal.
- Fijada.
- Archivada.

**Recordatorios**
- Pendiente.
- Próximo.
- Vencido.
- Completado o gestionado, cuando corresponda al modelo.

## 13.3. Coherencia

Un mismo estado debe tener una representación visual coherente en todas las pantallas.

No se deben inventar estados visuales que contradigan el modelo de datos.

---

# 14. Animaciones y microinteracciones

## 14.1. Filosofía

Las animaciones deben mejorar la experiencia y aportar sensación de fluidez.

No deben convertirse en un obstáculo para utilizar la aplicación.

## 14.2. Duraciones orientativas

| Tipo | Duración |
|---|---:|
| Feedback rápido | 100–150 ms |
| Microinteracción | 150–200 ms |
| Transición de componente | 200–300 ms |
| Transición de pantalla | 250–350 ms |

## 14.3. Aplicaciones

- Pulsación de botones.
- Completar tareas.
- Cambiar de sección.
- Mostrar u ocultar contenido.
- Actualizar indicadores.
- Expandir tarjetas.
- Transiciones de estado.

## 14.4. Reglas

- Evitar animaciones decorativas constantes.
- Evitar movimientos bruscos.
- Mantener transiciones naturales.
- No retrasar acciones por animaciones.
- Evitar animar grandes cantidades de elementos simultáneamente.

## 14.5. Movimiento reducido

Debe respetarse la preferencia de movimiento reducido cuando esté disponible.

Las animaciones deben poder reducirse o sustituirse por transiciones sencillas.

---

# 15. Feedback y comunicación

## 15.1. Objetivo

Nuvora debe comunicar claramente el resultado de las acciones del usuario.

## 15.2. Tipos de feedback

- Éxito.
- Error.
- Advertencia.
- Información.
- Confirmación.
- Progreso.
- Estado de espera.

## 15.3. Presentación

Se podrán utilizar:

- Snackbars.
- Mensajes contextuales.
- Diálogos.
- Indicadores de carga.
- Cambios visuales en componentes.
- Respuesta háptica cuando tenga sentido.

## 15.4. Reglas

- El feedback debe ser claro y breve.
- No debe interrumpir innecesariamente.
- Los errores deben explicar qué ha sucedido.
- Las acciones destructivas deben ser inequívocas.
- Los mensajes de éxito no deben aparecer repetidamente sin necesidad.
- No se debe comunicar una operación como completada antes de que realmente lo esté.

---

# 16. Navegación

## 16.1. Navegación principal

La navegación debe ser sencilla y reconocible.

En móvil se priorizará la navegación inferior existente, manteniendo las secciones principales y una organización secundaria cuando sea necesaria.

## 16.2. Navegación secundaria

Las secciones con contenido complejo pueden utilizar:

- Pestañas.
- Filtros.
- Menús.
- Navegación contextual.
- Acciones secundarias.

## 16.3. Estados

Los elementos de navegación deben contemplar:

- Normal.
- Selected.
- Focus.
- Pressed.
- Disabled.

## 16.4. Reglas

- La sección activa debe identificarse claramente.
- Los iconos deben ser reconocibles.
- Las etiquetas deben aparecer cuando aporten claridad.
- La navegación no debe competir con el contenido.
- El área inferior debe respetar safe areas.
- No debe tapar elementos desplazables ni acciones.

---

# 17. Responsive y adaptación multidispositivo

## 17.1. Principio fundamental

Nuvora debe adaptar su interfaz al espacio disponible, no simplemente al nombre del dispositivo.

No se debe asumir que una determinada pantalla siempre corresponde a un teléfono, una tableta o un ordenador.

La composición debe responder a las dimensiones reales disponibles.

## 17.2. Rangos orientativos

| Anchura disponible | Clasificación |
|---|---|
| Menos de 360 dp | Compacto |
| 360–599 dp | Móvil |
| 600–839 dp | Intermedio / tableta compacta |
| 840–1199 dp | Tableta amplia |
| 1200 dp o más | Escritorio |

Estos rangos son puntos de partida, no restricciones absolutas.

Deben contrastarse con la infraestructura responsive existente y ajustarse según el comportamiento real de cada pantalla.

## 17.3. Móvil

Prioridades:

- Una columna principal.
- Navegación táctil.
- Acciones accesibles.
- Contenido claramente jerarquizado.
- Tarjetas adaptadas a la anchura.
- Formularios verticales.
- Scroll natural.
- Respeto de safe areas.

No se debe reducir todo indiscriminadamente para conseguir que quepa.

## 17.4. Tableta

Prioridades:

- Aprovechar la anchura adicional.
- Permitir dos columnas cuando resulte útil.
- Distribuir tarjetas.
- Evitar grandes espacios vacíos.
- Adaptar navegación.
- Mantener anchos de lectura adecuados.

No se debe limitar la interfaz a estirar la composición móvil.

## 17.5. Escritorio

Prioridades:

- Distribuciones de varias columnas cuando tengan sentido.
- Navegación lateral cuando corresponda.
- Contenido con ancho máximo.
- Aprovechamiento del espacio horizontal.
- Interacción mediante ratón y teclado.
- Formularios y diálogos con anchuras controladas.

La interfaz debe conservar la identidad de Nuvora y no parecer una versión móvil ampliada.

## 17.6. Orientación

Debe contemplarse:

- Vertical.
- Horizontal.

Los componentes deben reorganizarse cuando sea necesario.

No se debe depender de una altura fija de pantalla.

## 17.7. Ventanas redimensionables

En plataformas que lo permitan:

- La interfaz debe adaptarse al cambiar la anchura.
- Los elementos deben reorganizarse sin saltos visuales innecesarios.
- Deben evitarse desbordamientos.
- Debe mantenerse una composición legible en ventanas pequeñas.

## 17.8. Anchos máximos

Los bloques de contenido deben disponer de límites razonables.

No se deben extender textos, formularios o tarjetas a toda la anchura de un monitor grande cuando perjudique la lectura.

## 17.9. Formularios responsive

- En móvil: preferentemente una columna.
- En tabletas: distribución adaptable.
- En escritorio: varias columnas cuando exista relación lógica entre campos.

Los campos relacionados deben permanecer visualmente agrupados.

## 17.10. Diálogos y ventanas

- En móvil: utilizar el espacio disponible sin invadir zonas del sistema.
- En tableta: diálogos centrados y de anchura controlada.
- En escritorio: anchuras máximas adecuadas.
- Los diálogos largos deben poder desplazarse.
- Los botones principales deben permanecer accesibles.

## 17.11. Teclado virtual

Debe comprobarse que:

- Los campos enfocados permanecen visibles.
- El teclado no tapa botones importantes.
- El scroll permite acceder al contenido.
- Los formularios no quedan bloqueados.
- El cierre del teclado no provoca saltos inesperados.

## 17.12. Safe areas y sistema operativo

Se deben respetar:

- Barra de estado.
- Barra de navegación.
- Notch y cámaras.
- Bordes de pantalla.
- Teclado virtual.
- Áreas reservadas por el sistema.

## 17.13. Adaptación de componentes

Cada componente debe diseñarse responsive desde su implementación inicial.

No se debe dejar la adaptación para una fase final.

La adaptación puede modificar:

- Distribución.
- Orden.
- Visibilidad secundaria.
- Dimensiones.
- Número de columnas.
- Alineación.
- Navegación.
- Densidad de información.

No debe eliminar funcionalidades importantes.

## 17.14. Pruebas responsive

Como mínimo, comprobar:

- Pantalla compacta.
- Móvil estándar.
- Móvil grande.
- Tableta.
- Pantalla amplia.
- Orientación horizontal.
- Ventana redimensionada cuando corresponda.
- Texto ampliado.

---

# 18. Interacción táctil, ratón y teclado

## 18.1. Táctil

- Objetivos táctiles cómodos.
- Separación entre acciones.
- Gestos previsibles.
- Evitar acciones que dependan exclusivamente de gestos ocultos.

## 18.2. Ratón

Cuando la plataforma lo permita:

- Estados hover.
- Cursor apropiado.
- Áreas clicables claras.
- Acciones contextuales coherentes.

## 18.3. Teclado

- Orden de foco lógico.
- Indicador de foco visible.
- Navegación mediante teclado.
- Atajos únicamente cuando aporten valor.
- Acciones principales accesibles sin ratón.

## 18.4. Trackpad

Los desplazamientos y gestos deben integrarse sin interferir con el funcionamiento de los componentes.

---

# 19. Modo claro y oscuro

Ambos modos deben considerarse variantes oficiales de la identidad visual.

## 19.1. Reglas

- Los dos modos deben tener jerarquía visual completa.
- No se deben invertir colores indiscriminadamente.
- Los componentes deben utilizar los mismos tokens semánticos.
- Los estados deben conservar su significado.
- Las superficies deben diferenciarse.
- Los gráficos deben conservar legibilidad.

## 19.2. Personalización

Los ajustes de tema y acento deben integrarse en el sistema visual.

No deben producir combinaciones que reduzcan la legibilidad.

---

# 20. Localización y contenido

## 20.1. Idiomas

La interfaz debe contemplar como mínimo los idiomas soportados actualmente por Nuvora: español e inglés.

La estructura debe permitir incorporar otros idiomas en el futuro.

## 20.2. Longitud de texto

No se deben asumir longitudes fijas.

Los componentes deben admitir:

- Etiquetas largas.
- Títulos de varias líneas.
- Mensajes de error extensos.
- Botones con textos variables.
- Contenido dinámico.

## 20.3. Fechas y números

Utilizar formatos localizados para:

- Fechas.
- Horas.
- Números.
- Porcentajes.
- Plurales.

## 20.4. Contenido del usuario

El texto introducido por el usuario debe conservarse.

No se debe traducir automáticamente el contenido personal de tareas, notas o recordatorios.

## 20.5. Escritura RTL

La arquitectura visual debe evitar dependencias innecesarias de una dirección fija izquierda-derecha.

Si se incorporan idiomas RTL, la interfaz debe poder adaptar alineaciones, iconos direccionales y distribución.

No se exige implementar idiomas RTL en esta fase.

---

# 21. Accesibilidad

## 21.1. Contraste

Los textos y elementos interactivos deben mantener contraste suficiente.

Como referencia:

- Texto normal: mínimo 4,5:1.
- Texto grande: mínimo 3:1.
- Componentes y elementos gráficos esenciales: mínimo 3:1 cuando corresponda.

## 21.2. Tamaños

- No utilizar textos excesivamente pequeños.
- Respetar el escalado del sistema.
- Evitar alturas rígidas que corten contenido.
- Permitir varias líneas.

## 21.3. Semántica

Los elementos deben disponer de:

- Etiquetas accesibles.
- Descripciones cuando sean necesarias.
- Roles correctos.
- Estados anunciables.
- Orden de lectura lógico.

## 21.4. Color

No utilizar únicamente el color para comunicar:

- Prioridad.
- Error.
- Éxito.
- Selección.
- Estado de una tarea.

Debe existir una señal complementaria.

## 21.5. Movimiento

Respetar las preferencias de movimiento reducido.

## 21.6. Objetivos táctiles

Como referencia, procurar áreas de interacción de al menos 48 × 48 dp en Android, siempre que sea posible.

---

# 22. Identidad visual de cada sección

Cada sección debe mantener el lenguaje general, pero tener una personalidad funcional propia.

## 22.1. Home

Debe transmitir:

- Visión general.
- Progreso.
- Motivación.
- Claridad.
- Acceso rápido.

Debe priorizar información útil del día y no convertirse en un resumen saturado.

## 22.2. Tasks

Debe transmitir:

- Organización.
- Control.
- Claridad.
- Prioridades.
- Sensación de avance.

La información debe ser fácil de recorrer y gestionar.

## 22.3. Notes

Debe transmitir:

- Creatividad.
- Tranquilidad.
- Lectura.
- Organización.

El contenido de las notas debe tener protagonismo.

## 22.4. Reminders

Debe transmitir:

- Claridad temporal.
- Fiabilidad.
- Anticipación.
- Importancia.

Las fechas y horas deben ser fáciles de identificar.

## 22.5. Calendar / Plan

Debe transmitir:

- Organización temporal.
- Visión general.
- Planificación.
- Orientación.

Debe permitir comprender rápidamente la distribución de actividades.

## 22.6. Insights

Debe transmitir:

- Evolución.
- Comprensión.
- Progreso.
- Información útil.

Los datos deben tener prioridad sobre la decoración.

## 22.7. Settings

Debe transmitir:

- Control.
- Claridad.
- Confianza.
- Simplicidad.

Las opciones deben estar agrupadas de forma lógica.

---

# 23. Reglas obligatorias

Estas reglas se aplican a todo el producto.

1. No introducir colores arbitrarios fuera del sistema de tokens.
2. No crear estilos visuales independientes para componentes equivalentes.
3. No utilizar tarjetas por defecto para todo.
4. No sacrificar legibilidad por estética.
5. No introducir animaciones innecesarias.
6. No ocultar acciones importantes.
7. No romper el modo oscuro.
8. No asumir tamaños fijos de pantalla.
9. No ignorar la localización.
10. No cortar textos.
11. No transmitir estados únicamente mediante color.
12. No modificar la lógica de negocio durante un rediseño visual salvo que exista una necesidad explícita y aprobada.
13. No introducir dependencias visuales sin justificación.
14. No crear abstracciones excesivas.
15. No duplicar componentes que ya existen.
16. No utilizar valores mágicos cuando exista un token apropiado.
17. No dar por terminado un componente sin comprobar sus estados.
18. No dar por terminado un rediseño sin validación responsive.
19. No comprometer la accesibilidad.
20. No añadir mascota, XP, rachas o gamificación adicional hasta que su lógica y comportamiento estén definidos.

---

# 24. Integración con Flutter y Dart

## 24.1. Arquitectura visual

El sistema visual debe aprovechar la infraestructura existente.

Se deben revisar y reutilizar, cuando corresponda:

- `app_theme.dart`
- `app_design_system.dart`
- `app_colors.dart`
- `app_responsive.dart`
- Componentes compartidos.
- Configuración de temas.
- Tokens existentes.

Los nombres anteriores son referencias a la estructura del proyecto y deben verificarse antes de realizar modificaciones.

## 24.2. Principios técnicos

- Utilizar `ThemeData` y `ColorScheme`.
- Centralizar estilos compartidos.
- Reutilizar componentes.
- Evitar valores visuales duplicados.
- Mantener compatibilidad con Riverpod y la arquitectura actual.
- Mantener la separación entre presentación y lógica.
- No introducir dependencias innecesarias.
- Evitar reconstrucciones excesivas.
- Mantener una implementación mantenible.

## 24.3. Componentes compartidos

Los componentes comunes deben tener una única implementación reutilizable cuando exista una necesidad real de compartirlos.

Ejemplos:

- Botones.
- Campos.
- Tarjetas.
- Indicadores.
- Chips.
- Etiquetas.
- Diálogos.
- Estados vacíos.
- Mensajes de feedback.

No se deben crear componentes genéricos excesivamente complejos para resolver casos aislados.

## 24.4. Responsabilidad

La capa visual no debe asumir responsabilidades de:

- Persistencia.
- Reglas de negocio.
- Cálculos de dominio.
- Gestión de notificaciones.
- Operaciones de base de datos.

El rediseño debe conservar los contratos y comportamientos existentes.

---

# 25. Metodología de implementación

El rediseño se realizará de manera incremental.

## 25.1. Fase 1 — Sistema visual

- Revisar la infraestructura visual existente.
- Consolidar tokens.
- Definir temas.
- Definir componentes base.
- Resolver inconsistencias.

## 25.2. Fase 2 — Componentes

Cada componente se trabajará individualmente o en grupos pequeños relacionados.

Proceso:

1. Identificar el componente existente.
2. Revisar su comportamiento y dependencias.
3. Definir su nueva apariencia.
4. Implementar los cambios.
5. Mantener la funcionalidad.
6. Incorporar estados.
7. Adaptar responsive.
8. Ejecutar pruebas.
9. Validar visualmente.

## 25.3. Fase 3 — Pantallas

Cada pantalla se descompondrá en sus componentes.

Se trabajará primero con los componentes compartidos y después con la composición global.

No se debe rediseñar toda la aplicación de golpe.

## 25.4. Fase 4 — Validación

Después de cada implementación:

- Ejecutar pruebas relevantes.
- Ejecutar `flutter analyze`.
- Comprobar modo claro y oscuro.
- Comprobar idiomas.
- Comprobar tamaños de pantalla.
- Revisar capturas reales.

## 25.5. Control del alcance

Cada intervención debe tener un objetivo claro.

No se deben introducir funcionalidades nuevas durante una tarea exclusivamente visual.

Las funcionalidades futuras deben mantenerse separadas del rediseño actual.

---

# 26. Criterios de validación visual

Un componente o pantalla no se considera terminado únicamente porque compile o pase los tests.

Debe cumplir los siguientes criterios:

## 26.1. Identidad

- Respeta Premium Playful.
- Mantiene la personalidad de Nuvora.
- Tiene una jerarquía visual clara.
- No parece una plantilla genérica.

## 26.2. Sistema visual

- Utiliza tokens.
- Respeta tipografía.
- Mantiene radios y espaciados coherentes.
- Utiliza correctamente colores y superficies.

## 26.3. Funcionalidad

- Conserva las acciones existentes.
- Mantiene navegación.
- Respeta estados.
- No introduce regresiones.

## 26.4. Responsive

- Funciona en las anchuras previstas.
- No presenta overflow.
- No corta contenido.
- Reorganiza los elementos correctamente.
- Respeta safe areas y teclado.

## 26.5. Accesibilidad

- Mantiene contraste.
- Permite ampliar texto.
- Tiene semántica adecuada.
- Mantiene foco visible.
- No depende exclusivamente del color.

## 26.6. Validación real

Siempre que sea posible, revisar capturas de la aplicación ejecutándose.

Las capturas deben permitir detectar:

- Problemas de composición.
- Exceso de espacio.
- Desproporciones.
- Falta de contraste.
- Elementos cortados.
- Navegación que tapa contenido.
- Inconsistencias entre pantallas.

La aprobación visual debe basarse en el resultado real, no únicamente en el código.

---

# 27. Decisiones aprobadas y pendientes

## 27.1. Decisiones aprobadas

- Identidad Premium Playful.
- Paleta mixta de neutros y acentos vivos.
- Inspiración conceptual en aplicaciones de productividad y motivación.
- Tipografía moderna y legible.
- Tarjetas redondeadas.
- Iconografía expresiva.
- Animaciones suaves.
- Responsive desde el principio.
- Modo claro y oscuro.
- Español e inglés.
- Accesibilidad como requisito.
- Componentes reutilizables.
- Rediseño incremental.
- Validación mediante capturas reales.

## 27.2. Funcionalidades futuras no incluidas en el rediseño actual

Se contemplan como posibles ampliaciones:

- Mascota.
- XP.
- Rachas.
- Logros.
- Gamificación ampliada.

No deben implementarse hasta definir su lógica funcional, persistencia, experiencia y comportamiento visual.

## 27.3. Decisiones pendientes

Se podrán concretar durante la implementación:

- Valores definitivos de la paleta.
- Tipografía definitiva.
- Breakpoints finales.
- Dimensiones exactas de componentes.
- Curvas de animación.
- Estilos definitivos de gráficos.
- Detalles de navegación en pantallas grandes.

Estas decisiones deben respetar los principios del documento.

---

# PRINCIPIO FINAL

Nuvora debe ser visualmente atractiva, pero nunca a costa de su utilidad.

Cada decisión de diseño debe mejorar al menos uno de estos aspectos:

- Comprensión.
- Organización.
- Accesibilidad.
- Usabilidad.
- Personalidad.
- Satisfacción al utilizar la aplicación.

La coherencia visual no significa que todas las pantallas sean iguales.

Significa que todas pertenecen claramente al mismo producto.

**Nuvora debe sentirse como una aplicación de productividad moderna, cercana, cuidada y con personalidad propia.**