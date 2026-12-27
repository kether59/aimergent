# AIMERGENT — Script d'exécution des tests (PowerShell)
# Usage depuis la racine du dépôt : powershell -ExecutionPolicy Bypass -File tests/run_tests.ps1
# Chemin Godot configurable : paramètre -GodotExe ou variable d'environnement GODOT_EXE.
#
# Ordre de résolution de l'exécutable Godot console :
#   1. Paramètre -GodotExe
#   2. Variable d'environnement GODOT_EXE
#   3. Commande `godot` présente dans le PATH
#   4. Emplacements d'installation courants (repli « best effort », non requis)
#
# Le script vérifie la version réelle du moteur avant d'exécuter les tests
# (le projet déclare 4.8 dans project.godot, config/features) et refuse une
# version incompatible. Il lance les tests en mode headless et propage
# fidèlement le code de sortie de Godot (0 = succès, non nul = échec).

param(
    [string]$GodotExe = ""
)

$ErrorActionPreference = "Stop"

$ResolvedExe = $null

# 1. Paramètre explicite
if ($GodotExe -ne "" -and (Test-Path $GodotExe)) {
    $ResolvedExe = $GodotExe
}

# 2. Variable d'environnement GODOT_EXE
if (-not $ResolvedExe -and $env:GODOT_EXE -and (Test-Path $env:GODOT_EXE)) {
    $ResolvedExe = $env:GODOT_EXE
}

# 3. Commande `godot` dans le PATH
if (-not $ResolvedExe) {
    $cmd = Get-Command -Name "godot" -ErrorAction SilentlyContinue
    if ($cmd) {
        $ResolvedExe = $cmd.Path
    }
}

# 4. Emplacements d'installation courants (repli, non requis)
if (-not $ResolvedExe) {
    $SearchPaths = @(
        "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.8-stable_win64_console.exe",
        "$env:ProgramFiles\Godot\Godot_v4.8-stable_win64_console.exe",
        "D:\godot\Godot_v4.8-stable_win64_console.exe"
    )
    foreach ($p in $SearchPaths) {
        if ($p -and (Test-Path $p)) {
            $ResolvedExe = $p
            break
        }
    }
}

if (-not $ResolvedExe) {
    Write-Error "Aucun exécutable Godot console trouvé. Passez -GodotExe, définissez GODOT_EXE, ou placez Godot 4.8 dans le PATH."
    exit 1
}

$ProjectDir = Split-Path -Parent $PSScriptRoot

# Vérification de la version réelle du moteur avant exécution.
$VersionOutput = (& $ResolvedExe --version | Out-String).Trim()
if (-not ($VersionOutput -match "^4\.8")) {
    Write-Error "Version Godot incompatible : '$VersionOutput'. Le projet déclare 4.8 (project.godot config/features)."
    exit 1
}

Write-Host "Godot executable : $ResolvedExe" -ForegroundColor Cyan
Write-Host "Godot version    : $VersionOutput" -ForegroundColor Cyan
Write-Host "Project directory: $ProjectDir" -ForegroundColor Cyan
Write-Host "Running headless tests..." -ForegroundColor Cyan

# Exécution headless : le runner SceneTree retourne 0 (succès) ou 1 (échec).
# Pas de redirection 2>&1 : les erreurs Godot s'affichent naturellement.
& $ResolvedExe --headless --path "$ProjectDir" --script "res://tests/test_runner_main.gd"
$exitCode = $LASTEXITCODE

if ($exitCode -eq 0) {
    Write-Host "TOUS LES TESTS ONT RÉUSSI (code de sortie : $exitCode)" -ForegroundColor Green
} else {
    Write-Host "ÉCHEC DES TESTS (code de sortie : $exitCode)" -ForegroundColor Red
}

exit $exitCode