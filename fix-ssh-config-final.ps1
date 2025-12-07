# Final fix for SSH config
$SSH_CONFIG = "$env:USERPROFILE\.ssh\config"
$keyPath = "$env:USERPROFILE\.ssh\id_ed25519"

$config = @"
Host Tokugawa_Ieyasu
  HostName 151.245.137.69
  User root
  IdentityFile $keyPath
Host vps TokugawaIeyasu
    HostName 151.245.137.69
    User root
    Port 22
    IdentityFile $keyPath
    ServerAliveInterval 60
    ServerAliveCountMax 3
    ForwardAgent yes

"@

$config | Set-Content $SSH_CONFIG -Encoding UTF8
Write-Host "SSH config fixed!" -ForegroundColor Green
Write-Host ""
Get-Content $SSH_CONFIG

