# Скрипт добавления новой машины в Cursor
# Генерирует SSH ключ, копирует на машину, добавляет в конфиги
# Usage: .\add-machine.ps1

param(
    [string]$MachineName = "",
    [string]$HostName = "",
    [string]$User = "",
    [int]$Port = 22,
    [string]$KeyType = "ed25519"
)

$ErrorActionPreference = "Continue"

# Цвета
$GREEN = "Green"
$YELLOW = "Yellow"
$RED = "Red"
$CYAN = "Cyan"

function Write-ColorOutput {
    param([string]$Message, [string]$Color = "White")
    Write-Host $Message -ForegroundColor $Color
}

Write-ColorOutput "==========================================" $CYAN
Write-ColorOutput "  Add New Machine to Cursor" $CYAN
Write-ColorOutput "==========================================" $CYAN
Write-Host ""

# Проверка SSH директории
$SSH_DIR = "$env:USERPROFILE\.ssh"
if (-not (Test-Path $SSH_DIR)) {
    Write-ColorOutput "Creating SSH directory..." $YELLOW
    New-Item -ItemType Directory -Path $SSH_DIR -Force | Out-Null
    icacls $SSH_DIR /inheritance:r | Out-Null
}

# Запрос данных о машине
if ([string]::IsNullOrWhiteSpace($MachineName)) {
    $MachineName = Read-Host "Enter machine name (e.g., raspberry-pi, home-server)"
    if ([string]::IsNullOrWhiteSpace($MachineName)) {
        Write-ColorOutput "Machine name is required!" $RED
        exit 1
    }
}

if ([string]::IsNullOrWhiteSpace($HostName)) {
    $HostName = Read-Host "Enter hostname or IP address"
    if ([string]::IsNullOrWhiteSpace($HostName)) {
        Write-ColorOutput "Hostname is required!" $RED
        exit 1
    }
}

if ([string]::IsNullOrWhiteSpace($User)) {
    $User = Read-Host "Enter username (default: root)"
    if ([string]::IsNullOrWhiteSpace($User)) {
        $User = "root"
    }
}

if ($Port -eq 22) {
    $portInput = Read-Host "Enter SSH port (default: 22)"
    if (-not [string]::IsNullOrWhiteSpace($portInput)) {
        try {
            $Port = [int]$portInput
        } catch {
            Write-ColorOutput "Invalid port, using default 22" $YELLOW
            $Port = 22
        }
    }
}

# Пути к ключам
$PrivateKeyPath = "$SSH_DIR\id_$($KeyType)_$MachineName"
$PublicKeyPath = "$PrivateKeyPath.pub"

# Проверка существования ключа
if (Test-Path $PrivateKeyPath) {
    Write-ColorOutput "SSH key already exists for this machine: $PrivateKeyPath" $YELLOW
    $overwrite = Read-Host "Overwrite? (y/n)"
    if ($overwrite -ne "y" -and $overwrite -ne "Y") {
        Write-ColorOutput "Using existing key..." $YELLOW
    } else {
        Remove-Item $PrivateKeyPath -Force -ErrorAction SilentlyContinue
        Remove-Item $PublicKeyPath -Force -ErrorAction SilentlyContinue
    }
}

# Генерация SSH ключа
if (-not (Test-Path $PrivateKeyPath)) {
    Write-ColorOutput "Generating SSH key ($KeyType)..." $CYAN
    Write-ColorOutput "Key will be saved to: $PrivateKeyPath" $YELLOW
    
    $comment = "$MachineName@$HostName"
    
    # Генерация ключа
    Write-Host "Generating key (this may take a moment)..." -ForegroundColor Gray
    if ($KeyType -eq "ed25519") {
        $keygenResult = ssh-keygen -t ed25519 -f $PrivateKeyPath -C $comment -N '""' 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-ColorOutput "Failed to generate key: $keygenResult" $RED
            exit 1
        }
    } elseif ($KeyType -eq "rsa") {
        $keygenResult = ssh-keygen -t rsa -b 4096 -f $PrivateKeyPath -C $comment -N '""' 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-ColorOutput "Failed to generate key: $keygenResult" $RED
            exit 1
        }
    } else {
        Write-ColorOutput "Unsupported key type: $KeyType" $RED
        exit 1
    }
    
    if (Test-Path $PrivateKeyPath) {
        Write-ColorOutput "✓ SSH key generated successfully" $GREEN
    } else {
        Write-ColorOutput "✗ Failed to generate SSH key" $RED
        exit 1
    }
} else {
    Write-ColorOutput "Using existing SSH key" $YELLOW
}

