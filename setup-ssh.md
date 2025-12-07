# Настройка SSH подключения к VPS

## Быстрая настройка

### Windows (PowerShell)

1. **Запустите скрипт настройки:**
   ```powershell
   .\connect-vps.ps1
   ```

2. **Отредактируйте SSH config:**
   Откройте файл `C:\Users\ВашеИмя\.ssh\config` и укажите:
   - `HostName` - IP адрес или домен вашего VPS
   - `User` - имя пользователя на VPS (обычно `root` или `ubuntu`)
   - `IdentityFile` - путь к вашему SSH ключу

3. **Подключитесь:**
   ```powershell
   ssh vps
   ```

### Linux/Mac

1. **Запустите скрипт настройки:**
   ```bash
   chmod +x connect-vps.sh
   ./connect-vps.sh
   ```

2. **Отредактируйте SSH config:**
   Откройте файл `~/.ssh/config` и укажите параметры VPS

3. **Подключитесь:**
   ```bash
   ssh vps
   ```

## Ручная настройка

### 1. Создайте SSH ключ (если его нет)

**Windows:**
```powershell
ssh-keygen -t rsa -b 4096 -C "your_email@example.com"
# Сохраните в: C:\Users\ВашеИмя\.ssh\id_rsa
```

**Linux/Mac:**
```bash
ssh-keygen -t rsa -b 4096 -C "your_email@example.com"
# Сохраните в: ~/.ssh/id_rsa
```

### 2. Скопируйте ключ на VPS

**Windows:**
```powershell
type $env:USERPROFILE\.ssh\id_rsa.pub | ssh root@YOUR_VPS_IP "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"
```

**Linux/Mac:**
```bash
ssh-copy-id root@YOUR_VPS_IP
# или
cat ~/.ssh/id_rsa.pub | ssh root@YOUR_VPS_IP "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"
```

### 3. Добавьте конфигурацию в SSH config

Скопируйте содержимое файла `ssh-config` в ваш `~/.ssh/config` (Linux/Mac) или `C:\Users\ВашеИмя\.ssh\config` (Windows) и заполните:

- `HostName` - IP или домен VPS
- `User` - имя пользователя (обычно `root` или `ubuntu`)
- `IdentityFile` - путь к приватному ключу

### 4. Подключитесь

```bash
ssh vps
```

## Проверка подключения

После настройки проверьте:

```bash
# Подключение по имени
ssh vps

# Проверка конфигурации
ssh -T vps "echo 'Connection successful!'"

# Копирование файлов
scp file.txt vps:/path/to/destination/
```

## Устранение проблем

### Ошибка "Permission denied"

1. Проверьте права на ключ:
   ```bash
   chmod 600 ~/.ssh/id_rsa
   chmod 644 ~/.ssh/id_rsa.pub
   ```

2. Проверьте права на VPS:
   ```bash
   ssh vps "chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys"
   ```

### Ошибка "Host key verification failed"

Удалите старый ключ хоста:
```bash
ssh-keygen -R YOUR_VPS_IP
```

### Проблемы с путями в Windows

В Windows используйте полные пути:
```
IdentityFile C:\Users\ВашеИмя\.ssh\id_rsa
```

## Дополнительные опции

В файле `ssh-config` можно настроить:

- `Port` - порт SSH (по умолчанию 22)
- `ForwardAgent` - пересылка SSH ключей
- `Compression` - сжатие данных
- `ServerAliveInterval` - интервал проверки соединения

