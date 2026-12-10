# Arnes de pruebas en Dart puro (B1.1). `flutter test` esta bloqueado en este
# PC (Code Integrity), asi que el nucleo de la Mesa se prueba con `dart test`
# sobre una copia temporal: solo codigo sin `package:flutter`.
# Uso: powershell -File tools/dart_test_puro.ps1 [-Filtro nombre_test.dart]
param([string]$Filtro = '')
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$tmp = Join-Path $env:TEMP ('habinson_dart_puro_' + $PID)  # unico por ejecucion: varios agentes en paralelo
if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
New-Item -ItemType Directory -Force (Join-Path $tmp 'lib'), (Join-Path $tmp 'test') | Out-Null

function Copiar($rel) {
  $src = Join-Path $raiz $rel
  if (-not (Test-Path $src)) { return }
  $dst = Join-Path $tmp $rel
  New-Item -ItemType Directory -Force (Split-Path -Parent $dst) | Out-Null
  Copy-Item -Recurse -Force $src $dst
}

# Nucleo de la Mesa, salvo lo que depende de Flutter.
$mesa = Join-Path $raiz 'lib/core/mesa'
if (Test-Path $mesa) {
  $excluir = @('ui', 'mesa_controller.dart', 'mesa_flag.dart')
  Get-ChildItem $mesa | Where-Object { $excluir -notcontains $_.Name } |
    ForEach-Object { Copiar ("lib/core/mesa/" + $_.Name) }
}
foreach ($rel in @(
    'lib/core/consequences/consequences.dart',
    'lib/games/cifras/cifras_data.dart',
    'lib/games/cifras/domain',
    'lib/games/infiltrado/domain',
    'lib/games/infiltrado/mesa',
    'test/mesa')) { Copiar $rel }

@"
name: habinson
publish_to: none
environment:
  sdk: ^3.5.0
dependencies:
  cryptography: ^2.7.0
dev_dependencies:
  test: ^1.25.0
"@ | Set-Content -Encoding ascii (Join-Path $tmp 'pubspec.yaml')

# Los tests que importan Flutter (controlador de la Mesa, Riverpod) los ejecuta el CI.
Get-ChildItem (Join-Path $tmp 'test') -Recurse -Filter *.dart | Where-Object {
  [IO.File]::ReadAllText($_.FullName, [Text.Encoding]::UTF8) -match "import\s+'package:(flutter_riverpod|habinson/core/mesa/(mesa_controller|mesa_flag))"
} | Remove-Item -Force

# flutter_test -> test en los tests copiados.
Get-ChildItem (Join-Path $tmp 'test') -Recurse -Filter *.dart | ForEach-Object {
  $t = [IO.File]::ReadAllText($_.FullName, [Text.Encoding]::UTF8)
  $n = $t.Replace('package:flutter_test/flutter_test.dart', 'package:test/test.dart')
  if ($n -ne $t) { [IO.File]::WriteAllText($_.FullName, $n, (New-Object Text.UTF8Encoding($false))) }
}

Push-Location $tmp
try {
  dart pub get
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  if ($Filtro) { dart test $Filtro } else { dart test test/mesa }
  exit $LASTEXITCODE
} finally { Pop-Location; Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue }
