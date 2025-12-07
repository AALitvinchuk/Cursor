#!/bin/bash

# Скрипт безопасной настройки новой машины
# Гарантирует сохранение SSH доступа на всех этапах
# Usage: ./secure-machine.sh [machine-name]

# Не использовать set -e, чтобы иметь контроль над обработкой ошибок
set -u  # Только проверка неопределенных переменных

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Параметры
MACHINE_NAME="${1:-$(hostname)}"
SSH_PORT=22
BACKUP_DIR="$HOME/security-backup-$(date +%Y%m%d-%H%M%S)"

# Функции
print_header() {
    echo -e "${CYAN}=========================================="
    echo -e "  $1"
    echo -e "==========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${CYAN}ℹ $1${NC}"
}

# Функция проверки SSH подключения
test_ssh_connection() {
    local test_host="${1:-localhost}"
    local test_user="${2:-$USER}"
    local test_port="${3:-$SSH_PORT}"
    local test_key="${4:-}"
    
    print_info "Testing SSH connection to $test_user@$test_host:$test_port..."
    
    local ssh_cmd="ssh -o ConnectTimeout=5 -o BatchMode=yes -o StrictHostKeyChecking=no"
    if [ -n "$test_key" ] && [ -f "$test_key" ]; then
        ssh_cmd="$ssh_cmd -i $test_key"
    fi
    ssh_cmd="$ssh_cmd -p $test_port $test_user@$test_host \"echo 'SSH_OK'\""
    
    if eval "$ssh_cmd" 2>/dev/null; then
        print_success "SSH connection is working"
        return 0
    else
        print_warning "SSH connection test failed (this may be normal for first run)"
        return 1
    fi
}

# Функция создания резервной копии
create_backup() {
    print_header "Creating Backups"
    
    mkdir -p "$BACKUP_DIR"
    print_info "Backup directory: $BACKUP_DIR"
    
    # Резервная копия SSH конфигов
    if [ -f /etc/ssh/sshd_config ]; then
        sudo cp /etc/ssh/sshd_config "$BACKUP_DIR/sshd_config.backup"
        print_success "SSH config backed up"
    fi
    
    if [ -f ~/.ssh/authorized_keys ]; then
        cp ~/.ssh/authorized_keys "$BACKUP_DIR/authorized_keys.backup"
        print_success "authorized_keys backed up"
    fi
    
    # Резервная копия важных файлов
    if [ -f /etc/fail2ban/jail.local ]; then
        sudo cp /etc/fail2ban/jail.local "$BACKUP_DIR/jail.local.backup" 2>/dev/null || true
    fi
    
    if [ -f /etc/ufw/user.rules ]; then
        sudo cp /etc/ufw/user.rules "$BACKUP_DIR/ufw-rules.backup" 2>/dev/null || true
    fi
    
    print_success "All backups created"
    echo ""
}

# Функция обновления системы
update_system() {
    print_header "Updating System"
    
    print_info "Updating package lists..."
    sudo apt update
    
    print_info "Upgrading packages..."
    sudo apt upgrade -y
    
    print_info "Cleaning up..."
    sudo apt autoremove -y
    sudo apt autoclean
    
    print_success "System updated"
    echo ""
    
    # Проверка SSH после обновления
    if ! test_ssh_connection; then
        print_error "SSH connection failed after update!"
        print_warning "This is critical - check your connection"
        read -p "Press Enter to continue (or Ctrl+C to abort)..."
    fi
}

