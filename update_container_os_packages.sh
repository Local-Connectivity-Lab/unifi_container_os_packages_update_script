set -e
set -u
set -o pipefail
set -x

exec > /var/log/os_packages_update.log 2>&1

WEBHOOK_URL="$(cat ./software_update_discord_webhook_url)"

send_message() {
        local timestamp=$(date +'%Y-%m-%dT%H:%M:%S.%3N%:z')

        local response=$(curl -s -w "\n%{http_code}" -H "Content-Type: application/json" -X POST -d "{\"content\": \"[$timestamp] $1\"}" $WEBHOOK_URL)
        local body=$(echo "$response" | sed '$d')
        local status=$(echo "$response" | tail -n1)

        if [ "$status" -ne 204 ]; then
                curl -s -H "Content-Type: application/json" -X POST -d "{\"content\": \"Error trying to send message\"}" $WEBHOOK_URL
                exit 1
        fi
}

run_command() {
        local message="$1"

        send_message "running \`$message\`..."

        eval "$message"

    send_message "\`$message\` succeeded"
}


send_message "Starting container OS packages upgrade for unifi"


container="unifi-db"
run_command "docker exec -it $container apt update"
run_command "docker exec -it $container apt upgrade -y"

container="unifi-network-application"
run_command "docker exec -it $container apt update"
run_command "docker exec -it $container apt upgrade -y"


run_command "docker restart unifi-db"
run_command "docker restart unifi-network-application"


send_message "Success at upgrading container OS packages for unifi"
