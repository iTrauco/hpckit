# Performance Mode

CPU performance governor control for Xeon W3-2435.

## Install
```bash
sudo cp performance.sh /usr/local/bin/performance
sudo chmod +x /usr/local/bin/performance
```

## Commands
```bash
sudo performance on     # Enable performance mode
sudo performance off    # Disable (powersave)
performance status      # Show current status
```

## Auto-start on boot (optional)
```bash
sudo cp performance.service /etc/systemd/system/
sudo systemctl enable performance.service
```
