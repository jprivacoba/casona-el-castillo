# Casona El Castillo — Claude Code Instructions

## Flujo de trabajo

Trabajar directo: revisar, implementar y verificar inline. **No usar skills de superpowers** salvo que JP las pida por nombre (regla global en `~/.claude/CLAUDE.md`).

---

## Preferencias de trabajo

- Al terminar un cambio de UI, levantar el servidor de dev (`flutter run -d web-server` o similar) y avisar la URL — **no** manejar el navegador con Playwright/MCP para hacer clic o tomar screenshots. JP prefiere verificar visualmente él mismo. Usar Playwright en este proyecto solo si JP lo pide explícitamente.

---

## Descripción del proyecto

App Flutter para "Casona El Castillo" — hotel/restaurante/lugar turístico. App de presentación con galería, menú, contacto e información del lugar. Incluye scripts Python para generación de contenido de marketing.

**Pantallas:**

- `home_screen.dart` — pantalla principal
- La galería única (pestañas) vive en `sections.dart` → `HistoriaEventosSection`
- `menu_screen.dart` — carta/menú del restaurante
- `contact_screen.dart` — información de contacto
- `sections.dart` — secciones de contenido
- `config.dart` — configuración (URLs, textos)
- `theme.dart` — colores y estilos

---

## Stack

- **Framework:** Flutter (web + mobile)
- **Lenguaje:** Dart
- **Deploy:** Netlify (`netlify.toml`)
- **Scripts:** Python para generación de marketing (`generar_marketing*.py`)

### Comandos

```bash
flutter pub get
flutter run -d chrome          # web (desarrollo)
flutter run                    # mobile (desarrollo)
flutter build web --release    # build web
```

```bash
# Generar contenido de marketing
python generar_marketing.py
python generar_marketing2.py
```

---

## Estructura

```
lib/
  main.dart
  config.dart              — URLs, textos y configuración
  theme.dart               — colores y estilos
  home_screen.dart
  menu_screen.dart
  contact_screen.dart
  faq_section.dart         — preguntas frecuentes (espejo del FAQPage, ver SEO)
  sections.dart
tool/validar_seo.py        — valida JSON-LD, espejo SEO y paridad del FAQ
assets/                    — imágenes del lugar
marketing/                 — materiales de marketing generados
mobile/                    — assets específicos mobile
old_web/                   — versión anterior (referencia)
generar_marketing*.py      — scripts Python de generación de contenido
```

### Notas

- `config.dart` centraliza textos, URLs e imágenes — modificar ahí primero antes de tocar pantallas
- `old_web/` es referencia histórica, no modificar

---

## SEO / GEO (posicionamiento en buscadores de IA)

**Dominio de producción:** `casonafundoelcastillo.cl`

### Limitación de base: Flutter Web = canvas

Flutter Web renderiza todo en `<canvas>` vía CanvasKit, así que el DOM no contiene texto real de la app: un crawler ve un documento vacío. El flag `--web-renderer html` **fue removido en Flutter 3.29+** (confirmado en 3.44.4), no hay forma de forzar renderer HTML. La solución adoptada es el **espejo SEO** descrito abajo, no prerendering.

### Reglas que NO se deben romper

1. **El espejo SEO (`#seo-content` en `web/index.html`) NO se elimina del DOM.**
   Es el único contenido semántico legible del sitio — lo que indexan Google, GPTBot, ClaudeBot, PerplexityBot y OAI-SearchBot. Cuando Flutter monta su UI, el listener de `flutter-first-frame` solo le pone `aria-hidden="true"` + `inert`.
   **Nunca reemplazar por `.remove()` / `removeChild` / `display:none`.** Los crawlers de IA ejecutan JS y disparan ese mismo evento; si se elimina el nodo, vuelven a indexar una página vacía y se pierde todo el trabajo. El `.visually-hidden` usa `position:absolute` + `clip` justamente porque `display:none` lo haría invisible también para los crawlers.

2. **El copy del espejo y de `web/llms.txt` debe seguir al de `lib/`.**
   Si cambia un texto en `sections.dart`, `home_screen.dart` o `contact_screen.dart`, hay que actualizar el espejo en `web/index.html` **y** `web/llms.txt`. Son tres lugares que dicen lo mismo y se desincronizan solos.

3. **Las preguntas del FAQ viven en TRES lugares y deben coincidir LITERALMENTE.**
   - `lib/faq_section.dart` (`kFaqItems`) — lo que **ve el usuario** en la app
   - `web/index.html` → JSON-LD `FAQPage` — lo que leen los motores
   - `web/index.html` → `<dt>`/`<dd>` del espejo `#seo-content`

   Google exige que las preguntas del structured data estén **visibles en la página**; por eso existe la sección FAQ en Flutter, no solo el espejo oculto. Si editas una pregunta, edítala en los tres lados y corre el validador. La coincidencia es carácter por carácter.

