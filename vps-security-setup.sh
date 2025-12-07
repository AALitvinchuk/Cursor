#!/bin/bash

# Скрипт настройки безопасности VPS
# ВНИМАНИЕ: Выполняйте пошагово, проверяя каждый шаг!

set -e  # Остановка при ошибке

echo "=========================================="
echo "  VPS Security Setup Script"
echo "  TokugawaIeyasu (151.245.137.69)"
echo "=========================================="
echo ""
echo "ВАЖНО: Оставьте одно SSH подключение открытым!"
echo "Нажмите Enter для продолжения или Ctrl+C для отмены..."
read

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Функция проверки
check_ssh() {
    echo -e "${YELLOW}Проверка SSH подключения...${NC}"
    if ssh -o ConnectTimeout=5 -o BatchMode=yes localhost "echo OK" 2>/dev/null; then
        echo -e "${GREEN}✓ SSH доступен${NC}"
        return 0
    else
        echo -e "${RED}✗ SSH недоступен!${NC}"
        return 1
    fi
}

# Этап 0: Резервное копирование
echo ""
echo -e "${YELLOW}=== Этап 0: Резервное копирование ===${NC}"
echo "Создание резервных копий..."

BACKUP_DIR="$HOME/vps-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"

# Копирование SSH конфигов
if [ -f ~/.ssh/authorized_keys ]; then
    cp ~/.ssh/authorized_keys "$BACKUP_DIR/authorized_keys.backup"
    echo -e "${GREEN}✓ authorized_keys скопирован${NC}"
fi

if [ -f /etc/ssh/sshd_config ]; then
    sudo cp /etc/ssh/sshd_config "$BACKUP_DIR/sshd_config.backup"
    echo -e "${GREEN}✓ sshd_config скопирован${NC}"
fi

echo -e "${GREEN}Резервные копии созданы в: $BACKUP_DIR${NC}"
echo ""

# Этап 1: Обновление системы
echo -e "${YELLOW}=== Этап 1: Обновление системы ===${NC}"
echo "Обновление пакетов..."
sudo apt update
sudo apt upgrade -y
echo -e "${GREEN}✓ Система обновлена${NC}"
echo ""

# Проверка SSH после обновления
if ! check_ssh; then
    echo -e "${RED}ОШИБКА: SSH недоступен после обновления!${NC}"
    exit 1
fi

# Этап 2: Настройка SSH
echo -e "${YELLOW}=== Этап 2: Настройка SSH ===${NC}"
echo "Создание резервной копии sshd_config..."
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%Y%m%d)

echo "Настройка SSH параметров..."
# Создать временный файл с изменениями
TMP_CONFIG=$(mktemp)
sudo cp /etc/ssh/sshd_config "$TMP_CONFIG"

# Применить безопасные настройки
sudo sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' "$TMP_CONFIG"
sudo sed -i 's/PasswordAuthentication yes/PasswordAuthentication no/' "$TMP_CONFIG"
sudo sed -i 's/#PubkeyAuthentication yes/PubkeyAuthentication yes/' "$TMP_CONFIG"
sudo sed -i 's/PubkeyAuthentication no/PubkeyAuthentication yes/' "$TMP_CONFIG"

# Добавить/изменить другие параметры если их нет
if ! grep -q "^MaxAuthTries" "$TMP_CONFIG"; then
    echo "MaxAuthTries 3" | sudo tee -a "$TMP_CONFIG" > /dev/null
fi

if ! grep -q "^MaxSessions" "$TMP_CONFIG"; then
    echo "MaxSessions 2" | sudo tee -a "$TMP_CONFIG" > /dev/null
fi

