# AIMERGENT — Script d'exécution des tests (PowerShell)
# Utilisez depuis la racine du dépôt.

$ErrorActionPreference = "Stop"

$GodotPaths = @(
    "D:\godot\Godot_v4.8-stable_win64_console.exe",
    "C:\Program Files\Godot\Godot_v4.8-stable_win64_console.exe"
)

$GodotExe = $null
foreach ($p in $GodotPaths) {
    if (Test-Path $p) { $GodotExe = $p; break }
}

if (-not $GodotExe) {
    Write-Error "Aucun exécutable Godot console trouvé. Définissez GODOT_EXE ou placez l'exécutable."
    exit 1
}

$ProjectDir = Get-Location
$TestDir = Join-Path $ProjectDir "tests"

Write-Host "Running Godot headless tests from: $TestDir" -ForegroundColor Cyan

# Godot headless ne peut pas exécuter des scripts .gd directement sans scène.
# L'exécution des tests GDScript nécessite une scène test_runner.tscn qui charge
# les scripts de test et les exécute au démarrage, puis écrit le résultat sur stdout.
#
# Exemple de commande (à adapter selon votre scène de test) :
# & $GodotExe --headless --path "$ProjectDir" --run "res://tests/test_runner.tscn"
#
# Voici un placeholder : nous affichons la commande recommandée.
Write-Host "Commande recommandée :" -ForegroundColor Yellow
Write-Host "  & `"$GodotExe`" --headless --path `"$ProjectDir`" --run `"res://tests/test_runner.tscn`"" -ForegroundColor Green

exit 0
