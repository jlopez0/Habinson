# Firma del AAB y subida a prueba cerrada

ID de app: `es.jlopez0.habinson` (definitivo). Todo en PowerShell. Nunca subas a git el `.jks`, `key.properties` ni las contraseñas.

## 1. Crear la clave de subida (una sola vez)

La carpeta debe quedar FUERA del repo.

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\keystores"
$keytool = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
& $keytool -genkeypair -v `
  -keystore "$env:USERPROFILE\keystores\habinson-upload.jks" `
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 `
  -alias upload `
  -dname "CN=<Tu Nombre>, O=<organizacion>, C=ES"
```

- Te pedirá la contraseña del almacén y la de la clave (pueden ser la misma). Elige una larga y guárdala en tu gestor de contraseñas.
- Ajusta `-dname` si quieres otros datos (no se muestran al público).
- Si `keytool` no está en esa ruta: `flutter doctor -v` indica el JDK, o usa `$env:JAVA_HOME\bin\keytool.exe`.

## 2. Copia de seguridad (hazla ya)

- Copia `habinson-upload.jks` y las dos contraseñas al gestor de contraseñas y a otro soporte (USB o nube privada cifrada). Alias: `upload`.
- Con Play App Signing, si pierdes la clave de subida se puede restablecer pidiéndolo a Google (tarda días), pero evítalo.

## 3. Crear `android/key.properties`

```powershell
Copy-Item android\key.properties.example android\key.properties
notepad android\key.properties
```

Rellena `storePassword`, `keyPassword`, `keyAlias=upload` y `storeFile` (ruta con `/`, p. ej. `C:/Users/<usuario>/keystores/habinson-upload.jks`). El archivo está en `.gitignore`.

Si falta `key.properties`, `flutter build appbundle --release` falla con un mensaje claro: ya no se firma el release con la clave debug.

## 4. Compilar el AAB

Antes de subir, sube la versión en `pubspec.yaml` si ya subiste un AAB con ese `+build` (Play no admite repetir versionCode). Ahora: `1.0.0+1`.

```powershell
flutter analyze
flutter test
flutter build appbundle --release --no-tree-shake-icons
```

Salida: `build\app\outputs\bundle\release\app-release.aab`.

## 5. Comprobar la firma

```powershell
$keytool = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
& $keytool -printcert -jarfile build\app\outputs\bundle\release\app-release.aab
```

Debe mostrar el certificado de tu clave de subida (el `CN=` que pusiste al crearla), NO `CN=Android Debug`. Compara la huella SHA1/SHA-256 con:

```powershell
& $keytool -list -v -keystore "$env:USERPROFILE\keystores\habinson-upload.jks" -alias upload
```

Opcional con apksigner (solo APK, no AAB):

```powershell
flutter build apk --release --no-tree-shake-icons
$bt = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" | Sort-Object Name | Select-Object -Last 1
& "$($bt.FullName)\apksigner.bat" verify --print-certs build\app\outputs\flutter-apk\app-release.apk
```

## 6. Subir a prueba cerrada en Play Console

Requiere Javier (cuenta y formularios).

1. Play Console, crea la app (si no existe): nombre, idioma español, App, Gratuita, declaraciones. El ID sale del primer AAB.
2. Completa lo obligatorio del panel (ver `CHECKLIST_GOOGLE_PLAY.md`): política de privacidad, acceso a la app, anuncios (No), clasificación de contenido (`CUESTIONARIOS_EDAD.md`), seguridad de datos, público objetivo, ficha (`ficha_es.md`).
3. Pruebas > Prueba cerrada > Crear pista (o usar la predeterminada) > Crear versión.
4. Activa Play App Signing cuando lo pida (acepta la opción recomendada: Google custodia la clave de firma y tu `.jks` es la clave de subida).
5. Sube `app-release.aab`. Nombre de versión sugerido: `1.0.0 (prueba cerrada)`; notas en `notas_version_1_0.md`.
6. Testers: crea una lista de correos o un Google Group; mensaje en `mensaje_testers.md`. Comparte el enlace de optado.
7. Revisa y despliega la versión. Verifica en Play Console que no avisa de AD_ID ni de permisos inesperados.
8. Cuentas personales nuevas: comprueba en la consola el requisito vigente de prueba cerrada (nº de testers y días) antes de pedir producción: https://support.google.com/googleplay/android-developer/answer/14151465