### Validación

```bash
python3 tool/validar_seo.py                      # sobre web/index.html
python3 tool/validar_seo.py build/web/index.html # sobre el build
```

Verifica: JSON-LD parsea, tipos requeridos presentes, `@id` referenciados existen, FAQ 1:1 contra los `<dt>` del espejo **y** contra `kFaqItems` de `lib/faq_section.dart` (preguntas **y** respuestas), coherencia de la cifra de capacidad entre `index.html` / `llms.txt` / `faq_section.dart` / `maximumAttendeeCapacity`, y que no haya `.remove()` sobre el espejo. **Correr siempre después de tocar el copy o el JSON-LD.**

La capacidad se repite en ~15 lugares: cambiarla a mano en unos pocos deja el sitio diciendo dos cifras distintas. El validador atrapa exactamente eso (pasó con el cambio 200 → 300, que perdió `maximumAttendeeCapacity`).

### Estado (2026-07-29)

- **Espejo SEO** en `web/index.html`: ~5.400 chars de texto, 1 h1 / 9 h2 / 3 h3, listas de servicios y tipos de evento, `<dl>` con 9 preguntas frecuentes. (Antes: 166 chars, cero h2.)
- **Sección FAQ visible** en `lib/faq_section.dart`: `ExpansionTile` con las 9 preguntas, entre Ubicación y Contacto, con entrada en navbar ("FAQ") y drawer ("Preguntas Frecuentes"). Existe para que el `FAQPage` del schema refleje contenido realmente visible al usuario — no solo el espejo oculto.
- **JSON-LD** como `@graph` único con `@id` cruzados: `Organization`, `WebSite`, `WebPage`, `ImageObject`, `EventVenue`+`LocalBusiness` (geo, `maximumAttendeeCapacity: 300`, 12 `amenityFeature`, teléfono, `openingHoursSpecification`, `event[]`) y `FAQPage` con 9 preguntas.
- **`web/llms.txt`**: resumen factual denso en blockquote + secciones.
- **og:image**: `web/og-image.jpg`, 1200×630, recorte de `assets/images/pileta.jpeg` (la pileta del parque francés), con `og:image:width/height/alt`. Antes apuntaba a `icons/Icon-512.png` (ícono cuadrado, se recortaba mal en WhatsApp).
- **`netlify.toml`**: headers `Content-Type` con `charset=utf-8` para `.txt` y `.xml` — sin eso los acentos llegan mal decodificados a los crawlers.
- **Sin `priceRange`** y **sin horario de término** de eventos: decisión de JP, no publicarlos. El FAQ dice que se cotiza caso a caso.

### Datos factuales del lugar (fuente para el copy)

Todo esto viene del código (`lib/sections.dart`, `old_web/pages/servicios.html`, `generar_marketing*.py`) o fue confirmado por JP. **No inventar cifras ni servicios fuera de esta lista** — si falta un dato, preguntar.

- Parque diseñado por paisajista francés, +80 años, árboles centenarios, acceso privado
- Casona antigua restaurada: baños modernos, cocina de +300 m²
- Carpa de eventos: **400 m²** (confirmado por JP, 2026-12-22), más de **300 personas**, clima controlado, iluminación especial, equipamiento completo
- Ubicación: Calle Larga, Los Andes, Región de Valparaíso · lat −32,8850 lon −70,6494 · a 5 min del Casino Enjoy Santiago (no publicar la distancia a Santiago: decisión de JP, 2026-12-22) · cotizaciones desde **120 invitados**
- Contacto: +56 9 9779 4301 (WhatsApp) · casonaelcastillo1933@gmail.com · @casonafundoelcastillo
- Confirmado por JP (2026-07-29): catering externo **permitido**, estacionamiento privado **sí**, ceremonia civil en el lugar **sí**, plan de lluvia = **carpa**
- Servicios (de `old_web/pages/servicios.html`): planificación integral, banquetería de autor, ambientación floral, coordinación día del evento

### Landing pages por intención de búsqueda

Hechas (2026-08-24): 3 páginas estáticas HTML independientes de la app Flutter (evitan el problema de CanvasKit — no son rutas de la SPA), en `web/<slug>/index.html`, copiadas tal cual al build por `flutter build web`:

- `web/matrimonios-los-andes/index.html`
- `web/centro-de-eventos-los-andes/index.html`
- `web/eventos-corporativos-los-andes/index.html`

Cada una: título/meta description propios, contenido real distinto (no copia del home, para evitar que Google las trate como doorway pages), imágenes reales del sitio sin repetir el mismo hero entre páginas, JSON-LD liviano (`WebPage` + `BreadcrumbList`, sin duplicar todo el schema del home), CTA a WhatsApp y al `#contacto` del sitio principal. Agregadas a `web/sitemap.xml` y enlazadas desde el footer de la app (`lib/main.dart` → `_buildFooter`) para que no queden huérfanas.

**Para agregar una nueva página de este tipo:** copiar el patrón de una existente (mismo `<head>`/CSS/paleta), cambiar título/meta/JSON-LD/contenido/imágenes, agregar a `sitemap.xml` y a la lista de `_footerLink(...)` en `main.dart`.

---

## Imágenes

Solo fotos reales del lugar: **no publicar imágenes generadas o retocadas con IA** (decisión de JP, 2026-12-22; se quitaron `carpa1-6.png`, `foto pack.jpg` y `foto asado.jpg`). Antes de agregar una imagen nueva, revisar metadatos: `grep -la c2pa <archivo>`.

---

## Encuesta de satisfacción de novios (privada)

`web/encuesta-novios/index.html` (2026-10-26): página estática, mismo patrón que las landing pages pero **privada** — solo se accede por la URL que se envía a los novios (`https://casonafundoelcastillo.cl/encuesta-novios/`).

- **No indexable:** `<meta robots noindex,nofollow,noarchive>` + header `X-Robots-Tag` en `netlify.toml`. **No** va en `sitemap.xml`, **no** se enlaza desde el footer/`main.dart`, y **no** se agrega a `robots.txt` (un `Disallow` delataría la URL). No contar GA4 aquí.
- **Envío:** `fetch` JSON a la función de envío (ver sección "Envío de formularios"), así que las respuestas llegan al correo de contacto con `formulario: encuesta_novios` y `_subject` con la fecha del matrimonio. En `localhost` no envía (solo `console.log`), igual que `contact_screen.dart`. Honeypot `_gotcha`.
- **Preguntas:** las 12 del documento original + sección "Sobre su matrimonio", filas extra en instalaciones (carpa, cocina) y atención (día del evento, proveedores), "cómo nos conocieron", "volverían a elegirnos" y permiso de testimonio/contacto. Las claves del correo llevan prefijo numérico (`01 · …`) para que se lean en orden.
- **Probar local:** el dev server de Flutter cae al SPA en `/encuesta-novios/`; usar `/encuesta-novios/index.html`.
- Para otra encuesta (otro evento), reutilizar la página y cambiar el copy; el cuerpo del correo se arma solo desde los `data-key`.

---

## Envío de formularios (función Netlify + Resend, respaldo Formspree)

El formulario de contacto (`lib/contact_screen.dart`) y la encuesta hacen POST JSON a `/.netlify/functions/enviar` (`netlify/functions/enviar.js`), que manda el correo por Resend a `casonaelcastillo1933@gmail.com`. **Solo si la función falla** se usa Formspree (`xyknkdqo`) de respaldo. Campos con prefijo `_` son metadatos (`_subject`, `_replyto`, `_gotcha`); el resto se arma como tabla en el correo.

- **Por qué no Formspree primero:** el plan free (50/mes) **retiene** los envíos al pasarse pero responde OK, así que el cliente no puede detectar el fallo ni usar un fallback. Con la función sí hay error real. No volver a "enviar a ambos" (duplica correos).
- **Env vars en Netlify:** `RESEND_API_KEY` (nunca en el repo), opcionales `CONTACT_TO_EMAIL` y `CONTACT_FROM`.
- **Remitente:** Resend en modo prueba (`onboarding@resend.dev`) solo envía al correo dueño de la cuenta Resend. Para enviar a la casona hay que verificar un dominio en Resend y poner `CONTACT_FROM` con ese dominio.
- **Probar local:** `RESEND_API_KEY=... node -e "require('./netlify/functions/enviar.js').handler({httpMethod:'POST',body:JSON.stringify({nombre:'x'})}).then(console.log)"` (manda un correo real).

---

## Analytics (GA4)

- **Measurement ID:** `G-FQHVYMVDFJ`. Snippet gtag.js instalado en `web/index.html` (dentro de `<head>`, antes del bloque `<style>`).
- **Objetivo configurado en GA4:** generación de oportunidades de venta (+ tráfico web).
- **`lib/analytics.dart`**: export condicional (`analytics_web.dart` con `dart:js_interop` llamando a `window.gtag` en web, `analytics_stub.dart` no-op en mobile) — la app también compila a iOS/Android, por eso el stub.
- **Eventos custom:**
  - `generate_lead` — al enviar con éxito el formulario de contacto (`lib/contact_screen.dart`)
  - `contact_click` con parámetro `channel: whatsapp|instagram` — al hacer clic en los íconos sociales (`_SocialIcon` en `lib/main.dart`, usado en nav/drawer/footer)
- Para agregar un nuevo evento: `import 'analytics.dart'; trackEvent('nombre_evento', {'param': valor});`

---

## Skills disponibles

- `/code-review` — Revisar cambios antes de merge
- `/verify` — Verificar que la app se ve correctamente
- `/run` — Iniciar Flutter web y observar en Chrome
- `/image-enhancer` — Mejorar fotos del lugar para la galería
