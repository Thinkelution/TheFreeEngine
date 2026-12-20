#!/usr/bin/env bash
# List The Free Engine accounts with basic usage. Run with sudo.
sudo -u freeengine /opt/freeengine/venv/bin/python - <<'EOF'
import sqlite3
db = sqlite3.connect("/var/lib/freeengine/data/tfe.db")
q = """select u.email, substr(u.created,1,10), coalesce(substr(u.last_login,1,10),'-'),
  (select count(*) from api_keys k where k.user_id=u.id and k.revoked=0),
  (select coalesce(sum(chars),0) from usage s where s.user_id=u.id),
  (select count(*) from voices v where v.owner_id=u.id),
  case when u.daily_chars=0 then 'unlimited' when u.daily_chars is null then 'default' else u.daily_chars end,
  u.verified, u.disabled
  from users u order by u.created"""
for r in db.execute(q):
    print("|".join(str(x) for x in r))
EOF
