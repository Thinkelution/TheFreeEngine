#!/usr/bin/env bash
# Read-only facts for the handover. Run with sudo.
echo "host $(hostname) cpus $(nproc) ram $(free -h | awk '/Mem/{print $2}') disk_free $(df -h / | awk 'NR==2{print $4}')"
for s in freeengine freeengine-music nginx; do echo "svc $s $(systemctl is-active $s) $(systemctl is-enabled $s 2>/dev/null)"; done
echo "current $(readlink /opt/freeengine/current)"
echo "releases $(ls /opt/freeengine/releases | tr '\n' ' ')"
echo "env_keys $(cut -d= -f1 /etc/freeengine.env | tr '\n' ' ')"
echo "sites $(ls /etc/nginx/sites-enabled | grep -E 'freeengine' | tr '\n' ' ')"
for d in thefreeengine.site freeengine.thinkelution.com; do echo "cert $d $(openssl x509 -enddate -noout -in /etc/letsencrypt/live/$d/cert.pem 2>/dev/null | cut -d= -f2)"; done
echo "review_dirs $(ls /srv/freeengine-review 2>/dev/null | wc -l)"
echo "db_size $(du -sh /var/lib/freeengine/data/tfe.db | cut -f1) data_size $(du -sh /var/lib/freeengine | cut -f1)"
echo "users $(sudo -u freeengine /opt/freeengine/venv/bin/python -c "import sqlite3;print(sqlite3.connect('/var/lib/freeengine/data/tfe.db').execute('select count(*) from users').fetchone()[0])")"
echo "health $(curl -s 127.0.0.1:18710/v1/health)"
echo "backups $(ls /etc/cron.d 2>/dev/null | grep -i free; crontab -l 2>/dev/null | grep -i free | head -2)"
