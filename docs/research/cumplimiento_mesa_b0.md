# Cumplimiento de la Mesa (B0.2)

Fecha: 09/12/2026. Responsable: `habin:cumplimiento`. **No es asesoría legal ni fiscal.** Es una lista de riesgos con el arreglo más sencillo que veo y lo que conviene consultar con un profesional.

Alcance: el modo Mesa tal como lo fijan D29 y D31 y `docs/PLAN_MULTIDISPOSITIVO.md` §3.2 a §3.8, B9 y B10. Se ha revisado contra `CLAUDE.md`, `docs/COMPLIANCE.md`, `docs/research/cumplimiento_datos_multidispositivo.md` (02/12/2026), `docs/store/CUESTIONARIOS_EDAD.md`, `docs/privacidad.html`, `lib/core/mesa/mesa_texts.dart`, `pubspec.yaml`, los manifiestos de Android e `ios/Runner/Info.plist`.

Leyenda: ✅ cumple · ⚠️ riesgo · ❌ incumple (o incumpliría tal como está hoy) · ❓ no verificable desde aquí.

---

## Veredicto

**Se puede seguir con el plan.** No hay nada que bloquee B1 a B8. Hacen falta cinco ajustes pequeños antes de B9 y una decisión de países antes de B10.

- **Data safety (Google Play): "No se recogen datos" es defendible** ✅❓ gracias a la excepción de cifrado de extremo a extremo, siempre que se cumplan las condiciones de §1. No hace falta el plan B, que sigue siendo barato si un revisor lo pide.
- **App Privacy (Apple): "Data Not Collected" es defendible** ✅❓, porque el desarrollador nunca accede a los datos.
- **IARC: recomiendo cambiar a "Sí" la pregunta de interacción entre usuarios** ⚠️, en contra de lo que preveía D31. No cuesta nada: la edad ya es la máxima. Contestar "No" es el riesgo real.
- **Apple, clasificación por edad: "User-Generated Content: No" y "Messaging and Chat: No" son defendibles** ✅.
- **`INTERNET`: sin problema** ✅. Con `targetSdk = 36` da acceso a la red local de forma implícita. Al pasar a SDK 37 hará falta `ACCESS_LOCAL_NETWORK` en tiempo de ejecución, también para el anfitrión.
- **Exportación de cifrado:** en Google y la UE, lo más probable es que no haya ningún trámite ❓. En Apple, **lo más sencillo es no distribuir en Francia**, porque la app solo está en español. CryptoKit (`cryptography_flutter`) puede servir, pero queda en zona gris ❓.
- **Privacidad:** la política y la ficha actuales dejan de ser ciertas en cuanto se publique la Mesa ❌. Abajo va la propuesta de texto.

---

## Riesgos, de más a menos grave