# Функция настройки SSH
configure_ssh() {
    print_header "Configuring SSH Security"
    
    local ssh_config="/etc/ssh/sshd_config"
    local ssh_config_backup="$BACKUP_DIR/sshd_config.backup"
    
    print_info "Creating SSH config backup..."
    sudo cp "$ssh_config" "$ssh_config_backup"
    
    print_info "Configuring SSH settings..."
    
    # Создать временный файл с изменениями
    local temp_config=$(mktemp)
    sudo cp "$ssh_config" "$temp_config"
    
    # Отключить парольную аутентификацию (только ключи)
    sudo sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' "$temp_config"
    sudo sed -i 's/PasswordAuthentication yes/PasswordAuthentication no/' "$temp_config"
    
    # Включить аутентификацию по ключам
    sudo sed -i 's/#PubkeyAuthentication yes/PubkeyAuthentication yes/' "$temp_config"
    sudo sed -i 's/PubkeyAuthentication no/PubkeyAuthentication yes/' "$temp_config"
    
    # Настройки безопасности
    if ! grep -q "^MaxAuthTries" "$temp_config"; then
        echo "MaxAuthTries 3" | sudo tee -a "$temp_config" > /dev/null
    else
        sudo sed -i 's/^MaxAuthTries.*/MaxAuthTries 3/' "$temp_config"
    fi
    
    if ! grep -q "^MaxSessions" "$temp_config"; then
        echo "MaxSessions 2" | sudo tee -a "$temp_config" > /dev/null
    else
        sudo sed -i 's/^MaxSessions.*/MaxSessions 2/' "$temp_config"
    fi
    
    # Отключить пустые пароли
    sudo sed -i 's/#PermitEmptyPasswords no/PermitEmptyPasswords no/' "$temp_config"
    sudo sed -i 's/PermitEmptyPasswords yes/PermitEmptyPasswords no/' "$temp_config"
    
    # ВАЖНО: НЕ МЕНЯЕМ ПОРТ!
    print_info "Keeping SSH port 22 (DO NOT CHANGE)"
    
    # Проверка конфигурации
    print_info "Validating SSH configuration..."
    if sudo sshd -t -f "$temp_config"; then
        print_success "SSH configuration is valid"
        
        # Применить конфигурацию
        sudo cp "$temp_config" "$ssh_config"
        rm "$temp_config"
        
        print_info "Restarting SSH service..."
        sudo systemctl restart sshd
        sleep 2
        
        # КРИТИЧЕСКАЯ ПРОВЕРКА: SSH должен работать
        print_info "Testing SSH after configuration..."
        if test_ssh_connection; then
            print_success "SSH is working correctly after configuration"
        else
            print_error "SSH connection failed after configuration!"
            print_warning "Restoring backup..."
            sudo cp "$ssh_config_backup" "$ssh_config"
            sudo systemctl restart sshd
            print_error "SSH config restored from backup"
            exit 1
        fi
    else
        print_error "SSH configuration is invalid!"
        rm "$temp_config"
        exit 1
    fi
    
    echo ""
}

# Функция настройки Firewall
configure_firewall() {
    print_header "Configuring Firewall (UFW)"
    
    # Проверка установки UFW
    if ! command -v ufw &> /dev/null; then
        print_info "Installing UFW..."
        sudo apt install ufw -y
    fi
    
    # КРИТИЧЕСКИ ВАЖНО: Настроить правила ПЕРЕД включением
    print_info "Configuring firewall rules (BEFORE enabling)..."
    
    # Сброс правил (осторожно!)
    print_warning "Resetting UFW rules..."
    sudo ufw --force reset
    
    # Настройка правил по умолчанию
    sudo ufw default deny incoming
    sudo ufw default allow outgoing
    
    # КРИТИЧЕСКИ ВАЖНО: Разрешить SSH ПЕРВЫМ!
    print_info "Allowing SSH (port $SSH_PORT) - CRITICAL!"
    sudo ufw allow "$SSH_PORT/tcp" comment 'SSH - DO NOT REMOVE'
    
    # Разрешить HTTP/HTTPS для веб-сервисов
    print_info "Allowing HTTP/HTTPS..."
    sudo ufw allow 80/tcp comment 'HTTP'
    sudo ufw allow 443/tcp comment 'HTTPS'
    
    # Показать правила перед включением
    echo ""
    print_info "Firewall rules to be applied:"
    sudo ufw show added
    echo ""
    
    # Подтверждение перед включением
    print_warning "About to enable firewall!"
    print_info "Make sure SSH port ($SSH_PORT) is in the rules above"
    read -p "Press Enter to enable firewall (or Ctrl+C to abort)..."
    
    # Включение firewall
    print_info "Enabling firewall..."
    sudo ufw --force enable
    
    # Показать статус
    echo ""
    print_info "Firewall status:"
    sudo ufw status verbose
    
    # КРИТИЧЕСКАЯ ПРОВЕРКА: SSH должен работать
    echo ""
    print_info "Testing SSH connection after firewall setup..."
    sleep 2
    
    if test_ssh_connection; then
        print_success "SSH is accessible through firewall"
    else
        print_error "SSH connection failed after firewall setup!"
        print_warning "Disabling firewall to restore access..."
        sudo ufw disable
        print_error "Firewall disabled - SSH access restored"
        print_warning "Review firewall rules and try again"
        exit 1
    fi
    
    echo ""
}

# Функция установки Fail2Ban
install_fail2ban() {
    print_header "Installing Fail2Ban"
    
    if command -v fail2ban-client &> /dev/null; then
        print_info "Fail2Ban is already installed"
    else
        print_info "Installing Fail2Ban..."
        sudo apt install fail2ban -y
    fi
    
    # Настройка Fail2Ban
    if [ ! -f /etc/fail2ban/jail.local ]; then
        print_info "Creating Fail2Ban configuration..."
        sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local
        
        # Настройка для SSH
        sudo sed -i '/^\[sshd\]/,/^\[/ {
            s/^enabled = false/enabled = true/
            /^maxretry =/ s/=.*/= 5/
            /^bantime =/ s/=.*/= 3600/
            /^findtime =/ s/=.*/= 600/
        }' /etc/fail2ban/jail.local
    else
        print_info "Fail2Ban configuration already exists"
    fi
    
    # Запуск Fail2Ban
    print_info "Starting Fail2Ban..."
    sudo systemctl enable fail2ban
    sudo systemctl restart fail2ban
    
    sleep 2
    
    # Проверка статуса
    if sudo systemctl is-active --quiet fail2ban; then
        print_success "Fail2Ban is running"
        
        # Показать статус SSH jail
        if sudo fail2ban-client status sshd &>/dev/null; then
            print_info "Fail2Ban SSH protection is active"
        fi
    else
        print_warning "Fail2Ban may not be running properly"
    fi
    
    echo ""
}

