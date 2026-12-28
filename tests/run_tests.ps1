# AIMERGENT — Script d'exécution des tests (PowerShell)
# Usage depuis la racine du dépôt : powershell -ExecutionPolicy Bypass -File tests/run_tests.ps1
# Chemin Godot configurable : paramètre -GodotExe ou variable d'environnement GODOT_EXE.
#
# Ordre de résolution de l'exécutable Godot console (uniquement) :
#   1. Paramètre explicite -GodotExe (chemin vérifié ; introuvable → échec) ;
#   2. Variable d'environnement GODOT_EXE (chemin vérifié ; introuvable → échec) ;
#   3. Commande `godot` présente dans le PATH.
# Aucun emplacement d'installation par défaut ni chemin personnel n'est
# utilisé comme repli.
#
# Le script vérifie la version réelle du moteur avant d'exécuter les tests
# (le projet déclare 4.8 dans project.godot, config/features) et refuse une
# version incompatible. Il lance les tests en mode headless et propage
# fidèlement le code de sortie de Godot (0 = succès, non nul = échec).

param(
    [string]$GodotExe = ""
)

$ErrorActionPreference = "Continue"

$ResolvedExe = $null

# 1. Paramètre explicite : chemin vérifié ; introuvable → échec immédiat.
if ($GodotExe -ne "") {
    if (Test-Path $GodotExe) {
        $ResolvedExe = $GodotExe
    } else {
        Write-Host "Paramètre -GodotExe : chemin introuvable : $GodotExe" -ForegroundColor Red
        exit 1
    }
}

# 2. Variable d'environnement GODOT_EXE : chemin vérifié ; introuvable → échec immédiat.
if (-not $ResolvedExe -and $env:GODOT_EXE) {
    if (Test-Path $env:GODOT_EXE) {
        $ResolvedExe = $env:GODOT_EXE
    } else {
        Write-Host "Variable d'environnement GODOT_EXE : chemin introuvable : $($env:GODOT_EXE)" -ForegroundColor Red
        exit 1
    }
}

# 3. Commande `godot` dans le PATH.
if (-not $ResolvedExe) {
    $cmd = Get-Command -Name "godot" -ErrorAction SilentlyContinue
    if ($cmd) {
        $ResolvedExe = $cmd.Path
    }
}

if (-not $ResolvedExe) {
    Write-Host "Aucun exécutable Godot trouvé. Passez -GodotExe, définissez GODOT_EXE, ou placez Godot 4.8 dans le PATH." -ForegroundColor Red
    exit 1
}

# Vérification que le chemin résolu désigne un fichier exécutable (pas un répertoire).
if (-not (Test-Path $ResolvedExe -PathType Leaf)) {
    Write-Host "Le chemin Godot résolu n'est pas un fichier exécutable : $ResolvedExe" -ForegroundColor Red
    exit 1
}

$ProjectDir = Split-Path -Parent $PSScriptRoot

# Vérification de la version réelle du moteur avant exécution.
$VersionOutput = (& $ResolvedExe --version | Out-String).Trim()
if (-not ($VersionOutput -match "^4\.8")) {
    Write-Host "Version Godot incompatible : '$VersionOutput'. Le projet déclare 4.8 (project.godot config/features)." -ForegroundColor Red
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
