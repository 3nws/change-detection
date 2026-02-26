#!/usr/bin/bash

echo Enter a name for the service: && read serviceName
echo Enter user for the service: && read user
echo Enter URL to track: && read url
echo CSS Selector: && read cssSelector
echo Frequency: && read frequency
echo Enter the ntfy topic url to notify \(Optional\): && read topicUrl

extraArgs=""
if [[ -n "$topicUrl" ]]; then
  extraArgs="-t \"$topicUrl\""
fi


value="${frequency//[!0-9]/}"
unit="${frequency//[0-9]/}"

freq=""

case "$unit" in
    s|sec|secs|second|seconds)
        freq="*:*:0/$value"
    ;;
    m|min|mins|minute|minutes)
        freq="*:0/$value"
    ;;
    h|hr|hrs|hour|hours)
        freq="0/$value:00"
    ;;
    d|day|days)
        if [[ "$value" == "1" ]]; then
            freq="daily"
        else
            freq="*/$value 00:00:00"
        fi
    ;;
    *)
        echo "Unsupported unit: $unit"
        exit 2
    ;;
esac

cat <<EOF > /etc/systemd/system/${serviceName}.service
[Unit]
Description=${serviceName} service

[Service]
Type=oneshot
User=${user}
WorkingDirectory=/home/${user}/${serviceName}
ExecStart=/home/${user}/${serviceName}/venv/bin/python3 /home/${user}/${serviceName}/main.py -u "${url}" -s "${cssSelector}" ${extraArgs}

[Install]
WantedBy=multi-user.target
EOF

cat <<EOF > /etc/systemd/system/${serviceName}.timer
[Unit]
Description=Run ${serviceName} service timer

[Timer]
OnCalendar=${freq}
Persistent=true

[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload

systemctl enable ${serviceName}.service
systemctl enable ${serviceName}.timer

systemctl start ${serviceName}.service
systemctl start ${serviceName}.timer
