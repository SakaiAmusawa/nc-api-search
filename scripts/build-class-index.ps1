# Build a class → JAR index for NC Cloud home
# Usage: .\build-class-index.ps1 [-HomePath D:\ruike_home] [-OutputPath .\class-index.txt]
# One-time run takes ~10-20 minutes for 11,000+ JARs.
# Then search with: Select-String -Pattern "ClassName" class-index.txt

param(
    [string]$HomePath = "D:\ruike_home",
    [string]$OutputPath = ".\class-index.txt"
)

$ErrorActionPreference = "Continue"
$startTime = Get-Date
$totalJars = 0
$totalClasses = 0

Write-Host "Building class index from: $HomePath" -ForegroundColor Cyan
Write-Host "Output: $OutputPath" -ForegroundColor Cyan
Write-Host "This will take ~10-20 minutes for ~11,000 JARs..." -ForegroundColor Yellow
Write-Host ""

# Remove existing index
if (Test-Path $OutputPath) { Remove-Item $OutputPath }

# Collect all JARs first
Write-Host "[1/2] Finding all JAR files..." -ForegroundColor Cyan
$allJars = @(Get-ChildItem -Path $HomePath -Recurse -Filter "*.jar" -ErrorAction SilentlyContinue)
$totalJars = $allJars.Count
Write-Host "  Found $totalJars JAR files" -ForegroundColor Green

# Process JARs and write to index
Write-Host "[2/2] Extracting class lists from JARs..." -ForegroundColor Cyan
$processed = 0
$progressInterval = [Math]::Max(1, [Math]::Floor($totalJars / 100))

$stream = [System.IO.StreamWriter]::new($OutputPath, $false, [System.Text.Encoding]::UTF8)

foreach ($jar in $allJars) {
    try {
        # List .class entries from JAR (just the central directory, no decompression)
        $entries = & jar tf $jar.FullName 2>$null | Where-Object { $_ -like "*.class" }
        foreach ($entry in $entries) {
            $stream.WriteLine("$entry`t$($jar.FullName)")
            $totalClasses++
        }
    } catch {
        # Skip corrupted JARs
    }

    $processed++
    if ($processed % $progressInterval -eq 0) {
        $pct = [Math]::Round($processed / $totalJars * 100, 1)
        $elapsed = (Get-Date) - $startTime
        Write-Host "  ${pct}% ($processed/$totalJars) - ${totalClasses} classes indexed - elapsed: $($elapsed.ToString('hh\:mm\:ss'))"
    }
}

$stream.Close()

$totalTime = (Get-Date) - $startTime
Write-Host ""
Write-Host "Done!" -ForegroundColor Green
Write-Host "  Total JARs:   $totalJars" -ForegroundColor Green
Write-Host "  Total classes: $totalClasses" -ForegroundColor Green
Write-Host "  Time:          $($totalTime.ToString('hh\:mm\:ss'))" -ForegroundColor Green
Write-Host "  Index size:    $([Math]::Round((Get-Item $OutputPath).Length / 1MB, 1)) MB" -ForegroundColor Green
Write-Host ""
Write-Host "To search: Select-String -Pattern 'MyClass' $OutputPath" -ForegroundColor Cyan
Write-Host "Or in IDE: Ctrl+Shift+F and search the index file" -ForegroundColor Cyan
