param(
    [ValidateSet("status", "install", "remove")]
    [string]$Action = "status",

    [string[]]$Modules = @("all"),

    [string]$TargetModDir = ""
)

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$OptRoot = Join-Path $RepoRoot "optional_ck3_patches"
if ([string]::IsNullOrWhiteSpace($TargetModDir)) {
    $TargetModDir = $RepoRoot
}
$TargetFx = Join-Path $TargetModDir "gfx\FX"

$Map = [ordered]@{
    "B1" = @{
        Dir   = "B1_portrait_court"
        Label = "B1 Portrait & Royal Court (portrait.shader, court_scene.shader)"
        Files = @("jomini\portrait.shader", "court_scene.shader")
    }
    "B2" = @{
        Dir   = "B2_map_fast_pbr"
        Label = "B2 Map Fast-PBR (pdxmesh.shader)"
        Files = @("pdxmesh.shader")
    }
    "B3" = @{
        Dir   = "B3_water_optics"
        Label = "B3 Water & River Optics (pdxwater.shader, river_surface.shader)"
        Files = @("pdxwater.shader", "river_surface.shader")
    }
    "B4" = @{
        Dir   = "B4_chromatic_bloom"
        Label = "B4 Chromatic Portrait & HDR Bloom (gui_portrait.shader, downsample.shader)"
        Files = @("jomini\gui_portrait.shader", "jomini\downsample.shader")
    }
}

$Selected = @()
foreach ($tok in $Modules) {
    foreach ($part in ($tok -split ",")) {
        $k = $part.Trim().ToUpperInvariant()
        if ($k -eq "ALL") {
            $Selected = @("B1", "B2", "B3", "B4")
        } elseif ($k -eq "B1-B3") {
            $Selected += @("B1", "B2", "B3")
        } elseif ($Map.Contains($k)) {
            $Selected += $k
        } else {
            Write-Host "Unknown module '$part'. Valid values: B1, B2, B3, B4, B1-B3, all" -ForegroundColor Red
            exit 1
        }
    }
}
$Selected = $Selected | Select-Object -Unique

if ($Action -eq "status") {
    Write-Host "=== MaLiang Shader v8.0 Optional CK3 Patches Status ($TargetModDir) ==="
    foreach ($k in $Map.Keys) {
        $m = $Map[$k]
        $present = 0
        foreach ($rel in $m.Files) {
            if (Test-Path (Join-Path $TargetFx $rel)) { $present++ }
        }
        $state = if ($present -eq $m.Files.Count) { "INSTALLED" } elseif ($present -eq 0) { "NOT INSTALLED" } else { "PARTIAL ($present/$($m.Files.Count))" }
        $color = if ($state -eq "INSTALLED") { "Green" } elseif ($state -eq "NOT INSTALLED") { "DarkGray" } else { "Yellow" }
        Write-Host ("  [{0,-13}] {1}" -f $state, $m.Label) -ForegroundColor $color
    }
    exit 0
}

if ($Action -eq "install") {
    foreach ($k in $Selected) {
        $m = $Map[$k]
        foreach ($rel in $m.Files) {
            $src = Join-Path (Join-Path $OptRoot $m.Dir) ("gfx\FX\" + $rel)
            $dst = Join-Path $TargetFx $rel
            if (-not (Test-Path $src)) {
                Write-Host "  [MISSING SOURCE] $src" -ForegroundColor Red
                exit 1
            }
            New-Item -ItemType Directory -Force -Path (Split-Path $dst -Parent) | Out-Null
            Copy-Item -Force $src $dst
            Write-Host "  [INSTALLED $k] gfx/FX/$rel" -ForegroundColor Green
        }
    }
    Write-Host "Done. Track A core (maliang/maliang_user_config.fxh + maliang_vanilla_core.fxh) must be present in this mod or loaded before it." -ForegroundColor Cyan
    exit 0
}

if ($Action -eq "remove") {
    foreach ($k in $Selected) {
        $m = $Map[$k]
        foreach ($rel in $m.Files) {
            $dst = Join-Path $TargetFx $rel
            if (Test-Path $dst) {
                Remove-Item -Force $dst
                Write-Host "  [REMOVED   $k] gfx/FX/$rel" -ForegroundColor Yellow
            }
        }
    }
    $jom = Join-Path $TargetFx "jomini"
    if ((Test-Path $jom) -and -not (Get-ChildItem $jom -Force)) {
        Remove-Item $jom
    }
    Write-Host "Removed selected optional overrides. Track A core remains 100% intact." -ForegroundColor Cyan
    exit 0
}
