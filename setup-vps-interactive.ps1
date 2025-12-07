# Интерактивный скрипт настройки SSH подключения к VPS
# Использование: .\setup-vps-interactive.ps1

Write-Host "🔌 Интерактивная настройка SSH подключения к VPS" -ForegroundColor Cyan
Write-Host ""

# Запрос информации о VPS
$vpsIP = Read-Host "Введите IP адрес или домен вашего VPS"
$vpsUser = Read-Host "Введите имя пользователя на VPS (обычно root или ubuntu)" 
$sshPort = Read-Host "Введите SSH порт (по умолчанию 22, нажмите Enter для значения по умолчанию)"
if ([string]::IsNullOrWhiteSpace($sshPort)) {
    $sshPort = "22"
}

# Проверка существования SSH ключа
$defaultKeyPath = "$env:USERPROFILE\.ssh\id_rsa"
$keyPath = Read-Host "Путь к SSH приватному ключу (Enter для $defaultKeyPath)"
if ([string]::IsNullOrWhiteSpace($keyPath)) {
    $keyPath = $defaultKeyPath
}

# Проверка существования ключа
if (-not (Test-Path $keyPath)) {
    Write-Host "⚠️  SSH ключ не найден по пути: $keyPath" -ForegroundColor Yellow
    $createKey = Read-Host "Создать новый SSH ключ? (y/n)"
    if ($createKey -eq "y" -or $createKey -eq "Y") {
        $email = Read-Host "Введите ваш email для SSH ключа"
        ssh-keygen -t rsa -b 4096 -C $email -f $keyPath
        Write-Host "✅ SSH ключ создан!" -ForegroundColor Green
    } else {
        Write-Host "❌ Продолжение невозможно без SSH ключа" -ForegroundColor Red
        exit 1
    }
}

# Настройка SSH директории
$SSH_DIR = "$env:USERPROFILE\.ssh"
$SSH_CONFIG = "$SSH_DIR\config"

if (-not (Test-Path $SSH_DIR)) {
    Write-Host "📁 Создание директории $SSH_DIR..." -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $SSH_DIR -Force | Out-Null
}

# Проверка существования конфигурации
$configContent = Get-Content $SSH_CONFIG -ErrorAction SilentlyContinue
if ($configContent -match "Host vps") {
    Write-Host "⚠️  Конфигурация 'vps' уже существует" -ForegroundColor Yellow
    $overwrite = Read-Host "Перезаписать? (y/n)"
    if ($overwrite -ne "y" -and $overwrite -ne "Y") {
        Write-Host "Отмена операции" -ForegroundColor Gray
        exit 0
    }
    # Удаляем старую конфигурацию
    $newContent = @()
    $skip = $false
    foreach ($line in $configContent) {
        if ($line -match "^Host vps$") {
            $skip = $true
        } elseif ($skip -and ($line -match "^Host " -or $line.Trim() -eq "")) {
            $skip = $false
            if ($line.Trim() -ne "") {
                $newContent += $line
            }
        } elseif (-not $skip) {
            $newContent += $line
        }
    }
    $newContent | Set-Content $SSH_CONFIG
}

# Добавление новой конфигурации
Write-Host "➕ Добавление конфигурации VPS..." -ForegroundColor Yellow

$config = @"
Host vps
    HostName $vpsIP
    User $vpsUser
    Port $sshPort
    IdentityFile $keyPath
    ServerAliveInterval 60
    ServerAliveCountMax 3
    ForwardAgent yes

"@

Add-Content -Path $SSH_CONFIG -Value $config

Write-Host "✅ Конфигурация добавлена!" -ForegroundColor Green
Write-Host ""

# Предложение скопировать ключ на VPS
Write-Host "📋 Следующий шаг: скопировать SSH ключ на VPS" -ForegroundColor Cyan
$copyKey = Read-Host "Скопировать публичный ключ на VPS сейчас? (y/n)"

if ($copyKey -eq "y" -or $copyKey -eq "Y") {
    $pubKeyPath = $keyPath + ".pub"
    if (Test-Path $pubKeyPath) {
        Write-Host "📤 Копирование ключа на VPS..." -ForegroundColor Yellow
        $pubKey = Get-Content $pubKeyPath
        $pubKey | ssh "$vpsUser@$vpsIP" "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
        Write-Host "✅ Ключ скопирован!" -ForegroundColor Green
    } else {
        Write-Host "⚠️  Публичный ключ не найден: $pubKeyPath" -ForegroundColor Yellow
        Write-Host "Скопируйте ключ вручную:" -ForegroundColor Gray
        Write-Host "  type $pubKeyPath | ssh $vpsUser@$vpsIP `"mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys`"" -ForegroundColor Gray
    }
}

Write-Host ""
Write-Host "🎉 Настройка завершена!" -ForegroundColor Green
Write-Host ""
Write-Host "📋 Теперь вы можете подключаться командой:" -ForegroundColor Cyan
Write-Host "   ssh vps" -ForegroundColor White
Write-Host ""
Write-Host "Для проверки подключения:" -ForegroundColor Gray
Write-Host "   ssh vps 'echo Connection successful!'" -ForegroundColor Gray

