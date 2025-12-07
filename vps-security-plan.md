# План защиты VPS (TokugawaIeyasu)

## ⚠️ ВАЖНЫЕ ПРЕДУПРЕЖДЕНИЯ

1. **НЕ МЕНЯЙТЕ SSH ПОРТ** - это может заблокировать доступ
2. **СОХРАНИТЕ SSH КЛЮЧИ** - сделайте резервную копию перед началом
3. **ТЕСТИРУЙТЕ КАЖДЫЙ ШАГ** - проверяйте подключение после каждого изменения
4. **РАБОТАЙТЕ В ОДНОМ SSH СЕАНСЕ** - оставьте одно подключение открытым на случай проблем

---

## Этап 0: Подготовка и резервное копирование (ОБЯЗАТЕЛЬНО!)

### 0.1 Резервное копирование SSH ключей

**На локальной машине (Windows):**
```powershell
# Создать резервную копию ключей
$backupDir = "$env:USERPROFILE\ssh-backup-$(Get-Date -Format 'yyyy-MM-dd')"
New-Item -ItemType Directory -Path $backupDir -Force
Copy-Item "$env:USERPROFILE\.ssh\id_ed25519*" -Destination $backupDir
Copy-Item "$env:USERPROFILE\.ssh\config" -Destination $backupDir
Write-Host "Backup created at: $backupDir"
```

**На VPS:**
```bash
# Создать резервную копию authorized_keys
mkdir -p ~/ssh-backup
cp ~/.ssh/authorized_keys ~/ssh-backup/authorized_keys.backup
chmod 600 ~/ssh-backup/authorized_keys.backup
```

### 0.2 Проверка текущего доступа

```bash
# Убедитесь, что можете подключиться
ssh vps "echo 'Connection OK'"
```

### 0.3 Открыть второй SSH сеанс

**ВАЖНО:** Оставьте одно SSH подключение открытым на время настройки безопасности!

---

## Этап 1: Базовая безопасность SSH (БЕЗОПАСНО)

### 1.1 Обновление системы

```bash
ssh vps
sudo apt update
sudo apt upgrade -y
```

**Проверка:** После обновления переподключитесь и убедитесь, что доступ работает.

### 1.2 Настройка SSH конфигурации

```bash
# Создать резервную копию конфига SSH
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

# Редактировать конфигурацию
sudo nano /etc/ssh/sshd_config
```

**Изменить/добавить следующие параметры:**

```bash
# Отключить вход по паролю (только ключи)
PasswordAuthentication no
PubkeyAuthentication yes

# Отключить root вход по паролю (если используете root)
PermitRootLogin prohibit-password  # или 'yes' если используете root с ключом

# Ограничить попытки входа
MaxAuthTries 3
MaxSessions 2

# Отключить пустые пароли
PermitEmptyPasswords no

# Отключить X11 forwarding (если не нужен)
X11Forwarding no

# Включить протокол 2
Protocol 2
```

**ВАЖНО:** НЕ МЕНЯЙТЕ:
- `Port 22` - оставьте как есть
- `ListenAddress` - не трогайте

### 1.3 Применить изменения SSH

```bash
# Проверить конфигурацию на ошибки
sudo sshd -t

# Если проверка прошла успешно, перезагрузить SSH
sudo systemctl restart sshd

# НЕ ЗАКРЫВАЙТЕ ТЕКУЩИЙ SSH СЕАНС!
# Откройте НОВОЕ окно терминала и проверьте подключение
```

**Проверка в новом окне:**
```bash
ssh vps "echo 'SSH config test OK'"
```

Если подключение работает - можно закрыть старый сеанс.

---

## Этап 2: Настройка Firewall (UFW) - ОСТОРОЖНО!

### 2.1 Установка UFW

```bash
ssh vps
sudo apt install ufw -y
```

### 2.2 Настройка правил ДО включения

**КРИТИЧЕСКИ ВАЖНО:** Настройте правила ПЕРЕД включением firewall!

```bash
# Разрешить SSH (ОБЯЗАТЕЛЬНО ПЕРВЫМ!)
sudo ufw allow 22/tcp comment 'SSH'

# Разрешить HTTP/HTTPS для реверс-прокси
sudo ufw allow 80/tcp comment 'HTTP'
sudo ufw allow 443/tcp comment 'HTTPS'

# Если используете vless (обычно порт 443 или другой)
# sudo ufw allow YOUR_VLESS_PORT/tcp comment 'VLESS'

# Разрешить исходящие соединения
sudo ufw default allow outgoing

# Запретить входящие по умолчанию
sudo ufw default deny incoming
```

### 2.3 Проверка правил перед включением

```bash
# Просмотреть все правила
sudo ufw show added

# Должны быть видны:
# - 22/tcp (SSH)
# - 80/tcp (HTTP)
# - 443/tcp (HTTPS)
```

### 2.4 Включение firewall (только после проверки!)