# Проверка конфигурации
echo "Проверка SSH конфигурации..."
if sudo sshd -t -f "$TMP_CONFIG"; then
    echo -e "${GREEN}✓ Конфигурация валидна${NC}"
    sudo cp "$TMP_CONFIG" /etc/ssh/sshd_config
    rm "$TMP_CONFIG"
    
    echo "Перезапуск SSH..."
    sudo systemctl restart sshd
    sleep 2
    
    # Проверка SSH после перезапуска
    echo "Проверка SSH после перезапуска..."
    if check_ssh; then
        echo -e "${GREEN}✓ SSH работает корректно${NC}"
    else
        echo -e "${RED}ОШИБКА: SSH не работает после перезапуска!${NC}"
        echo "Восстановление из резервной копии..."
        sudo cp /etc/ssh/sshd_config.backup.$(date +%Y%m%d) /etc/ssh/sshd_config
        sudo systemctl restart sshd
        exit 1
    fi
else
    echo -e "${RED}✗ Ошибка в конфигурации SSH!${NC}"
    rm "$TMP_CONFIG"
    exit 1
fi
echo ""

# Этап 3: Установка и настройка UFW
echo -e "${YELLOW}=== Этап 3: Настройка Firewall (UFW) ===${NC}"

# Проверка установки UFW
if ! command -v ufw &> /dev/null; then
    echo "Установка UFW..."
    sudo apt install ufw -y
fi

# Сброс правил (осторожно!)
echo "Настройка правил firewall..."
sudo ufw --force reset

# Настройка правил ПЕРЕД включением
echo "Добавление правил..."
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp comment 'SSH'
sudo ufw allow 80/tcp comment 'HTTP'
sudo ufw allow 443/tcp comment 'HTTPS'

# Показать правила
echo ""
echo "Правила firewall:"
sudo ufw show added

echo ""
echo -e "${YELLOW}ВНИМАНИЕ: Сейчас будет включен firewall!${NC}"
echo "Убедитесь, что порт 22 разрешен (см. выше)"
echo "Нажмите Enter для включения или Ctrl+C для отмены..."
read

# Включение firewall
sudo ufw --force enable

echo ""
echo "Статус firewall:"
sudo ufw status verbose

echo ""
echo -e "${YELLOW}Проверьте SSH подключение в НОВОМ терминале!${NC}"
echo "Если подключение не работает, выполните: sudo ufw disable"
echo ""

# Этап 4: Установка Fail2Ban
echo -e "${YELLOW}=== Этап 4: Установка Fail2Ban ===${NC}"

if ! command -v fail2ban-client &> /dev/null; then
    echo "Установка Fail2Ban..."
    sudo apt install fail2ban -y
    
    # Настройка
    if [ ! -f /etc/fail2ban/jail.local ]; then
        sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local
    fi
    
    # Запуск
    sudo systemctl enable fail2ban
    sudo systemctl restart fail2ban
    
    echo -e "${GREEN}✓ Fail2Ban установлен и запущен${NC}"
else
    echo -e "${GREEN}✓ Fail2Ban уже установлен${NC}"
fi

# Проверка статуса
sudo fail2ban-client status sshd 2>/dev/null || echo "Fail2Ban настраивается..."

echo ""

# Этап 5: Автоматические обновления
echo -e "${YELLOW}=== Этап 5: Настройка автоматических обновлений ===${NC}"

if ! command -v unattended-upgrades &> /dev/null; then
    echo "Установка unattended-upgrades..."
    sudo apt install unattended-upgrades -y
fi

# Проверка статуса
if sudo systemctl is-active --quiet unattended-upgrades; then
    echo -e "${GREEN}✓ Автоматические обновления активны${NC}"
else
    echo -e "${YELLOW}Настройте автоматические обновления вручную:${NC}"
    echo "sudo dpkg-reconfigure -plow unattended-upgrades"
fi

echo ""

# Итоги
echo "=========================================="
echo -e "${GREEN}Настройка безопасности завершена!${NC}"
echo "=========================================="
echo ""
echo "Резервные копии: $BACKUP_DIR"
echo ""
echo "Проверьте:"
echo "  1. SSH подключение работает"
echo "  2. Firewall активен и разрешает SSH"
echo "  3. Fail2Ban работает"
echo ""
echo "Полезные команды:"
echo "  sudo ufw status          - статус firewall"
echo "  sudo fail2ban-client status sshd  - статус Fail2Ban"
echo "  ~/security-check.sh      - проверка безопасности"
echo ""

