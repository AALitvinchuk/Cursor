# VPS Reverse Proxy Setup

Этот проект настраивает VPS как точку входа для всех ваших устройств через реверс-прокси на базе Traefik.

## Структура проекта

```
.
├── docker-compose.yml      # Основная конфигурация Docker Compose
├── traefik/
│   ├── traefik.yml        # Основная конфигурация Traefik
│   ├── dynamic.yml       # Динамическая конфигурация
│   └── certificates/     # Директория для SSL сертификатов (создается автоматически)
├── services/              # Конфигурации для ваших сервисов
├── add_new_machine/       # Скрипт добавления новых машин
│   └── add-machine.ps1   # Автоматическое добавление машины (ключ + конфиг)
├── secure_new_machine/    # Скрипт защиты новой машины
│   └── secure-machine.sh # Безопасная настройка с гарантией SSH доступа
├── ssh-config            # Шаблон SSH конфигурации
├── connect-vps.ps1       # Скрипт настройки SSH (Windows)
├── connect-vps.sh        # Скрипт настройки SSH (Linux/Mac)
├── setup.sh              # Скрипт автоматической настройки
├── add-device.sh         # Скрипт для добавления нового устройства
└── setup-ssh.md          # Инструкция по настройке SSH
```

## Требования

- Docker и Docker Compose установлены на VPS
- Домен, указывающий на IP вашего VPS (для SSL сертификатов)
- Порты 80 и 443 открыты в firewall
- SSH доступ к VPS

## 🔒 Безопасность VPS

**ВАЖНО:** Перед настройкой реверс-прокси настоятельно рекомендуется настроить безопасность VPS!

📖 **Подробный план безопасности:** [README-SECURITY.md](README-SECURITY.md)

**Быстрый старт:**
1. Создайте резервную копию SSH ключей: `.\backup-ssh-keys.ps1` ✅ (уже сделано)
2. Следуйте инструкциям в [README-SECURITY.md](README-SECURITY.md)

**Основные меры:**
- ✅ Резервное копирование SSH ключей
- ✅ Настройка SSH (отключение паролей, только ключи)
- ✅ Настройка Firewall (UFW)
- ✅ Установка Fail2Ban (защита от брутфорса)
- ✅ Автоматические обновления безопасности

## Настройка SSH подключения

SSH конфигурация для VPS уже настроена:
- **Host**: `vps` или `TokugawaIeyasu`
- **IP**: `151.245.137.69`
- **User**: `root` (проверьте, возможно нужно изменить на `ubuntu`)

### Быстрая проверка подключения

**Windows:**
```powershell
.\test-connection.ps1
```

Или вручную:
```powershell
ssh vps
```

**Примечание**: Если используется другой пользователь (например, `ubuntu`), отредактируйте `C:\Users\ВашеИмя\.ssh\config` и измените `User root` на нужное значение.

### Дополнительная настройка

Если нужно пересоздать конфигурацию:

**Windows:**
```powershell
.\add-vps-config.ps1
```

**Linux/Mac:**
```bash
chmod +x connect-vps.sh
./connect-vps.sh
```

Подробная инструкция: [setup-ssh.md](setup-ssh.md)

## Быстрый старт

### Автоматическая настройка (рекомендуется)

1. **Клонируйте или скопируйте проект на ваш VPS**

2. **Настройте email в `traefik/traefik.yml`**
   ```yaml
   certificatesResolvers:
     letsencrypt:
       acme:
         email: your-email@example.com  # Замените на ваш email
   ```

3. **Запустите скрипт настройки**
   ```bash
   chmod +x setup.sh
   ./setup.sh
   ```

### Ручная настройка

1. **Клонируйте или скопируйте проект на ваш VPS**

2. **Настройте email в `traefik/traefik.yml`**

3. **Создайте директорию для сертификатов**
   ```bash
   mkdir -p traefik/certificates
   chmod 600 traefik/certificates
   ```

4. **Запустите Traefik**
   ```bash
   docker-compose up -d
   ```

5. **Проверьте статус**
   ```bash
   docker-compose ps
   docker-compose logs traefik
   ```

## Добавление нового устройства/сервиса

### Использование скрипта (рекомендуется)

```bash
chmod +x add-device.sh
./add-device.sh <имя-устройства> <домен> <порт>
```

Пример:
```bash
./add-device.sh raspberry-pi home.yourdomain.com 8080
```

Скрипт создаст конфигурационный файл, который нужно будет отредактировать (заменить образ на нужный) и запустить.

### Ручное добавление

Создайте файл в директории `services/` с конфигурацией вашего сервиса. Пример:

```yaml
# services/my-device.yml
version: '3.8'

services:
  my-device:
    image: your-image:tag
    container_name: my-device
    restart: unless-stopped
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.my-device.rule=Host(`device.yourdomain.com`)"
      - "traefik.http.routers.my-device.entrypoints=websecure"
      - "traefik.http.routers.my-device.tls.certresolver=letsencrypt"
      - "traefik.http.services.my-device.loadbalancer.server.port=8080"
      - "traefik.docker.network=proxy-network"
    networks:
      - proxy-network

networks:
  proxy-network:
    external: true
```

Затем добавьте сервис в основной `docker-compose.yml` или запустите отдельно:

```bash
docker-compose -f docker-compose.yml -f services/my-device.yml up -d
```

## Доступ к устройствам

После настройки DNS записей, ваши устройства будут доступны по:
- `https://device1.yourdomain.com`
- `https://device2.yourdomain.com`
- и т.д.

## Безопасность

- Traefik автоматически получает SSL сертификаты через Let's Encrypt
- Все HTTP запросы перенаправляются на HTTPS
- Используются современные TLS настройки
- Rate limiting включен по умолчанию

## Мониторинг

Traefik Dashboard доступен по адресу: `https://traefik.yourdomain.com` (после настройки DNS)

## Полезные команды

```bash
# Просмотр логов
docker-compose logs -f traefik

# Перезапуск Traefik
docker-compose restart traefik

# Остановка всех сервисов
docker-compose down

# Обновление Traefik
docker-compose pull traefik
docker-compose up -d traefik
```

## Настройка Firewall

Убедитесь, что порты открыты:

```bash
# UFW (Ubuntu)
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Firewalld (CentOS/RHEL)
sudo firewall-cmd --permanent --add-service=http
sudo firewall-cmd --permanent --add-service=https
sudo firewall-cmd --reload
```

## Поддержка

При возникновении проблем проверьте:
1. Логи Traefik: `docker-compose logs traefik`
2. DNS записи указывают на IP VPS
3. Порты 80 и 443 открыты
4. Email в конфигурации указан правильно