```bash
# Включить firewall
sudo ufw enable

# Проверка статуса
sudo ufw status verbose
```

**Проверка подключения:**
```bash
# В НОВОМ терминале проверьте SSH подключение
ssh vps "echo 'Firewall test OK'"
```

### 2.5 Если что-то пошло не так

```bash
# Отключить firewall (если заблокировали себя)
sudo ufw disable

# Или через консоль VPS (если есть доступ)
```

---

## Этап 3: Fail2Ban - защита от брутфорса

### 3.1 Установка Fail2Ban

```bash
ssh vps
sudo apt install fail2ban -y
```

### 3.2 Настройка Fail2Ban

```bash
# Создать локальную конфигурацию
sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local

# Редактировать конфигурацию
sudo nano /etc/fail2ban/jail.local
```

**Настройки для SSH:**

```ini
[sshd]
enabled = true
port = 22
filter = sshd
logpath = /var/log/auth.log
maxretry = 5
bantime = 3600
findtime = 600
```

### 3.3 Запуск Fail2Ban

```bash
# Перезапустить fail2ban
sudo systemctl restart fail2ban
sudo systemctl enable fail2ban

# Проверка статуса
sudo fail2ban-client status sshd
```

---

## Этап 4: Дополнительные меры безопасности

### 4.1 Отключение неиспользуемых сервисов

```bash
# Просмотреть активные сервисы
sudo systemctl list-units --type=service --state=running

# Отключить неиспользуемые (примеры, НЕ отключайте ssh!)
# sudo systemctl stop service-name
# sudo systemctl disable service-name
```

### 4.2 Настройка автоматических обновлений безопасности

```bash
# Установить unattended-upgrades
sudo apt install unattended-upgrades -y

# Настроить
sudo dpkg-reconfigure -plow unattended-upgrades

# Проверка
sudo systemctl status unattended-upgrades
```

### 4.3 Настройка логирования

```bash
# Проверить логи SSH
sudo tail -f /var/log/auth.log

# Настроить ротацию логов (обычно уже настроено)
sudo nano /etc/logrotate.d/rsyslog
```

---

## Этап 5: Мониторинг и проверка

### 5.1 Скрипт проверки безопасности

Создать на VPS:

```bash
cat > ~/security-check.sh << 'EOF'
#!/bin/bash
echo "=== Security Check ==="
echo "SSH Status:"
sudo systemctl status ssh | grep Active
echo ""
echo "UFW Status:"
sudo ufw status
echo ""
echo "Fail2Ban Status:"
sudo fail2ban-client status sshd
echo ""
echo "Recent SSH connections:"
sudo tail -20 /var/log/auth.log | grep ssh
EOF

chmod +x ~/security-check.sh
```

### 5.2 Регулярные проверки

```bash
# Запускать раз в неделю
~/security-check.sh
```

---

## Этап 6: Резервное копирование конфигураций

### 6.1 Сохранение важных конфигов

```bash
# Создать директорию для бэкапов
mkdir -p ~/vps-backup/configs

# Скопировать важные конфиги
sudo cp /etc/ssh/sshd_config ~/vps-backup/configs/
sudo cp /etc/fail2ban/jail.local ~/vps-backup/configs/
sudo ufw status > ~/vps-backup/configs/ufw-rules.txt

# Создать архив
tar -czf ~/vps-backup-$(date +%Y%m%d).tar.gz ~/vps-backup/
```

---

## Чеклист безопасности

- [ ] Резервная копия SSH ключей создана
- [ ] Система обновлена
- [ ] SSH настроен (пароли отключены)
- [ ] SSH перезапущен и протестирован
- [ ] UFW правила настроены
- [ ] UFW включен и протестирован
- [ ] Fail2Ban установлен и работает
- [ ] Автообновления настроены
- [ ] Конфигурации сохранены в бэкап

---

## Что НЕ делать

❌ НЕ менять SSH порт  
❌ НЕ блокировать порт 22 в firewall  
❌ НЕ удалять SSH ключи  
❌ НЕ отключать SSH сервис  
❌ НЕ применять изменения без тестирования  

---

## Если что-то пошло не так

### Заблокировали SSH доступ:

1. Используйте консоль VPS провайдера (если доступна)
2. Или временно отключите firewall через консоль:
   ```bash
   sudo ufw disable
   ```

### Потеряли SSH ключ:

1. Используйте резервную копию
2. Или создайте новый ключ и добавьте через консоль VPS

---

## Полезные команды

```bash
# Проверка активных SSH подключений
sudo netstat -tnpa | grep 'ESTABLISHED.*sshd'

# Просмотр попыток входа
sudo grep "Failed password" /var/log/auth.log | tail -20

# Проверка заблокированных IP
sudo fail2ban-client status sshd

# Разблокировать IP (если случайно заблокировали себя)
sudo fail2ban-client set sshd unbanip YOUR_IP
```

