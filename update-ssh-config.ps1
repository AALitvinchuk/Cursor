# Script to update SSH config with correct key path
# Usage: .\update-ssh-config.ps1

$SSH_CONFIG = "$env:USERPROFILE\.ssh\config"
$keyPath = "$env:USERPROFILE\.ssh\id_ed25519"

Write-Host "Updating SSH config..." -ForegroundColor Cyan

if (-not (Test-Path $SSH_CONFIG)) {
    Write-Host "SSH config file not found!" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $keyPath)) {
    Write-Host "SSH key not found at: $keyPath" -ForegroundColor Red
    exit 1
}

# Read config
$lines = Get-Content $SSH_CONFIG
$newLines = @()
$inVpsHost = $false
$hasIdentityFile = $false

for ($i = 0; $i -lt $lines.Length; $i++) {
    $line = $lines[$i]
    
    # Check if this is a VPS host line
    if ($line -match "^Host\s+(vps|TokugawaIeyasu|Tokugawa_Ieyasu)") {
        $inVpsHost = $true
        $hasIdentityFile = $false
        $newLines += $line
    }
    # Check if we're leaving VPS host block
    elseif ($inVpsHost -and ($line -match "^Host\s+" -or ($line.Trim() -eq "" -and $i + 1 -lt $lines.Length -and $lines[$i + 1] -match "^Host\s+"))) {
        # Add IdentityFile if it wasn't found
        if (-not $hasIdentityFile) {
            $newLines += "    IdentityFile $keyPath"
        }
        $inVpsHost = $false
        $newLines += $line
    }
    # Check if this is IdentityFile line
    elseif ($inVpsHost -and $line -match "^\s+IdentityFile\s+") {
        $hasIdentityFile = $true
        $newLines += "    IdentityFile $keyPath"
    }
    else {
        $newLines += $line
    }
}

# Handle case where VPS host is at the end
if ($inVpsHost -and -not $hasIdentityFile) {
    $newLines += "    IdentityFile $keyPath"
}

# Write back
$newLines | Set-Content $SSH_CONFIG

Write-Host "SSH config updated!" -ForegroundColor Green
Write-Host ""
Write-Host "Current VPS configuration:" -ForegroundColor Cyan
Get-Content $SSH_CONFIG

