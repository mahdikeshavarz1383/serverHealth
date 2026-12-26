# Server Health Check

A Bash script that reports the health of a Linux server, scheduled daily with a systemd service and timer, with optional alerts through the Bale messenger.

## What it reports

- System info: kernel, uptime, date, virtualization
- Pending reboot warning
- CPU: cores, load average, load per core, CPU usage, I/O wait
- Top 5 processes by CPU

Each line is tagged, for example `[OK]`, `[INFO]` or `[WARN]`.

## Requirements

- Linux with systemd
- Bash
- `curl` and a Bale bot (only for alerts)

## Usage

```bash
chmod +x serverHealth.sh
./serverHealth.sh
```

## Run it daily with systemd

Replace `USER` with your username.

`/etc/systemd/system/check.service`

```ini
[Unit]
Description=Daily Check

[Service]
Type=oneshot
ExecStart=/home/USER/serverHealth/serverHealth.sh
StandardOutput=append:/var/log/serverHealth.log
StandardError=append:/var/log/serverHealth.log
```

`/etc/systemd/system/check.timer`

```ini
[Unit]
Description=Daily Check timer

[Timer]
OnCalendar=*-*-* 02:00:00
Persistent=true

[Install]
WantedBy=timers.target
```

Enable the timer:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now check.timer
```

The timer runs at 02:00 server time. `Persistent=true` runs a missed job after the server comes back up.

## Check that it works

```bash
sudo systemctl start check.service
systemctl status check.service --no-pager
systemctl list-timers check.timer
sudo tail -n 30 /var/log/serverHealth.log
```

## Bale alerts (optional)

A message is sent only when the output contains `[WARN]` or `[FAIL]`.

1. Create a bot with `@botfather` in Bale, send it a message, and get your chat ID:

```bash
curl -s "https://tapi.bale.ai/botTOKEN/getUpdates"
```

2. Store the credentials in `/etc/server-health.env`, then run `sudo chmod 600` on it. Never commit this file.

```
BOT_TOKEN=your-token
CHAT_ID=your-chat-id
```

3. Create `notify.sh` next to the script and make it executable:

```bash
#!/usr/bin/env bash
out=$(/home/USER/serverHealth/serverHealth.sh 2>&1)
echo "$out"
warns=$(grep -E '\[(WARN|FAIL)\]' <<<"$out")
[[ -z $warns ]] && exit 0
curl -sS --fail --max-time 20 \
  "https://tapi.bale.ai/bot${BOT_TOKEN}/sendMessage" \
  --data-urlencode "chat_id=${CHAT_ID}" \
  --data-urlencode "text=${warns:0:4000}" >/dev/null
```

4. In the `[Service]` section of `check.service`, replace `ExecStart` with these lines, then run `sudo systemctl daemon-reload`:

```ini
EnvironmentFile=/etc/server-health.env
ExecStart=/home/USER/serverHealth/notify.sh
```

## Log rotation

`/etc/logrotate.d/serverHealth`

```
/var/log/serverHealth.log {
    weekly
    rotate 4
    compress
    missingok
    notifempty
}
```
