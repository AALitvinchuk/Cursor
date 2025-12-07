# Script to test SSH connection to VPS
# Usage: .\test-connection.ps1

Write-Host "Testing SSH connection to VPS..." -ForegroundColor Cyan
Write-Host ""

# Remove old host key if exists
Write-Host "Removing old host key from known_hosts..." -ForegroundColor Yellow
ssh-keygen -R 151.245.137.69 2>&1 | Out-Null

Write-Host ""
Write-Host "Attempting to connect..." -ForegroundColor Yellow
Write-Host "You may be prompted to accept the host key (type 'yes')" -ForegroundColor Gray
Write-Host ""

# Try to connect
ssh -o StrictHostKeyChecking=accept-new vps "echo 'Connection successful!'; uname -a"

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "Connection test passed!" -ForegroundColor Green
    Write-Host ""
    Write-Host "You can now use:" -ForegroundColor Cyan
    Write-Host "   ssh vps" -ForegroundColor White
    Write-Host "   or" -ForegroundColor Gray
    Write-Host "   ssh TokugawaIeyasu" -ForegroundColor White
} else {
    Write-Host ""
    Write-Host "Connection failed. Possible issues:" -ForegroundColor Red
    Write-Host "   1. Wrong username (check if it's 'root' or 'ubuntu')" -ForegroundColor Yellow
    Write-Host "   2. SSH key not authorized on VPS" -ForegroundColor Yellow
    Write-Host "   3. Firewall blocking connection" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "To fix username, edit: $env:USERPROFILE\.ssh\config" -ForegroundColor Gray
}

