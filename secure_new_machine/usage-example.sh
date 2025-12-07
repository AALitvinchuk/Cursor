#!/bin/bash

# Примеры использования скрипта secure-machine.sh

# Пример 1: Базовая настройка безопасности
# На удаленной машине
./secure-machine.sh

# Пример 2: С указанием имени машины
./secure-machine.sh my-server

# Пример 3: Только проверка SSH подключения
./secure-machine.sh test

# Пример 4: Откат изменений
./secure-machine.sh rollback

# Пример 5: Полный цикл (добавление + защита)
# На локальной машине (Windows)
# 1. Добавить машину
cd ../add_new_machine
.\add-machine.ps1 -MachineName "new-server" -HostName "192.168.1.100" -User "admin"

# 2. На удаленной машине - защитить
ssh new-server
cd ~
# Скопировать secure-machine.sh на машину
# (или клонировать репозиторий)
chmod +x secure-machine.sh
./secure-machine.sh

# 3. Проверить из другого терминала
ssh new-server "echo 'Security setup complete'"

