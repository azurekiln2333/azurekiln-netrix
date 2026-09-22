param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$FlutterArguments
)

$projectRoot = Split-Path -Parent $PSScriptRoot
$nativeProject = Join-Path $projectRoot 'netrix_ohos'
$compatibilityPath = Join-Path $projectRoot 'ohos'

if (-not (Test-Path -LiteralPath $nativeProject -PathType Container)) {
    throw "OHOS project not found: $nativeProject"
}

$createdCompatibilityLink = $false

if (Test-Path -LiteralPath $compatibilityPath) {
    $compatibilityItem = Get-Item -LiteralPath $compatibilityPath -Force
    $nativeResolved = (Resolve-Path -LiteralPath $nativeProject).Path
    $compatibilityTarget = $compatibilityItem.Target
    if ($compatibilityTarget -is [array]) {
        $compatibilityTarget = $compatibilityTarget[0]
    }
    $compatibilityResolved = (Resolve-Path -LiteralPath $compatibilityTarget).Path

    if ($compatibilityItem.LinkType -notin @('Junction', 'SymbolicLink') -or
        $compatibilityResolved -ne $nativeResolved) {
        throw "The path '$compatibilityPath' exists and is not a compatibility link to '$nativeProject'. Remove or rename it before running this command."
    }
} else {
    New-Item -ItemType Junction -Path $compatibilityPath -Target $nativeProject | Out-Null
    $createdCompatibilityLink = $true
}

try {
    & flutter @FlutterArguments
    $flutterExitCode = $LASTEXITCODE
} finally {
    if ($createdCompatibilityLink -and (Test-Path -LiteralPath $compatibilityPath)) {
        Remove-Item -LiteralPath $compatibilityPath -Force
    }
}

exit $flutterExitCode