# Копирование ключа на удаленную машину
Write-Host ""
Write-ColorOutput "Copying SSH key to remote machine..." $CYAN
Write-ColorOutput "You will be prompted for password (if password auth is enabled)" $YELLOW
Write-Host ""

# Попытка скопировать ключ
$publicKeyContent = Get-Content $PublicKeyPath -Raw

# Метод 1: ssh-copy-id (если доступен)
$copySuccess = $false

# Проверка доступности ssh-copy-id
$sshCopyIdAvailable = Get-Command ssh-copy-id -ErrorAction SilentlyContinue

if ($sshCopyIdAvailable) {
    Write-ColorOutput "Using ssh-copy-id..." $YELLOW
    try {
        $sshCopyIdCmd = "ssh-copy-id -i `"$PublicKeyPath`" -p $Port $User@$HostName"
        Invoke-Expression $sshCopyIdCmd 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $copySuccess = $true
            Write-ColorOutput "✓ Key copied using ssh-copy-id" $GREEN
        }
    } catch {
        Write-ColorOutput "ssh-copy-id failed, trying manual method..." $YELLOW
    }
}

# Метод 2: Ручное копирование через SSH
if (-not $copySuccess) {
    Write-ColorOutput "Copying key manually via SSH..." $YELLOW
    
    # Экранировать публичный ключ для безопасной передачи
    $escapedKey = $publicKeyContent.Trim().Replace("'", "'\''")
    
    # Создать команду для копирования
    $copyCommand = "mkdir -p ~/.ssh && chmod 700 ~/.ssh && echo '$escapedKey' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys && echo 'SUCCESS'"
    
    Write-ColorOutput "Connecting to $User@$HostName:$Port..." $CYAN
    Write-ColorOutput "You may be prompted to accept host key and enter password" $YELLOW
    Write-Host ""
    
    # Попытка подключения и копирования
    $connectionString = if ($Port -eq 22) { "$User@$HostName" } else { "-p $Port $User@$HostName" }
    
    $result = ssh -o StrictHostKeyChecking=accept-new $connectionString $copyCommand 2>&1
    
    if ($LASTEXITCODE -eq 0 -or ($result -match "SUCCESS")) {
        $copySuccess = $true
        Write-ColorOutput "✓ Key copied successfully" $GREEN
    } else {
        Write-ColorOutput "⚠ Automatic key copy failed" $YELLOW
        Write-ColorOutput "Error output: $result" -ForegroundColor Gray
        Write-Host ""
        Write-ColorOutput "You can copy the key manually:" $YELLOW
        Write-Host ""
        Write-ColorOutput "Option 1: Use the public key below" $CYAN
        Write-Host $publicKeyContent
        Write-Host ""
        Write-ColorOutput "Option 2: Run this command on the remote machine:" $CYAN
        Write-Host "  mkdir -p ~/.ssh && chmod 700 ~/.ssh" -ForegroundColor White
        Write-Host "  echo '$($publicKeyContent.Trim())' >> ~/.ssh/authorized_keys" -ForegroundColor White
        Write-Host "  chmod 600 ~/.ssh/authorized_keys" -ForegroundColor White
        Write-Host ""
    }
}

# Тестирование подключения
Write-Host ""
Write-ColorOutput "Testing SSH connection..." $CYAN

try {
    $testResult = ssh -i $PrivateKeyPath -p $Port -o ConnectTimeout=5 -o BatchMode=yes "$User@$HostName" "echo 'Connection test successful'" 2>&1
    
    if ($LASTEXITCODE -eq 0) {
        Write-ColorOutput "✓ SSH connection test successful!" $GREEN
    } else {
        Write-ColorOutput "⚠ Connection test failed, but key may be copied" $YELLOW
        Write-ColorOutput "Try connecting manually: ssh -i $PrivateKeyPath -p $Port $User@$HostName" $YELLOW
    }
} catch {
    Write-ColorOutput "⚠ Could not test connection automatically" $YELLOW
}

# Добавление в SSH config
Write-Host ""
Write-ColorOutput "Adding to SSH config..." $CYAN

$SSH_CONFIG = "$SSH_DIR\config"

# Создать config если не существует
if (-not (Test-Path $SSH_CONFIG)) {
    New-Item -ItemType File -Path $SSH_CONFIG -Force | Out-Null
}

# Проверка существования записи
$configContent = Get-Content $SSH_CONFIG -ErrorAction SilentlyContinue
$hostExists = $false

if ($configContent) {
    foreach ($line in $configContent) {
        if ($line -match "^Host\s+$MachineName\b") {
            $hostExists = $true
            break
        }
    }
}

$shouldOverwrite = $false
if ($hostExists) {
    Write-ColorOutput "Host '$MachineName' already exists in SSH config" $YELLOW
    $overwrite = Read-Host "Overwrite? (y/n)"
    if ($overwrite -eq "y" -or $overwrite -eq "Y") {
        $shouldOverwrite = $true
        # Удалить старую запись
        $newContent = @()
        $skip = $false
        foreach ($line in $configContent) {
            if ($line -match "^Host\s+$MachineName\b") {
                $skip = $true
            } elseif ($skip -and ($line -match "^Host\s+" -or ($line.Trim() -eq "" -and $newContent.Count -gt 0 -and $newContent[-1].Trim() -eq ""))) {
                $skip = $false
                if ($line.Trim() -ne "") {
                    $newContent += $line
                }
            } elseif (-not $skip) {
                $newContent += $line
            }
        }
        $newContent | Set-Content $SSH_CONFIG -Encoding UTF8
        $configContent = Get-Content $SSH_CONFIG -ErrorAction SilentlyContinue
    } else {
        Write-ColorOutput "Skipping SSH config update" $YELLOW
    }
}

# Добавить новую запись
if (-not $hostExists -or $shouldOverwrite) {
    $newHostConfig = @"

Host $MachineName
    HostName $HostName
    User $User
    Port $Port
    IdentityFile $PrivateKeyPath
    ServerAliveInterval 60
    ServerAliveCountMax 3
    ForwardAgent yes

"@

    Add-Content -Path $SSH_CONFIG -Value $newHostConfig -Encoding UTF8
    Write-ColorOutput "✓ Added to SSH config" $GREEN
}

# Финальная проверка
Write-Host ""
Write-ColorOutput "==========================================" $CYAN
Write-ColorOutput "  Setup Complete!" $GREEN
Write-ColorOutput "==========================================" $CYAN
Write-Host ""
Write-ColorOutput "Machine: $MachineName" $CYAN
Write-ColorOutput "Host: $HostName:$Port" $CYAN
Write-ColorOutput "User: $User" $CYAN
Write-ColorOutput "Key: $PrivateKeyPath" $CYAN
Write-Host ""
Write-ColorOutput "To connect, use:" $CYAN
Write-Host "  ssh $MachineName" -ForegroundColor White
Write-Host ""
Write-ColorOutput "Or test connection:" $CYAN
Write-Host "  ssh $MachineName 'echo Connection OK'" -ForegroundColor White
Write-Host ""

# Показать публичный ключ на случай ручного копирования
if (-not $copySuccess) {
    Write-Host ""
    Write-ColorOutput "If key was not copied automatically, use this public key:" $YELLOW
    Write-Host ""
    Get-Content $PublicKeyPath
    Write-Host ""
    Write-ColorOutput "Add it to: $User@$HostName:~/.ssh/authorized_keys" $YELLOW
}

