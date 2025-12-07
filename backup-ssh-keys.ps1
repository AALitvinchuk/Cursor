# Скрипт резервного копирования SSH ключей на Windows
# Usage: .\backup-ssh-keys.ps1

$backupDir = "$env:USERPROFILE\ssh-backup-$(Get-Date -Format 'yyyy-MM-dd-HHmmss')"

Write-Host "Creating SSH keys backup..." -ForegroundColor Cyan

# Создать директорию для бэкапа
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

# Копировать ключи
$sshDir = "$env:USERPROFILE\.ssh"
if (Test-Path $sshDir) {
    # Копировать все ключи
    Get-ChildItem $sshDir -Filter "id_*" | ForEach-Object {
        Copy-Item $_.FullName -Destination $backupDir
        Write-Host "Copied: $($_.Name)" -ForegroundColor Green
    }
    
    # Копировать config
    if (Test-Path "$sshDir\config") {
        Copy-Item "$sshDir\config" -Destination $backupDir
        Write-Host "Copied: config" -ForegroundColor Green
    }
    
    # Копировать known_hosts
    if (Test-Path "$sshDir\known_hosts") {
        Copy-Item "$sshDir\known_hosts" -Destination $backupDir
        Write-Host "Copied: known_hosts" -ForegroundColor Green
    }
    
    Write-Host ""
    Write-Host "Backup created at: $backupDir" -ForegroundColor Green
    Write-Host ""
    Write-Host "Files in backup:" -ForegroundColor Cyan
    Get-ChildItem $backupDir | Format-Table Name, Length, LastWriteTime
    
    # Создать архив
    $archivePath = "$env:USERPROFILE\ssh-backup-$(Get-Date -Format 'yyyy-MM-dd-HHmmss').zip"
    Compress-Archive -Path $backupDir -DestinationPath $archivePath -Force
    Write-Host ""
    Write-Host "Archive created: $archivePath" -ForegroundColor Green
} else {
    Write-Host "SSH directory not found: $sshDir" -ForegroundColor Red
}

Write-Host ""
Write-Host "IMPORTANT: Store this backup in a safe place!" -ForegroundColor Yellow

