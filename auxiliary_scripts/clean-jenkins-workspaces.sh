#!/bin/bash
# clean-jenkins-workspaces.sh
# Скрипт для очистки workspace'ов Jenkins на нескольких хостах

# Конфигурация
SSH_KEY="$HOME/.ssh/id_rsa"
SSH_USER="root"
HOSTS=(
    "node1:192.168.88.11"
    "node2:192.168.88.12"
    "node3:192.168.88.13"
    "node4:192.168.88.14"
)

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Логирование
LOG_FILE="cleanup_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG_FILE")
exec 2>&1

echo "========================================="
echo "Jenkins Workspace Cleanup"
echo "Started at: $(date)"
echo "========================================="
echo

# Функция очистки для одного хоста
clean_host() {
    local host=$1
    local ip=$2
    local name=$3
    
    echo -e "${BLUE}[$host]${NC} Starting cleanup..."
    
    # Проверка SSH подключения
    if ! ssh -o ConnectTimeout=5 -o BatchMode=yes -i "$SSH_KEY" "${SSH_USER}@${ip}" "echo 'OK'" 2>/dev/null; then
        echo -e "${RED}[$host] SSH connection failed${NC}"
        return 1
    fi
    
    # Основная очистка
    ssh -i "$SSH_KEY" "${SSH_USER}@${ip}" bash <<'ENDSSH'
        echo "=== Before cleanup ==="
        df -kh /
        du -sh /var/lib/jenkins/workspace/ 2>/dev/null || echo "workspace not found"
        
        echo "=== Removing .deb and .tar.gz files ==="
        rm -vf /var/lib/jenkins/workspace/*.deb 2>/dev/null
        rm -vf /var/lib/jenkins/workspace/*.tar.gz 2>/dev/null
        rm -vf /var/lib/jenkins/workspace/*.tar 2>/dev/null
        
        echo "=== After cleanup ==="
        df -kh /
        du -sh /var/lib/jenkins/workspace/ 2>/dev/null || echo "workspace not found"
        
        echo "=== Remaining files ==="
        ls -alF /var/lib/jenkins/workspace/ | head -10
ENDSSH
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}[$host] Cleanup completed successfully${NC}"
    else
        echo -e "${RED}[$host] Cleanup failed${NC}"
    fi
    echo
}

# Запуск очистки для всех хостов (параллельно)
echo -e "${YELLOW}Starting parallel cleanup...${NC}"
echo

# Создаем временный файл для хранения PID
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

for host_entry in "${HOSTS[@]}"; do
    host="${host_entry%%:*}"
    ip="${host_entry##*:}"
    
    # Запускаем в фоне
    clean_host "$host" "$ip" &
    echo $! > "$TEMP_DIR/${host}.pid"
done

# Ждем завершения всех задач
wait

echo "========================================="
echo -e "${GREEN}All cleanups completed!${NC}"
echo "Log saved to: $LOG_FILE"
echo "Ended at: $(date)"
echo "========================================="

