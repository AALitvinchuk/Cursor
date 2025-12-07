# PowerShell скрипт для настройки SSH подключения к VPS
# Использование: .\connect-vps.ps1

$SSH_DIR = "$env:USERPROFILE\.ssh"
$SSH_CONFIG = "$SSH_DIR\config"
$PROJECT_SSH_CONFIG = Join-Path $PSScriptRoot "ssh-config"

Write-Host "🔌 Настройка SSH подключения к VPS..." -ForegroundColor Cyan

# Проверка существования SSH директории
if (-not (Test-Path $SSH_DIR)) {
    Write-Host "📁 Создание директории $SSH_DIR..." -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $SSH_DIR -Force | Out-Null
    icacls $SSH_DIR /inheritance:r | Out-Null
}

# Проверка существования config файла
if (-not (Test-Path $SSH_CONFIG)) {
    Write-Host "📝 Создание SSH config файла..." -ForegroundColor Yellow
    New-Item -ItemType File -Path $SSH_CONFIG -Force | Out-Null
}

# Проверка, есть ли уже конфигурация VPS
$configContent = Get-Content $SSH_CONFIG -ErrorAction SilentlyContinue
if ($configContent -notmatch "Host vps") {
    Write-Host "➕ Добавление конфигурации VPS в SSH config..." -ForegroundColor Yellow
    
    # Читаем шаблон и добавляем в config
    $template = Get-Content $PROJECT_SSH_CONFIG | Where-Object { $_ -notmatch "^#" -and $_.Trim() -ne "" }
    Add-Content -Path $SSH_CONFIG -Value ""
    Add-Content -Path $SSH_CONFIG -Value $template
    
    Write-Host "✅ Конфигурация добавлена!" -ForegroundColor Green
    Write-Host ""
    Write-Host "⚠️  ВАЖНО: Отредактируйте $SSH_CONFIG и укажите:" -ForegroundColor Yellow
    Write-Host "   - HostName (IP или домен вашего VPS)"
    Write-Host "   - User (ваше имя пользователя на VPS)"
    Write-Host "   - IdentityFile (путь к вашему SSH ключу, например: C:\Users\$env:USERNAME\.ssh\id_rsa)"
} else {
    Write-Host "ℹ️  Конфигурация VPS уже существует в $SSH_CONFIG" -ForegroundColor Blue
}

Write-Host ""
Write-Host "📋 Для подключения используйте:" -ForegroundColor Cyan
Write-Host "   ssh vps"
Write-Host ""
Write-Host "Или отредактируйте ssh-config и используйте:" -ForegroundColor Gray
Write-Host "   ssh -F ssh-config vps"

