# Script to add VPS configuration to SSH config
# Usage: .\add-vps-config.ps1

$SSH_DIR = "$env:USERPROFILE\.ssh"
$SSH_CONFIG = "$SSH_DIR\config"

Write-Host "Adding VPS configuration to SSH config..." -ForegroundColor Cyan

# Create .ssh directory if it doesn't exist
if (-not (Test-Path $SSH_DIR)) {
    Write-Host "Creating directory $SSH_DIR..." -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $SSH_DIR -Force | Out-Null
}

# Create config file if it doesn't exist
if (-not (Test-Path $SSH_CONFIG)) {
    Write-Host "Creating SSH config file..." -ForegroundColor Yellow
    New-Item -ItemType File -Path $SSH_CONFIG -Force | Out-Null
}

# Check if configuration already exists
$configContent = Get-Content $SSH_CONFIG -ErrorAction SilentlyContinue
$hasVpsConfig = $false

if ($configContent) {
    foreach ($line in $configContent) {
        if ($line -match "^Host\s+(vps|TokugawaIeyasu)") {
            $hasVpsConfig = $true
            break
        }
    }
}

if ($hasVpsConfig) {
    Write-Host "VPS configuration already exists in $SSH_CONFIG" -ForegroundColor Yellow
    Write-Host "Open the file and check settings manually" -ForegroundColor Gray
} else {
    # Add configuration
    $vpsConfig = @"

Host vps TokugawaIeyasu
    HostName 151.245.137.69
    User root
    Port 22
    IdentityFile $env:USERPROFILE\.ssh\id_rsa
    ServerAliveInterval 60
    ServerAliveCountMax 3
    ForwardAgent yes

"@

    Add-Content -Path $SSH_CONFIG -Value $vpsConfig
    Write-Host "VPS configuration added to $SSH_CONFIG" -ForegroundColor Green
    Write-Host ""
    Write-Host "Connection parameters:" -ForegroundColor Cyan
    Write-Host "   Host: vps or TokugawaIeyasu" -ForegroundColor White
    Write-Host "   IP: 151.245.137.69" -ForegroundColor White
    Write-Host "   User: root" -ForegroundColor White
    Write-Host ""
    Write-Host "IMPORTANT: Check the username!" -ForegroundColor Yellow
    Write-Host "   If VPS uses different user (e.g., ubuntu)," -ForegroundColor Gray
    Write-Host "   edit $SSH_CONFIG and change 'User root' to correct value" -ForegroundColor Gray
}

Write-Host ""
Write-Host "To connect use:" -ForegroundColor Cyan
Write-Host "   ssh vps" -ForegroundColor White
Write-Host "   or" -ForegroundColor Gray
Write-Host "   ssh TokugawaIeyasu" -ForegroundColor White
