#!/usr/bin/env bash
# Print sign-up counts for The Free Engine. Run with sudo.
sudo -u freeengine /opt/freeengine/venv/bin/python - <<'EOF'
import sqlite3
db = sqlite3.connect("/var/lib/freeengine/data/tfe.db")
one = lambda s: db.execute(s).fetchone()[0]
print("total", one("select count(*) from users"))
print("confirmed", one("select count(*) from users where verified=1"))
print("unconfirmed", one("select count(*) from users where verified=0"))
print("disabled", one("select count(*) from users where disabled=1"))
print("with_api_key", one("select count(distinct user_id) from api_keys where revoked=0"))
print("used_tts", one("select count(distinct user_id) from usage where chars>0"))
print("cloned_voice", one("select count(distinct owner_id) from voices"))
print("last_7_days", one("select count(*) from users where created >= datetime('now','-7 days')"))
for r in db.execute("select substr(created,1,10) d, count(*) from users group by d order by d"):
    print("day", r[0], r[1])
EOF
