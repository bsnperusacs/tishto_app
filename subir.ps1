# Script interactivo para subir a Firebase App Distribution

# Pregunta el mensaje de release
$mensaje = Read-Host "Ingresa el texto para releaseNotes"

# Pregunta la versión (para renombrar el APK)
$version = Read-Host "Ingresa el número de versión"

Write-Host "Compilando y subiendo a Firebase con releaseNotes: $mensaje - V.$version"

# Ir a la carpeta android antes de ejecutar gradlew
Push-Location "$PSScriptRoot\android"

# Compilar APK release
& .\gradlew.bat assembleRelease

# Ruta del APK generado
$apkPath = "$PSScriptRoot\app\build\outputs\apk\release\app-release.apk"

# Nuevo nombre con versión estática
$customPath = "$PSScriptRoot\app\build\outputs\apk\release\tishto_admin_$version.apk"

# Renombrar siempre (reemplaza si ya existe)
Copy-Item $apkPath $customPath -Force

# 🚀 Subir a Firebase con releaseNotes
$releaseNotes = "-PreleaseNotes=$mensaje - V.$version"
& .\gradlew.bat appDistributionUploadRelease $releaseNotes

# Regresar a la carpeta original
Pop-Location
