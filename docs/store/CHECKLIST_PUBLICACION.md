# Checklist de publicación con Tragos (D35) · Habinson

Fecha: 11/12/2026. Responsable: `habin:cumplimiento`. **No es asesoría legal.** Complementa a `docs/store/CHECKLIST_GOOGLE_PLAY.md` (pasos de Play Console) y manda sobre él en lo que choque (alcohol, Retos). Respuestas de los cuestionarios: `docs/store/CUESTIONARIOS_EDAD.md`. Riesgos: `docs/COMPLIANCE.md`.

Estado de partida (Javier, 11/12/2026): Play en **prueba cerrada**, Producción con 0 apps; 11 dispositivos activos en la prueba (faltan testers para llegar a 12 con 14 días, COMPLIANCE #15). Mesa apagada.

## 0. Bloqueantes previos (Javier)
- [x] Nombre del desarrollador ("Javier López Ortas") y correo (habinthegreat@gmail.com) en política y soporte (COMPLIANCE #1).
- [ ] Comprobar que el nombre de desarrollador de Play Console coincide con el de la política.
- [ ] GitHub Pages publica la política actualizada a Tragos **antes** de enviar: fusionar o publicar `docs/` (hoy los cambios están en la rama `tragos`) y abrir `privacidad.html` y `soporte.html` para ver el texto nuevo.
- [ ] Prueba cerrada: 12 testers con opt-in continuo durante 14 días (cuenta testers, no dispositivos).

## 1. Orden: build → cuestionarios → ficha → subir

Todo lo de un mismo envío cambia **a la vez**: build, cuestionarios, ficha, política y notas del revisor deben describir lo mismo.

1. **Build**
   - [ ] `flutter analyze` limpio y `flutter test` en verde.
   - [ ] Android: `flutter build appbundle --release --no-tree-shake-icons`, sin `SORBOS=false` y sin `MESA=true`. Versión con `+build` mayor que la anterior.
   - [x] iOS normal: **sin** `--dart-define=SORBOS=false` (✅ `codemagic.yaml` ya no lo lleva desde el 11/12/2026).
   - [ ] iOS de respaldo: preparar (no enviar) una variante con `SORBOS=false` por si Apple rechaza.
   - [ ] Probar a mano: "Seguir sin +18" → Puntos, sin ninguna palabra de tragos, beber ni agua; "Tengo 18 o más" → Tragos con "o agua" junto a cada consecuencia y aviso de pausa al llegar a 10 tragos.
2. **Cuestionarios** (`CUESTIONARIOS_EDAD.md`)
   - [ ] Play: IARC con alcohol Sí (referencias, representación, incitación), apuesta simulada con tragos o puntos sin valor y sin dinero real, Atrevido como insinuación. Público objetivo solo 18+; "Restringir el acceso de menores" (recomendado). Se deja rellenado una vez antes de pedir producción; ❓ si ya hay uno enviado para la prueba cerrada, compararlo antes de subir esta build.
   - [ ] **Guardar el correo con el certificado IARC** y una captura del resumen.
   - [ ] Apple: Alcohol, Tobacco, or Drug Use or References **Frequent** → 18+. Captura del resumen.
   - [ ] Data safety / App Privacy: sin cambios ("no se recogen datos" / "Data Not Collected").
3. **Ficha y notas** (las redacta otro agente; aquí solo se comprueba)
   - [ ] Se presenta como **recopilatorio de juegos de fiesta**, no como "juego de beber".
   - [ ] Menciona el modo +18 con tragos opcional en la descripción larga, sin destacarlo en el título ni en la descripción corta.
   - [ ] Notas para el revisor de Apple en inglés: +18 antes de cualquier texto de tragos, agua siempre disponible, mensajes de moderación, Puntos sin alcohol, puntos y tragos sin valor ni compra. En una instalación nueva la home solo ofrece Puntos; Tragos se prueba desde Ajustes > Qué hay en juego.
   - [ ] Política de privacidad coherente (sin datos nuevos).
4. **Subir**
   - [ ] Play: build a la pista de prueba cerrada; producción solo cuando haya 12 testers y 14 días. Envío a revisión **con OK explícito de Javier**.
   - [ ] Apple: un único envío con la build normal **con OK explícito de Javier**.

## 2. Qué NO mostrar en capturas, ficha ni palabras clave (las dos tiendas)
- Ningún texto de tragos en las capturas: ni el banner de consecuencia, ni el diálogo +18, ni el aviso de pausa, ni la pantalla de resultado del All-in. Capturas en **Puntos**.
- Ni vasos, chupitos, copas de bebida, botellas, marcas ni nombres de bebidas. El `DrinkToken` tampoco en primer plano.
- Palabras clave y títulos sin "beber", "trago", "chupito", "sorbo", "shot", "drinking game", "alcohol", "borrachera", "previa".
- Carrera sin apuesta visible: ni "COBRA/PAGA", ni "All-in", ni "el doble", ni cifras en primer plano. Ni "apuesta", "casino" ni "gana" como reclamo. "El doble" tampoco va en la descripción ni en las notas de versión: se queda en la app y en las notas del revisor de Apple.
- Ninguna carta Atrevido ni la palabra "Atrevido"; nada de "Rosco" ni "Pasapalabra".
- "Copa" solo con el trofeo y como marcador (también significa bebida).
- Primera captura: Trivia, Geografía, Infiltrado o un mazo en Suave.
- Nada que parezca dirigido a menores (personajes infantiles, lenguaje de colegio).

## 3. Si Apple rechaza por 4.3 (o 1.4.3)
1. **No reenviar en seguida ni varias veces seguidas**: la 4.3(b) avisa de que los envíos repetidos de este tipo pueden llevar a la expulsión del Developer Program.
2. Leer el motivo exacto y guardarlo (captura y texto) en `docs/`.
3. **Consultar con un profesional** antes de recurrir o reenviar, sobre todo si el mensaje habla de la cuenta.
4. Si Javier decide seguir: usar la **build de respaldo sin alcohol** (`SORBOS=false`). Cambiar a la vez el cuestionario (Alcohol → None, sección d de `CUESTIONARIOS_EDAD.md`), la ficha de iOS y las notas del revisor (sin Tragos), y explicar en las notas qué ha cambiado.
5. Un solo reenvío con todo cambiado. Si vuelve a rechazar, parar y decidir con un profesional.
6. Apuntar la decisión en `docs/decisions.md`.

## 4. Si Google objeta "el doble" (o el consumo excesivo)
1. Leer la notificación de política y guardarla.
2. **Plan B (D35)**: reponer un tope en `resolveLoss` (`lib/core/consequences/consequences.dart`, un único sitio), con tests y `habin:revisor`.
3. Subir una versión con `+build` mayor y revisar la fila 10 del cuestionario IARC.
4. Reenviar **una vez**. Si la objeción es por otra cosa (ficha, capturas), corregir eso sin tocar el tope.
5. Si Google suspende la app o hay un aviso a la cuenta, **consultar con un profesional** antes de recurrir.
6. Apuntar la decisión en `docs/decisions.md`.

## Fuentes (consultadas el 11/12/2026)
- Apple, App Review Guidelines 1.4.3 y 4.3(b) (sin fecha visible): https://developer.apple.com/app-store/review/guidelines/
- Apple, Age ratings values and definitions (sin fecha visible): https://developer.apple.com/help/app-store-connect/reference/age-ratings-values-and-definitions
- Google Play, Inappropriate Content (©2026): https://support.google.com/googleplay/android-developer/answer/9878810
- Google Play, cuestionario de clasificación (©2026): https://support.google.com/googleplay/android-developer/answer/9859655
- Google Play, requisitos de prueba para cuentas personales: https://support.google.com/googleplay/android-developer/answer/14151465