| # | Estado | Riesgo | Arreglo más sencillo | Quién |
|---|---|---|---|---|
| 1 | ❌ (al publicar B9) | **La política dice que la información "nunca sale del dispositivo"** (`docs/privacidad.html`, línea 15) y la ficha dice "sin conexión" y "con un solo móvil". Con la Mesa, el nombre y la partida viajan a otros móviles. Las tiendas comparan los metadatos con la app (Google, metadatos engañosos; Apple 2.3) | Cambiar a la vez la política, la ficha y los cuestionarios en B9 (texto en §6). Mientras `MESA=false`, no tocar nada | B9.2 (`habin:redactor-es`) |
| 2 | ⚠️ alto (B10 y B9 si se distribuye en Francia) | **Francia controla la fourniture de moyens de cryptologie.** Apple pide la declaración francesa (ANSSI) a las apps con algoritmos estándar que no son del sistema y se distribuyen en Francia. Además, la obligación es legal, así que también podría afectar a Google Play si la app se distribuye allí ❓ | **No distribuir la build con Mesa en Francia en ninguna de las dos tiendas** (la app está solo en español y COMPLIANCE #5 ya recomendaba publicar solo en España). Si algún día se quiere Francia: declaración a la ANSSI o solo CryptoKit, con **consulta a un profesional** | Javier (países de las dos tiendas) |
| 3 | ⚠️ medio | **IARC: con "No" a la interacción entre usuarios, la respuesta puede ser inexacta.** En la Mesa, un jugador escribe su nombre y los demás lo ven, y las acciones de uno afectan a los demás. Google puede retirar o suspender una app por tergiversar el contenido | En B9.1, si la pregunta del formulario trata de interacción o intercambio de contenido entre usuarios, contestar **Sí**. Solo añade un descriptor de "interacción" y no cambia la edad, que ya es 18. Cotejar el texto en pantalla ❓ | B9.1 + Javier en pantalla |
| 4 | ⚠️ medio | **La política de contenido generado por usuarios de Google define UGC como contenido que los usuarios aportan y que ve al menos una parte de los usuarios.** Un nombre que ve la mesa encaja en la letra. Lo que pide: normas que prohíban lo ofensivo y moderación proporcionada. Denunciar y bloquear solo son obligatorios con UGC público o con interacción uno a uno, y la Mesa no tiene ninguna de las dos cosas | (a) **El anfitrión filtra los nombres con la lista negra de insultos.** Hoy esa lista solo existe en los tests (`test/content_test.dart`), así que hay que moverla a `lib/` y usarla en la validación del nombre. (b) "Quitar de la mesa" ya está previsto. (c) Una línea de normas al escribir el nombre: "Usa un nombre que no ofenda; quien abre la mesa puede quitarte" | B1/B3 (`juego-flutter`), B5 (`habin:redactor-es`) |
| 5 | ⚠️ medio | **La excepción de cifrado de extremo a extremo solo vale si nadie más puede leer los datos.** Si un nombre viaja en claro (en `hola`, en un `rechazo`, en un log o en un informe de fallos), la excepción se cae | Hacerlo cumplir con tests: (a) las fixtures de `hola`, `clave` y `rechazo` no tienen ningún campo con texto del usuario; (b) ningún `print` ni log con nombres en release; (c) sin SDK de fallos ni analítica (ya lo prohíbe `CLAUDE.md`). Anotar en `CHECKLIST_GOOGLE_PLAY.md` por qué se contesta "No se recogen datos" | B1.2/B2 (`juego-flutter`), B9.1 |
| 6 | ⚠️ medio (futuro) | **Android 17 (SDK 37) bloquea por defecto la red local** a las apps que apuntan a SDK 37. Afecta tanto a las conexiones TCP salientes como a las entrantes, así que el anfitrión también la necesita. Hace falta declarar `ACCESS_LOCAL_NETWORK` y pedirlo en tiempo de ejecución (grupo "Dispositivos cercanos"). Hoy `targetSdk = 36`: Google exige 36 desde el 31/08/2026 y no publica aún la fecha de 37 ❓ | Nada ahora. Dejar escrito en el plan que, al subir a 37, se pide el permiso **solo al abrir o unirse a una mesa** (como manda `CLAUDE.md`), con pantalla previa, y que si se deniega el resto de la app sigue igual. El selector de `NsdManager`, que evita el permiso, no encaja con un código tecleado | Arquitecto, cuando toque subir el SDK |
| 7 | ⚠️ bajo | **El cifrado no autentica al anfitrión** (§3.8): un atacante activo en la misma Wi-Fi podría leer los datos. La excepción de Google habla de que ningún intermediario tenga las claves. En funcionamiento normal, ningún intermediario las tiene, y el texto de Google no exige autenticación ❓ | Aceptable. No prometer en la política ni en la app más de lo que hay: decir "cifrados", no "nadie puede leerlos jamás" | B5/B9.2 |
| 8 | ⚠️ bajo | **Builds 1.x de iOS con `MESA=false`:** `pubspec.yaml` ya incluye `cryptography` y `lib/core/mesa/secure_channel.dart` lo importa. Si el AOT no elimina ese código, el binario de iOS "contiene" cifrado y la clave `ITSAppUsesNonExemptEncryption = false` queda discutible. Apple la define así: la app, incluidas sus librerías, no usa cifrado o solo usa cifrado exento | Lo más simple: que `secure_channel.dart` solo sea alcanzable detrás de `kMesaEnabled` (constante en compilación) y comprobar en una build de iOS que no aparecen símbolos de `AesGcm`/`X25519` (`--analyze-size` o `nm`). Si aparecen, contestar el cuestionario de App Store Connect en lugar de usar la clave ❓ | `habin:release-movil` (siguiente build de iOS) |
| 9 | ⚠️ bajo | **EE. UU. (EAR):** Apple avisa de que, al subir la app a sus servidores, queda sujeta a la exportación de EE. UU. sea cual sea el país del desarrollador, y de que con cifrado exento podría hacer falta un informe anual de autoclasificación al BIS. El BIS dice que algunos productos de mercado masivo lo necesitan. No he podido confirmar si una app de juego entra ahí ❓ | Lo más probable es que un juego cuya función principal no es la seguridad quede fuera de 5A002 (criterio de función principal del BIS) o en mercado masivo. **Si se quiere certeza, consultar con un profesional de control de exportaciones** antes de B10 | Javier / profesional |
| 10 | ✅ | **`INTERNET` en el manifiesto principal.** Es un permiso normal: se concede sin diálogo. Hoy solo está en debug y profile, y el manifiesto principal tiene `allowBackup="false"`. Ningún código de `lib/` hace peticiones de red: solo hay enlaces fijos con `url_launcher` | Añadirlo en B9.3 como está previsto. Antes, comprobar el manifiesto fusionado en el explorador del App Bundle de Play Console: sin `ACCESS_WIFI_STATE`, ubicación ni Bluetooth | B9.3 |
| 11 | ✅❓ | **RGPD.** Sin servidor, los nombres van de un móvil a otro de la misma mesa y el desarrollador no los recibe ni los controla. Sigue siendo razonable verlo como uso doméstico (análisis del 02/12/2026, #6, sin cambios). Minimización correcta: los invitados no guardan nombres ajenos y solo queda su propio token durante 2 h | Nada. Si se quiere certeza: **consultar** (sigue abierto desde el informe del 02/12) | — |

---

## 1. Google Play · Seguridad de los datos

**Lo que dice Google (answer/10787469, consultada el 09/12/2026; sin fecha de revisión, último cambio en el registro: 05/12/2023):**
- "Recoger" es transmitir datos desde la app fuera del dispositivo del usuario. "Compartir" es transferir a un tercero datos recogidos.
- Los datos que salen del dispositivo pero que, por el cifrado de extremo a extremo, solo pueden leer el emisor y el receptor no hace falta declararlos. Google aclara que ningún intermediario, tampoco el desarrollador, puede poder leerlos, y que solo el emisor y el receptor tienen las claves.
- Las transferencias que inicia el usuario esperando que se compartan no cuentan como "compartir".
- La página no menciona redes locales ni transferencias entre los dispositivos de varios usuarios ❓. Lo más parecido que trata es la transferencia a otra app en el mismo dispositivo, que sí hay que declarar.
- "Nombre" incluye el apodo.

**Aplicación a la Mesa:**
- El invitado cifra su nombre y sus acciones para el anfitrión. El anfitrión, que es el receptor, los descifra y reenvía las vistas cifradas a cada invitado. Las claves son efímeras y solo las tienen los dos extremos de cada conexión, y el desarrollador no tiene ningún acceso. ✅ Encaja en la excepción.
- La única duda es interpretativa ❓: el anfitrión es otro usuario que reenvía el nombre a toda la mesa. Lo leo como varios envíos de extremo a extremo entre miembros de la mesa, que son los destinatarios que espera el usuario, no como un intermediario.
- **Respuesta propuesta en B9.1:** "¿Tu app recoge o comparte alguno de los tipos de datos obligatorios?" → **No**. Con condiciones: riesgo 5 (nada en claro ni en logs) y riesgo 1 (la política lo explica).
- **Plan B** (D31), si Google lo cuestiona: declarar "Información personal > Nombre" como recogido, efímero, opcional, no compartido y cifrado en tránsito. Coste: una tarde en Play Console. No hace falta tocar código.

## 2. Clasificación por edad y contenido de usuarios

**IARC (Google Play):**
- Google exige rehacer el cuestionario si cambia algo que afecte a las respuestas, y tergiversar el contenido puede acabar en retirada o suspensión (answer/9898843, ©2026, sin fecha, consultada el 09/12/2026).
- El texto exacto de las preguntas de IARC no es público ❓ (ya lo dice `CUESTIONARIOS_EDAD.md`).
- Propuesta para la fila 14 de `CUESTIONARIOS_EDAD.md`: **"Sí, los usuarios interactúan"** en la build con Mesa. Detalle: solo con los móviles de la misma mesa, por red local, sin chat ni texto libre, y solo el nombre es visible. **"Comparte ubicación": No. "Compras digitales": No.**
- Edad: sigue en PEGI 18. Este cambio no la mueve.

**Apple (B10):**
- Apple define "User-Generated Content" como una **distribución amplia** de contenido creado por usuarios, y "Messaging and Chat" como la comunicación directa entre usuarios dentro de la app (Age ratings values and definitions, ©2026, sin fecha, consultada el 09/12/2026).
- Un nombre de 16 caracteres visible para la mesa no es una distribución amplia, y no hay chat. → **UGC: No. Messaging and Chat: No. Shared Location: No** ✅.
- Condición dura, ya en D31: **nada de texto libre entre móviles.** C4 (Al unísono) y C6 (Dibuja y adivina) cambiarían estas respuestas y la 1.2 de Apple (filtro, denuncia y bloqueo). Necesitan otra revisión.

**Política UGC de Google:** riesgo 4.

## 3. Permisos

- **Android:**
  - `INTERNET` (riesgo 10). Con SDK 36, la red local no necesita nada más.
  - SDK 37: riesgo 6. Las restricciones afectan a cualquier API de red, también a los sockets de `dart:io`, y a las conexiones entrantes (developer.android.com, *Local network permission*, consultada el 09/12/2026; sin fecha).
- **Requisito de nivel de API en Play:** Android 16 (API 36) para apps nuevas y actualizaciones desde el 31/08/2026, con prórroga posible hasta el 01/11/2026. La página no menciona 2027 (answer/11926878, consultada el 09/12/2026).
- **iOS (B10):**
  - `NSLocalNetworkUsageDescription`: el texto previsto en `mesa_texts.dart` ("Para jugar con los móviles de tu mesa en la misma Wi-Fi. No se usa internet.") es correcto y explica el uso ✅.
  - `NSBonjourServices` solo con mDNS (C3).
- **Texto en claro (`ws://`):** no es un problema de cumplimiento de tienda ❓. Ninguna de las políticas consultadas lo prohíbe. Es técnico y se resuelve en el spike B0.1. Si hace falta `network_security_config`, limitarlo a lo mínimo.

## 4. Exportación de cifrado

### 4.1 Google Play y UE (B9)
- **Lo que hay:** X25519, HKDF-SHA256 y AES-256-GCM, algoritmos estándar del paquete `cryptography` (Dart puro, Apache-2.0), en un juego de fiesta gratuito que se descarga de una tienda.
- **UE (Reglamento 2021/821, anexo I, categoría 5, parte 2):**
  - La Nota de Criptografía (Nota 3) excluye de control los productos al alcance del público general. Según la guía del Reino Unido sobre esa misma nota, las condiciones son: venta al público sin restricciones, también por medios electrónicos; función criptográfica que el usuario no puede cambiar fácilmente; instalación sin ayuda sustancial del proveedor; y detalles disponibles para la autoridad si los pide (gov.uk, *Notice to exporters 2018/07*, publicada el 03/04/2018). La guía no trata las descargas gratuitas ❓.
  - El BIS de EE. UU., sobre el mismo texto de Wassenaar, explica que solo entra en 5A002.a lo que tiene la seguridad de la información, la comunicación, la red o el cómputo como función principal. Una máquina expendedora con mensajes cifrados queda fuera porque el cifrado solo sirve a su función principal (bis.gov, *5A002.a.1–a.5*, sin fecha, consultada el 09/12/2026). Un juego encaja en esa lógica ❓.
  - La Comisión dice que es el exportador quien evalúa si se aplica la exención de mercado masivo (resumen de Baker McKenzie de las guías de la Comisión).
  - ❓ El anexo I vigente lo sustituyó el Reglamento Delegado (UE) 2025/2003 (DO L de 14/11/2025) y no he podido leer su texto. Verificarlo si se quiere apoyar en él.
  - Dentro de la UE (España → otros Estados miembros), la transferencia de productos no incluidos en el anexo IV no necesita autorización ❓ (no verificado en esta sesión).
- **Conclusión prudente:** para Google Play, lo más probable es que no haga falta ningún trámite de exportación en España ni en la UE ✅❓. Google Play no pregunta nada sobre cifrado.
- **Francia es aparte** (riesgo 2):
  - Según la ANSSI, suministrar o importar un medio de cifrado en Francia exige una declaración, salvo dispensa. La ANSSI responde en unos 2 meses. Los productos clasificados como "grand public" se exportan sin licencia (cyber.gouv.fr, *Contrôle réglementaire sur la cryptographie : démarches*, sin fecha, consultada el 09/12/2026).
  - ❓ No he podido leer las dispensas del anexo I del Decreto 2007-663 (Légifrance devuelve 403), así que no sé si un juego queda dispensado.
  - **Arreglo:** Mesa solo en países distintos de Francia. Lo más simple es España, como ya se planteó para la v1.

### 4.2 Apple (B10)
- **Tabla oficial de App Store Connect** (*Export compliance documentation for encryption*, ©2026, sin fecha, consultada el 09/12/2026):
  - Solo cifrado del sistema operativo de Apple → no hace falta documentación.
  - Algoritmo estándar que no es del sistema → declaración francesa, **solo si se distribuye en Francia**.
  - Algoritmo propio no estándar → CCATS y declaración francesa.
- **Más de Apple** (*Complying with Encryption Export Regulations*, ©2026, consultada el 09/12/2026):
  - Subir la app a sus servidores en EE. UU. la somete a la exportación estadounidense.
  - `ITSAppUsesNonExemptEncryption = NO` solo si la app, **incluidas sus librerías**, no usa cifrado o solo usa cifrado exento.
  - Con cifrado exento puede hacer falta un informe anual de autoclasificación al BIS (riesgo 9).
- **¿Vale CryptoKit (`cryptography_flutter`)?**
  - pub.dev (2.3.4, dint.dev, Apache-2.0; última publicación hace unos 12 meses) dice que **AES-GCM y X25519 usan la implementación nativa de los sistemas de Apple**. No nombra CryptoKit de forma explícita ❓.
  - **HKDF y HMAC-SHA256 se quedan en Dart** en iOS. No cifran: solo derivan claves e integridad. Aun así, el código Dart de AES sigue en el binario como alternativa.
  - Mi lectura ❓: el cifrado en sí lo haría el sistema y encaja en "limitado al cifrado del sistema operativo". Pero el binario "contiene" una implementación propia de AES de reserva, y eso es justo la zona gris de "en lugar de o además del cifrado del sistema".
  - No lo daría por seguro sin confirmarlo con el soporte para desarrolladores de Apple.
- **Opciones para B10, de más a menos sencilla:**
  1. **Sin Francia en el App Store.** Cuestionario: "algoritmos estándar" y "Francia: No", sin documentos que subir. Es lo más simple y lo único seguro según la tabla de Apple. La clave `ITSAppUsesNonExemptEncryption` es ambigua en este caso ❓: lo prudente es no fijarla a `NO` y contestar el cuestionario en cada versión.
  2. `cryptography_flutter` y "solo cifrado del sistema", después de preguntar a Apple por escrito.
  3. Declaración a la ANSSI: unos 2 meses de plazo, formulario en francés y **consulta a un profesional**.
- **Recomendación: opción 1.**

## 5. Datos que se guardan en el móvil
- `mesa.nombre.v1` (último nombre usado) y `mesa.token.v1` (2 h) se quedan en el dispositivo, con `allowBackup="false"` ✅. No se declaran en Data safety, porque es tratamiento en el dispositivo, pero **la política tiene que mencionarlos** (§6).
- iOS: `PrivacyInfo.xcprivacy` ya declara UserDefaults (CA92.1) ✅. No cambia.

## 6. Texto de privacidad (propuesta para B9.2; la pule `habin:redactor-es`)

Cambios en `docs/privacidad.html` (solo en la versión con la Mesa encendida):

- **Resumen:** de "no recoge, envía ni comparte" a la idea de que **el desarrollador no recibe ningún dato**, que la app no usa internet para jugar y que en el modo Mesa algunos datos viajan solo entre los móviles de la mesa.
- **Apartado nuevo, "Modo Mesa (varios móviles)":**
  - Qué viaja: el nombre que escribes para la mesa y los datos de la partida (respuestas, votos, puntos).
  - Por dónde: directamente entre los móviles de la mesa, por la Wi-Fi o el punto de acceso de quien la abre, nunca por internet ni por servidores del desarrollador.
  - Cómo: cifrados entre cada móvil y el de quien abre la mesa.
  - Cuánto tiempo: los demás móviles no guardan tu nombre al cerrar la mesa. Tu móvil guarda tu último nombre usado y un identificador temporal para volver a sentarte, que se borra a las 2 horas.
  - Que es opcional: el modo Mesa es opcional y el resto de la app funciona en un solo móvil.
- **"Datos que se guardan en tu dispositivo":** añadir el último nombre usado en la Mesa y el identificador temporal. Quitar "nunca sale del dispositivo" o limitarlo al modo de un móvil.
- **Permisos:** el acceso a la red se usa solo para conectar los móviles de la mesa (y, en iOS, el permiso de red local, que se pide al abrir o unirse a una mesa).
- **No prometer de más** (riesgo 7): "cifrados", no "nadie puede leerlos".

**Ficha (B9.2):** "sin conexión" → **"sin internet"**. "Con un solo móvil" → **"en un móvil o cada uno con el suyo"**. `mesa_texts.dart` ya dice "No usa internet" y "Solo viajan tu nombre y la partida, cifrados, entre los móviles de la mesa…", que es coherente con todo lo anterior ✅.

---

## Acciones

| Cuándo | Qué | Quién |
|---|---|---|
| B1.2 / B2 | Tests: sin texto del usuario en `hola`, `clave` ni `rechazo`; sin logs con nombres en release (riesgo 5) | `juego-flutter` |
| B1 / B3 | Mover la lista negra de insultos a `lib/` y aplicarla al nombre en el anfitrión (riesgo 4) | `juego-flutter` |
| B5 | Una línea de normas al escribir el nombre (riesgo 4) | `habin:redactor-es` |
| Siguiente build de iOS 1.x | Comprobar que el cifrado no está en el binario con `MESA=false`, o contestar el cuestionario (riesgo 8) | `habin:release-movil` |
| B9.1 | Data safety "No" con la justificación en `CHECKLIST_GOOGLE_PLAY.md`; IARC "interacción: Sí" (riesgo 3); actualizar `CUESTIONARIOS_EDAD.md` y `COMPLIANCE.md` | `habin:cumplimiento` + Javier en pantalla |
| B9.2 | Política y ficha según §6 | `habin:redactor-es` |
| B9.3 | Manifiesto fusionado sin permisos de más (riesgo 10) | `habin:release-movil` |
| Antes de B9 | **Decidir los países de distribución de Google Play (sin Francia)** (riesgo 2) | **Javier** |
| B10 | Exportación: opción 1 (sin Francia en el App Store); confirmar en el cuestionario de App Store Connect | Javier + `habin:release-movil` |
| Al subir a SDK 37 | `ACCESS_LOCAL_NETWORK` en tiempo de ejecución al abrir o unirse a una mesa (riesgo 6) | `habin:arquitecto` |

## Qué requiere a Javier o a un profesional
- **Javier:**
  - elegir los países de las dos tiendas para las builds con Mesa (sin Francia);
  - rellenar en pantalla IARC, Data safety y, en B10, el cuestionario de cifrado de Apple, cotejando las filas ❓;
  - aceptar o no el cambio de IARC a "Sí".
- **Profesional:**
  - si se quiere distribuir en Francia con la Mesa (declaración a la ANSSI);
  - si se quiere certeza sobre el control de exportaciones de EE. UU. o la UE (informe anual al BIS, Nota 3);
  - opcional: confirmar que el P2P sin servidor no convierte al desarrollador en responsable del tratamiento según el RGPD.

---

## Fuentes (consultadas el 09/12/2026)
- Google Play, *Data safety section* (definiciones de recoger y compartir, excepciones de cifrado de extremo a extremo, tratamiento efímero y acción del usuario; "Nombre" incluye el apodo; sin fecha de revisión, último cambio registrado el 05/12/2023): https://support.google.com/googleplay/android-developer/answer/10787469
- Google Play, *User Generated Content* (definición, normas, moderación, denunciar y bloquear; ©2026, sin fecha): https://support.google.com/googleplay/android-developer/answer/9876937
- Google Play, *Content ratings* (rehacer el cuestionario si cambian las respuestas; retirada por tergiversación; ©2026, sin fecha): https://support.google.com/googleplay/android-developer/answer/9898843
- Google Play, *Target API level requirements* (API 36 desde el 31/08/2026; prórroga hasta el 01/11/2026): https://support.google.com/googleplay/android-developer/answer/11926878
- Android Developers, *Local network permission* (Android 17, `ACCESS_LOCAL_NETWORK`, TCP entrante y saliente, todas las API de red; sin fecha): https://developer.android.com/privacy-and-security/local-network-permission
- Apple, *App Privacy Details* (definición de "collect"; Gameplay Content; ©2026, sin fecha): https://developer.apple.com/app-store/app-privacy-details/
- Apple, *Age ratings values and definitions* (UGC como distribución amplia; Messaging and Chat; ©2026, sin fecha): https://developer.apple.com/help/app-store-connect/reference/age-ratings
- Apple, *Export compliance documentation for encryption* (tabla de cifrado del sistema, estándar y propio; declaración francesa solo con Francia; ©2026, sin fecha): https://developer.apple.com/help/app-store-connect/reference/export-compliance-documentation-for-encryption
- Apple, *Complying with Encryption Export Regulations* (`ITSAppUsesNonExemptEncryption`, librerías incluidas, informe anual de autoclasificación; ©2026): https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations
- Apple, *Overview of export compliance* (control francés de las apps de cifrado; ANSSI; ©2026): https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance
- pub.dev, `cryptography_flutter` 2.3.4 (AES-GCM y X25519 nativos en los sistemas de Apple; HMAC nativo solo en Android): https://pub.dev/packages/cryptography_flutter
- ANSSI, *Contrôle réglementaire sur la cryptographie : démarches* (declaración para suministro e importación; "grand public"; sin fecha): https://cyber.gouv.fr/reglementation/reglementation-identite-confiance-numerique/controles-reglementaires-cryptographie/controle-moyen-de-cryptologie/controle-rglementaire-cryptographie-demarches/ ; Decreto 2007-663 (❓ anexos no leídos; Légifrance devolvió 403): https://www.legifrance.gouv.fr/loda/id/JORFTEXT000000615568
- BIS (EE. UU.), *5A002.a.1–a.5* (criterio de función principal; Nota 3; sin fecha): https://www.bis.gov/learn-support/encryption-controls/5a002-a.1-a.5 ; *Mass market* (informe anual de autoclasificación de 740.17(b)(1); sin fecha): https://www.bis.gov/learn-support/encryption-controls/mass-market
- Reino Unido, *Notice to exporters 2018/07: guidance on the Cryptography Note* (03/04/2018): https://www.gov.uk/government/publications/notice-to-exporters-201807-guidance-on-the-cryptography-note/notice-to-exporters-201807-guidance-on-the-cryptography-note
- UE, Reglamento (UE) 2021/821, versión consolidada (❓ texto del anexo I no leído; sustituido por el Reglamento Delegado 2025/2003, DO L de 14/11/2025): https://eur-lex.europa.eu/eli/reg/2021/821/2025-11-15/eng ; resumen de las guías de la Comisión: https://sanctionsnews.bakermckenzie.com/?p=660
- Documentos del proyecto: `docs/research/cumplimiento_datos_multidispositivo.md` (02/12/2026), `docs/COMPLIANCE.md` (#5, #12), `docs/store/CUESTIONARIOS_EDAD.md` (fila 14), D29 y D31 de `docs/decisions.md`.
