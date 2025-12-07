# Быстрый старт

## Шаг 1: Настройка SSH подключения к VPS

### Windows (PowerShell)

Запустите интерактивный скрипт:
```powershell
.\setup-vps-interactive.ps1
```

Скрипт запросит:
- IP адрес или домен вашего VPS
- Имя пользователя (обычно `root` или `ubuntu`)
- SSH порт (по умолчанию 22)
- Путь к SSH ключу

После настройки проверьте подключение:
```powershell
ssh vps
```

## Шаг 2: Подготовка VPS

Подключитесь к VPS и установите необходимые компоненты:

```bash
ssh vps

# Обновление системы
sudo apt update && sudo apt upgrade -y

# Установка Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Установка Docker Compose
sudo apt install docker-compose-plugin -y

# Добавление пользователя в группу docker
sudo usermod -aG docker $USER
# Выйдите и войдите снова для применения изменений

# Проверка установки
docker --version
docker compose version
```

## Шаг 3: Копирование проекта на VPS

С вашего локального компьютера:

```powershell
# Создайте директорию на VPS
ssh vps "mkdir -p ~/reverse-proxy"

# Скопируйте файлы
scp -r docker-compose.yml traefik services vps:~/reverse-proxy/
```

Или клонируйте репозиторий прямо на VPS:
```bash
ssh vps
git clone <ваш-репозиторий> ~/reverse-proxy
cd ~/reverse-proxy
```

## Шаг 4: Настройка Traefik

1. Отредактируйте `traefik/traefik.yml` и укажите ваш email:
   ```yaml
   certificatesResolvers:
     letsencrypt:
       acme:
         email: your-email@example.com
   ```

2. Создайте директорию для сертификатов:
   ```bash
   ssh vps "mkdir -p ~/reverse-proxy/traefik/certificates && chmod 600 ~/reverse-proxy/traefik/certificates"
   ```

## Шаг 5: Запуск Traefik

```bash
ssh vps "cd ~/reverse-proxy && docker compose up -d"
```

Проверьте статус:
```bash
ssh vps "cd ~/reverse-proxy && docker compose ps"
ssh vps "cd ~/reverse-proxy && docker compose logs traefik"
```

## Шаг 6: Настройка DNS

Настройте DNS записи для ваших доменов:
- `A` запись: `traefik.yourdomain.com` → IP вашего VPS
- `A` запись: `*.yourdomain.com` → IP вашего VPS (для поддоменов)

## Готово! 🎉

Теперь ваш VPS готов принимать подключения от ваших устройств через реверс-прокси.

Для добавления нового устройства используйте:
```bash
.\add-device.sh <имя-устройства> <домен> <порт>
```

Или создайте конфигурацию вручную в директории `services/`.

