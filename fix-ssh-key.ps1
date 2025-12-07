# Script to fix SSH key path in config
# Usage: .\fix-ssh-key.ps1

$SSH_CONFIG = "$env:USERPROFILE\.ssh\config"

Write-Host "Fixing SSH key path in config..." -ForegroundColor Cyan

if (-not (Test-Path $SSH_CONFIG)) {
    Write-Host "SSH config file not found!" -ForegroundColor Red
    exit 1
}

# Check what keys exist
$ed25519Key = "$env:USERPROFILE\.ssh\id_ed25519"
$rsaKey = "$env:USERPROFILE\.ssh\id_rsa"

$keyToUse = $null
if (Test-Path $ed25519Key) {
    $keyToUse = $ed25519Key
    Write-Host "Found id_ed25519 key, will use it" -ForegroundColor Green
} elseif (Test-Path $rsaKey) {
    $keyToUse = $rsaKey
    Write-Host "Found id_rsa key, will use it" -ForegroundColor Green
} else {
    Write-Host "No SSH keys found!" -ForegroundColor Red
    exit 1
}

# Read config line by line and update
$lines = Get-Content $SSH_CONFIG
$newLines = @()
$inVpsHost = $false

foreach ($line in $lines) {
    if ($line -match "^Host\s+(vps|TokugawaIeyasu|Tokugawa_Ieyasu)") {
        $inVpsHost = $true
        $newLines += $line
    } elseif ($inVpsHost -and $line -match "^\s+IdentityFile\s+") {
        $newLines += "    IdentityFile $keyToUse"
    } elseif ($inVpsHost -and ($line -match "^Host\s+" -or ($line.Trim() -eq "" -and $newLines[-1].Trim() -eq ""))) {
        $inVpsHost = $false
        $newLines += $line
    } else {
        $newLines += $line
    }
}

# Write back
$newLines | Set-Content $SSH_CONFIG

Write-Host "SSH config updated!" -ForegroundColor Green
Write-Host ""
Write-Host "Updated config for VPS hosts:" -ForegroundColor Cyan
Get-Content $SSH_CONFIG | Select-String -Pattern "Host|IdentityFile" -Context 0,1
