# NC Cloud Class Search Tool
# Usage: .\nc-search.ps1 -Search "BillQuery"
#        .\nc-search.ps1 -Search "sender" -CaseSensitive
#        .\nc-search.ps1 -Search "SCM" -GroupByModule
#        .\nc-search.ps1 -Search "insertVO" -Method

param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$Search,

    [string]$IndexFile = ".\nc-class-index.txt",

    [switch]$CaseSensitive,
    [switch]$GroupByModule,
    [switch]$Method
)

if (-not (Test-Path $IndexFile)) {
    Write-Host "Error: Index file not found: $IndexFile" -ForegroundColor Red
    Write-Host "Build it first: .\build-class-index.ps1" -ForegroundColor Yellow
    exit 1
}

$opts = [System.StringComparison]::Ordinal
if (-not $CaseSensitive) { $opts = [System.StringComparison]::OrdinalIgnoreCase }

Write-Host "Searching: '$Search'" -ForegroundColor Cyan
Write-Host ""

$startTime = Get-Date
$lines = @(Get-Content $IndexFile | Where-Object {
    (-not $_.StartsWith('#')) -and $_.Length -gt 0 -and
    $_.IndexOf($Search, $opts) -ge 0
})

if ($Method) {
    # For method search, also try javap on matching classes
    Write-Host "Found $($lines.Count) matching classes. Extracting method signatures..." -ForegroundColor Yellow
    $methodResults = @()
    $checked = 0
    foreach ($line in $lines) {
        $parts = $line -split "`t"
        $className = $parts[0]
        $jarRelPath = $parts[1]
        $jarFullPath = "D:\ruike_home\$jarRelPath"

        if (Test-Path $jarFullPath) {
            try {
                $sig = & javap -public -classpath $jarFullPath $className 2>$null | Select-String -Pattern $Search -SimpleMatch
                if ($sig) {
                    $methodResults += "=== $className ==="
                    $methodResults += "  JAR: $jarRelPath"
                    foreach ($s in $sig) { $methodResults += "  $($s.Line.Trim())" }
                    $methodResults += ""
                }
            } catch {}
        }
        $checked++
        if ($checked % 50 -eq 0) { Write-Host "  Checked $checked/$($lines.Count)..." }
    }
    Write-Host ""
    Write-Host "===== Method Signature Results =====" -ForegroundColor Green
    $methodResults | ForEach-Object { Write-Host $_ }
} else {
    # Class-level search (instant)
    if ($GroupByModule) {
        # Group results by module
        $groups = $lines | ForEach-Object {
            $parts = $_ -split "`t"
            $jar = $parts[1]
            $mod = if ($jar -match 'modules\\([^\\]+)\\') { $matches[1] }
                   elseif ($jar -match 'external') { 'external' }
                   elseif ($jar -match '^lib\\') { 'lib' }
                   else { 'other' }
            [PSCustomObject]@{ Module = $mod; Class = $parts[0]; Jar = $jar }
        } | Group-Object Module | Sort-Object Count -Descending

        foreach ($g in $groups) {
            Write-Host "--- $($g.Name) ($($g.Count) matches) ---" -ForegroundColor Yellow
            $g.Group | Select-Object -First 20 | ForEach-Object {
                Write-Host "  $($_.Class)" -ForegroundColor White
                Write-Host "    -> $($_.Jar)" -ForegroundColor Gray
            }
            if ($g.Count -gt 20) { Write-Host "  ... and $($g.Count - 20) more" -ForegroundColor Gray }
            Write-Host ""
        }
    } else {
        # Flat list
        Write-Host "Found $($lines.Count) matches:" -ForegroundColor Green
        Write-Host ""
        $lines | Select-Object -First 50 | ForEach-Object {
            $parts = $_ -split "`t"
            Write-Host "  $($parts[0])" -ForegroundColor White
            Write-Host "    -> $($parts[1])" -ForegroundColor Gray
        }
        if ($lines.Count -gt 50) {
            Write-Host "  ... and $($lines.Count - 50) more (use -GroupByModule for grouped view)" -ForegroundColor Gray
        }
    }
}

$totalTime = (Get-Date) - $startTime
Write-Host ""
Write-Host "Time: $($totalTime.TotalMilliseconds)ms" -ForegroundColor Gray