# Функция настройки автоматических обновлений
configure_auto_updates() {
    print_header "Configuring Automatic Security Updates"
    
    if ! command -v unattended-upgrades &> /dev/null; then
        print_info "Installing unattended-upgrades..."
        sudo apt install unattended-upgrades -y
    fi
    
    # Настройка
    print_info "Configuring automatic updates..."
    echo 'Unattended-Upgrade::Automatic-Reboot "false";' | sudo tee /etc/apt/apt.conf.d/50unattended-upgrades-reboot > /dev/null
    
    # Включение
    if sudo systemctl is-enabled --quiet unattended-upgrades 2>/dev/null; then
        print_success "Automatic updates are already enabled"
    else
        print_info "Enabling automatic updates..."
        sudo systemctl enable unattended-upgrades
        sudo systemctl start unattended-upgrades
        print_success "Automatic updates enabled"
    fi
    
    echo ""
}

# Функция финальной проверки
final_check() {
    print_header "Final Security Check"
    
    echo "Checking security settings..."
    echo ""
    
    # SSH
    if sudo systemctl is-active --quiet ssh; then
        print_success "SSH service is running"
    else
        print_error "SSH service is not running!"
    fi
    
    # Firewall
    if sudo ufw status | grep -q "Status: active"; then
        print_success "Firewall (UFW) is active"
        if sudo ufw status | grep -q "$SSH_PORT/tcp"; then
            print_success "SSH port ($SSH_PORT) is allowed in firewall"
        else
            print_error "SSH port ($SSH_PORT) is NOT in firewall rules!"
        fi
    else
        print_warning "Firewall is not active"
    fi
    
    # Fail2Ban
    if sudo systemctl is-active --quiet fail2ban 2>/dev/null; then
        print_success "Fail2Ban is running"
    else
        print_warning "Fail2Ban is not running"
    fi
    
    # Автообновления
    if sudo systemctl is-enabled --quiet unattended-upgrades 2>/dev/null; then
        print_success "Automatic updates are enabled"
    else
        print_warning "Automatic updates are not enabled"
    fi
    
    echo ""
    print_info "Backup location: $BACKUP_DIR"
    echo ""
}

# Функция отката изменений
rollback() {
    print_header "Rollback"
    
    print_warning "This will restore SSH configuration from backup"
    read -p "Are you sure? (yes/no): " confirm
    
    if [ "$confirm" = "yes" ]; then
        if [ -f "$BACKUP_DIR/sshd_config.backup" ]; then
            print_info "Restoring SSH config..."
            sudo cp "$BACKUP_DIR/sshd_config.backup" /etc/ssh/sshd_config
            sudo systemctl restart sshd
            print_success "SSH config restored"
        fi
        
        if [ -f "$BACKUP_DIR/ufw-rules.backup" ]; then
            print_info "Firewall rules backup exists at: $BACKUP_DIR/ufw-rules.backup"
        fi
    fi
}

# Главная функция
main() {
    print_header "Machine Security Setup - $MACHINE_NAME"
    echo ""
    print_warning "IMPORTANT: Keep one SSH session open during setup!"
    print_info "This script will:"
    echo "  1. Create backups"
    echo "  2. Update system"
    echo "  3. Configure SSH (disable passwords, keys only)"
    echo "  4. Setup firewall (allow SSH, HTTP, HTTPS)"
    echo "  5. Install Fail2Ban"
    echo "  6. Configure automatic updates"
    echo ""
    print_warning "SSH access will be tested after each step"
    echo ""
    read -p "Press Enter to continue (or Ctrl+C to abort)..."
    echo ""
    
    # Выполнение этапов
    create_backup
    update_system
    configure_ssh
    configure_firewall
    install_fail2ban
    configure_auto_updates
    final_check
    
    print_header "Setup Complete!"
    echo ""
    print_success "Machine security has been configured"
    print_info "Backup location: $BACKUP_DIR"
    echo ""
    print_warning "IMPORTANT: Test SSH connection from another terminal!"
    print_info "Run: ssh $USER@$(hostname -I | awk '{print $1}')"
    echo ""
}

# Обработка аргументов
case "${1:-}" in
    rollback)
        rollback
        ;;
    test)
        test_ssh_connection
        ;;
    *)
        main
        ;;
esac

