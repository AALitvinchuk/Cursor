# Примеры использования скрипта add-machine.ps1

# Пример 1: Интерактивный режим (запросит все данные)
.\add-machine.ps1

# Пример 2: Добавление Raspberry Pi
.\add-machine.ps1 -MachineName "raspberry-pi" -HostName "192.168.1.100" -User "pi" -Port 22

# Пример 3: Добавление удаленного сервера
.\add-machine.ps1 -MachineName "remote-server" -HostName "example.com" -User "admin" -Port 22

# Пример 4: Добавление сервера с нестандартным портом
.\add-machine.ps1 -MachineName "custom-port-server" -HostName "192.168.1.50" -User "user" -Port 2222

# Пример 5: Добавление с RSA ключом (для старых систем)
.\add-machine.ps1 -MachineName "old-server" -HostName "192.168.1.200" -User "root" -KeyType "rsa"

# После добавления машины, подключайтесь:
# ssh raspberry-pi
# ssh remote-server
# и т.д.

