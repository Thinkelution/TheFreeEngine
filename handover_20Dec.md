# The Free Engine: handover (20 Dec 2026)

Free text-to-speech, voice cloning and MCP API.
Live at https://thefreeengine.site (also https://freeengine.thinkelution.com).

> **This repo is PUBLIC.** No secret is written here: no private keys, API keys,
> passwords or user data. Where a secret lives is listed; the secret itself is not.

---

## 1. What is running

| Part | Where | Notes |
|---|---|---|
| Web site + REST API + MCP | `freeengine` systemd service, port `127.0.0.1:18710` | FastAPI / uvicorn, 1 worker |
| Speech model | Kyutai Pocket TTS, CPU | 60 house voices + 176 mood versions |
| Voice cloning queue | Inside the `freeengine` service (thread) | Emails the user when done |
| Music worker | `freeengine-music` service | **Off and disabled** (needs ~6 GB more RAM) |
| Reverse proxy + TLS | nginx + certbot (Let's Encrypt) | Certs renew automatically (now valid to Feb 2027) |
| DNS / CDN | Cloudflare, proxied | Zone `thefreeengine.site`; `freeengine` record in zone `thinkelution.com` |
| Email | MailerSend, from `vivek@thinkelution.com` | Sign-up confirm, password reset, clone ready |

## 2. Server

| Item | Value |
|---|---|
| Provider | Nirvana |
| Public IP (origin) | `170.23.67.208` |
| Hostname | `thinkelution` |
| Size | 4 CPU, 8 GB RAM, ~30 GB disk free |
| OS user for deploys | `administrator` (has passwordless `sudo`) |
| App user | `freeengine` (system user, no shell) |

`thefreeengine.site` points at Cloudflare, which does **not** pass SSH.
Always SSH to the IP.

## 3. SSH access

```
ssh administrator@170.23.67.208
```

| Item | Value |
|---|---|
| Auth | Public key only (no password login) |
| Key that works today | RSA 2048, fingerprint `SHA256:FXe4H/8D5hZjElVF43VErG75uge1QUDATtCIjg7pcYk` (comment `vivek@Viveks-MacBook-Pro.local`) |
| Key file on Vivek's PC | `C:\Users\vivek\.ssh\id_rsa` (private, never commit or share) |
| `root@` | **Refused** for this key. Use `administrator` + `sudo`. |

**Give a new person access** (do not share the existing private key):

1. They make their own key: `ssh-keygen -t ed25519 -C "name@company"`.
2. They send you **only** the `.pub` file.
3. Add it on the server:
   ```
   ssh administrator@170.23.67.208
   echo 'ssh-ed25519 AAAA... name@company' >> ~/.ssh/authorized_keys
   ```
4. To remove access later, delete that line from `~/.ssh/authorized_keys`.

## 4. Where things live on the server

| Path | What |
|---|---|
| `/opt/freeengine/current` | Symlink to the live release |
| `/opt/freeengine/releases/<timestamp>` | Last 3 releases (older ones auto-deleted) |
| `/opt/freeengine/venv` | Python env for the API (CPU torch) |
| `/opt/freeengine/music-venv`, `/opt/freeengine/stable-audio-3` | Music env (unused while music is off) |
| `/etc/freeengine.env` | Settings + secrets, mode 600 (see §6) |
| `/etc/systemd/system/freeengine.service` | API service |
| `/etc/systemd/system/freeengine-music.service` | Music worker (disabled) |
| `/etc/nginx/sites-available/thefreeengine.site` | nginx, main domain (+ `www` → 301) |
| `/etc/nginx/sites-available/freeengine.thinkelution.com` | nginx, old domain |
| `/var/lib/freeengine/data/tfe.db` | **SQLite database**: users, keys, usage, voices |
| `/var/lib/freeengine/data/voices`, `samples`, `uploads` | Cloned voices and their samples |
| `/var/lib/freeengine/hf/token` | Hugging Face token (gated cloning weights) |
| `/srv/freeengine-review/` | Private password-protected demo pages (`/review/`) |

## 5. Deploy

From a Windows PC with this repo, the SSH key above, and `ssh`/`scp` on PATH:

```powershell
cd TheFreeEngine
git checkout main; git pull
./deploy/deploy.ps1                 # normal deploy
./deploy/deploy.ps1 -SetMailKey     # also rewrite the MailerSend key from F:/work/keys.txt
./deploy/deploy.ps1 -Server user@host   # other server (or set $env:TFE_SERVER)
```

What `deploy.ps1` does:

1. Tars `server/ voices/ web/ deploy/ music/` and copies it to `/tmp` on the server.
2. Runs `deploy/install.sh` as a **systemd job** (`freeengine-deploy`), so a dropped SSH link can't break it halfway.
3. `install.sh` unpacks a new release, installs Python deps only if `requirements.txt` changed,
   builds `peaks.json`, the SEO voice list, `sitemap.xml`, `robots.txt`, and version-stamps `app.js`/`app.css`.
4. Switches `/opt/freeengine/current`, restarts `freeengine`, and checks `/v1/health`.
5. Keeps the music worker off unless the deploy is run with `TFE_MUSIC=1`.
6. Keeps the last 3 releases.

A deploy takes about 8–11 min (most of it uploading ~1 GB of voice files).

**Check after a deploy**

```
curl -s https://thefreeengine.site/v1/health
```

Expect `"ok":true,"voices":60,"mood_versions":176`.

**Roll back** to the previous release:

```
ssh administrator@170.23.67.208
ls /opt/freeengine/releases
sudo ln -sfn /opt/freeengine/releases/<older> /opt/freeengine/current
sudo systemctl restart freeengine
```

**Quick front-end-only fix** (CSS/JS, no restart): copy the file to
`/opt/freeengine/current/web/`, then run `sudo bash deploy/stamp_assets.sh` on the server
so browsers fetch the new version.

## 6. Secrets (locations only)

| Secret | Lives in | Used for |
|---|---|---|
| MailerSend API key | `/etc/freeengine.env` (`MAILERSEND_API_KEY`); source copy in `F:/work/keys.txt` (`mailersend`) | All emails |
| Hugging Face read token | `/var/lib/freeengine/hf/token`; source in `F:/work/keys.txt` (`HF_TOKEN`) | Gated Pocket TTS cloning weights |
| Cloudflare API token | `F:/work/keys.txt` (`cloudfflare`) | DNS + cache purge |
| User API keys | DB, **hashed** (SHA-256); shown to the user once only | API / MCP auth |
| User passwords | DB, **scrypt** hashed | Login |
| `/review/` demo password | `/etc/nginx/freeengine-review.htpasswd` (hashed); plain copy only in `dan-demo/ACCESS.txt` on Vivek's PC | Private client demo |

`/etc/freeengine.env` also holds `TFE_BASE_URL=https://thefreeengine.site`,
`TFE_ADMIN_EMAILS=vivek@thinkelution.com`, mail sender, data paths and `TFE_WORKERS=2`.

The Hugging Face account must have accepted the terms on
`kyutai/pocket-tts` (cloning) and `stabilityai/stable-audio-3-small-music` (music).

## 7. Admin tasks

Run these on the server (`ssh administrator@170.23.67.208`), after copying the script from `deploy/`:

| Task | Command |
|---|---|
| List users | `sudo bash list_users.sh` |
| Sign-up counts | `sudo bash user_stats.sh` |
| Unlimited / custom daily characters | `sudo bash set_limit.sh <email> unlimited\|default\|<number>` |
| Add an API key to an account | `echo <tfe_key> \| sudo bash add_key.sh <email> <name>` |
| Change `/review/` password | `echo <new> \| sudo bash review_passwd.sh` |
| Logs | `sudo journalctl -u freeengine -n 100 --no-pager` |
| Restart | `sudo systemctl restart freeengine` |

The web Admin tab (users, voices, 7-day stats, disable user, hide voice) only shows for
emails in `TFE_ADMIN_EMAILS`.

## 8. Plans and limits

| Limit | Free | Where to change |
|---|---|---|
| Characters a day | 5,000 | `TFE_DAILY_CHARS`; per account: `set_limit.sh` |
| Characters per request | 1,000 | `TFE_MAX_CHARS` |
| Voice clones | 1 per account (+4 mood clips) | `TFE_CLONES_PER_ACCOUNT`, `TFE_MAX_EXTRA_MOODS` |
| Music | Paused | `TFE_MUSIC_ENABLED=1` + `MUSIC_ON = true` in `web/app.js` + `TFE_MUSIC=1` deploy |
| Premium | "Coming soon" text only | No billing built yet |

## 9. API surface

| Endpoint | Use |
|---|---|
| `POST /v1/tts` | Text → MP3/WAV, with `voice` and `mood` |
| `GET /v1/voices` | Voices with gender, tone, pitch, pace, moods |
| `POST /v1/voices/clone`, `POST /v1/voices/{id}/moods` | Queue a clone / extra mood clip |
| `GET /v1/usage` | Today's use and limits |
| `POST /mcp` | MCP server for AI agents (same API key) |
| `/v1/docs` | OpenAPI docs |

Site pages: `#/` voices, `#/studio`, `#/clone`, `#/docs`, `#/mcp`, `#/admin`.

## 10. Voices and GPU work

* House voices are built from LibriTTS-R (CC BY 4.0) by `voices/build_voices.py` and `voices/build_moods.py`.
* Build outputs are in S3 `s3://gpu-worker-132442190413/thefreeengine/out/` (≈7.7 GB).
* Mood `.safetensors` files are **not** in git (too big); they live in S3 `out/moods` and on the server.
* **All AWS GPU/CPU boxes were deleted on 24 Nov.** `gpu/gpu.ps1` still has the old instance IDs.
  To rebuild voices, launch a fresh temporary GPU box (see `gpu/setup.sh`) and set `TFE_GPU_ID`.

## 11. Known gaps and risks

| Item | Status |
|---|---|
| **Database backups** | **None set up.** `tfe.db` + `/var/lib/freeengine/data` exist only on the server. |
| Music | Off to save RAM. Stable Audio 3 only works with 1 thread on old CPUs. |
| Test leftovers | `~/acestep-test` (12 GB) and `~/sa3-test` (1.4 GB) under `administrator` can be deleted. |
| `server/smoke_test.sh` | Music and clone checks fail when music is off / no HF token for the test user. |
| Abuse | Free clone + signup can be abused; consent checkbox and limits only. |
| Old 208 server | No longer used; our SSH key there is refused. |

## 12. Repo map

| Path | What |
|---|---|
| `server/app.py` | Whole backend (auth, API, MCP, queues, admin) |
| `web/` | Single-page site (`index.html`, `app.js`, `app.css`), no build step |
| `deploy/` | `deploy.ps1`, `install.sh`, nginx template, admin scripts |
| `voices/` | Catalog, house voices, build scripts |
| `music/` | Music worker and CPU benchmarks |
| `gpu/` | AWS GPU box helpers (boxes now deleted) |
