#!/bin/bash

# Скрипт проверки безопасности VPS
# Usage: ./security-check.sh

echo "=========================================="
echo "  VPS Security Check"
echo "  TokugawaIeyasu (151.245.137.69)"
echo "=========================================="
echo ""

# Цвета
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Проверка SSH
echo "=== SSH Status ==="
if systemctl is-active --quiet ssh; then
    echo -e "${GREEN}✓ SSH service is running${NC}"
else
    echo -e "${RED}✗ SSH service is NOT running!${NC}"
fi

# Проверка конфигурации SSH
echo ""
echo "=== SSH Configuration ==="
if grep -q "PasswordAuthentication no" /etc/ssh/sshd_config 2>/dev/null; then
    echo -e "${GREEN}✓ Password authentication is disabled${NC}"
else
    echo -e "${YELLOW}⚠ Password authentication may be enabled${NC}"
fi

if grep -q "PubkeyAuthentication yes" /etc/ssh/sshd_config 2>/dev/null; then
    echo -e "${GREEN}✓ Public key authentication is enabled${NC}"
else
    echo -e "${YELLOW}⚠ Public key authentication may be disabled${NC}"
fi

# Проверка Firewall
echo ""
echo "=== Firewall (UFW) Status ==="
if command -v ufw &> /dev/null; then
    if sudo ufw status | grep -q "Status: active"; then
        echo -e "${GREEN}✓ UFW is active${NC}"
        echo ""
        echo "UFW Rules:"
        sudo ufw status numbered
    else
        echo -e "${YELLOW}⚠ UFW is not active${NC}"
    fi
else
    echo -e "${YELLOW}⚠ UFW is not installed${NC}"
fi

# Проверка Fail2Ban
echo ""
echo "=== Fail2Ban Status ==="
if command -v fail2ban-client &> /dev/null; then
    if sudo systemctl is-active --quiet fail2ban; then
        echo -e "${GREEN}✓ Fail2Ban is running${NC}"
        echo ""
        echo "Banned IPs:"
        sudo fail2ban-client status sshd 2>/dev/null | grep "Banned IP list" || echo "No banned IPs"
    else
        echo -e "${YELLOW}⚠ Fail2Ban is not running${NC}"
    fi
else
    echo -e "${YELLOW}⚠ Fail2Ban is not installed${NC}"
fi

# Проверка обновлений
echo ""
echo "=== System Updates ==="
if command -v unattended-upgrades &> /dev/null; then
    if sudo systemctl is-active --quiet unattended-upgrades; then
        echo -e "${GREEN}✓ Automatic updates are enabled${NC}"
    else
        echo -e "${YELLOW}⚠ Automatic updates are not active${NC}"
    fi
else
    echo -e "${YELLOW}⚠ Automatic updates are not configured${NC}"
fi

# Последние SSH подключения
echo ""
echo "=== Recent SSH Activity ==="
echo "Last 10 SSH connections:"
sudo tail -10 /var/log/auth.log 2>/dev/null | grep ssh | tail -5 || echo "No SSH log entries"

# Неудачные попытки входа
echo ""
echo "=== Failed Login Attempts (last 24h) ==="
sudo grep "Failed password" /var/log/auth.log 2>/dev/null | tail -5 || echo "No failed attempts"

echo ""
echo "=========================================="

