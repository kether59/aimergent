# AIMERGENT — Script d'exécution des tests (PowerShell)
# Usage depuis la racine du dépôt : powershell -File tests/run_tests.ps1
#
# Recherche l'exécutable Godot 4.x console dans les emplacements courants.
# Variable d'environnement GODOT_EXE prioritaire si définie.
# Propage le code de sortie de Godot (0 = tous les tests passés, 1 = échec(s)).

$ErrorActionPreference = "Stop"

$GodotExecutable = $null

# Priorité : variable d'environnement GODOT_EXE
if ($env:GODOT_EXE -and (Test-Path $env:GODOT_EXE)) {
    $GodotExecutable = $env:GODOT_EXE
}

# Emplacements courants (Godot 4.8 d'abord, puis 4.7)
if (-not $GodotExecutable) {
    $SearchPaths = @(
        "D:\godot\Godot_v4.8-stable_win64_console.exe",
        "D:\godot\Godot_v4.7.2-stable_win64_console.exe",
        "C:\Users\test\.ziva\engines\godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe",
        "C:\Users\test\.ziva\engines\godot\4.7.2\Godot.exe",
        "C:\Program Files\Godot\Godot_v4.8-stable_win64_console.exe",
        "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe"
    )
    foreach ($p in $SearchPaths) {
        if (Test-Path $p) {
            $GodotExecutable = $p
            break
        }
    }
}

if (-not $GodotExecutable) {
    Write-Error "Aucun exécutable Godot console trouvé. Définissez GODOT_EXE ou placez l'exécutable dans un emplacement connu."
    exit 1
}

$ProjectDir = Split-Path -Parent $PSScriptRoot

Write-Host "Godot executable: $GodotExecutable" -ForegroundColor Cyan
Write-Host "Project directory: $ProjectDir" -ForegroundColor Cyan
Write-Host "Running headless tests..." -ForegroundColor Cyan

# Exécution headless : le runner SceneTree retourne 0 (succès) ou 1 (échec)
& $GodotExecutable --headless --path "$ProjectDir" --script "res://tests/test_runner_main.gd"
$exitCode = $LASTEXITCODE

if ($exitCode -eq 0) {
    Write-Host "TOUS LES TESTS ONT RÉUSSI (code de sortie: $exitCode)" -ForegroundColor Green
} else {
    Write-Host "ÉCHEC DES TESTS (code de sortie: $exitCode)" -ForegroundColor Red
}

exit $exitCode