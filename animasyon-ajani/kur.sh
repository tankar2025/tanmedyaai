#!/usr/bin/env bash
# Tek seferlik VPS kurulumu (AlmaLinux 9). Mevcut sitelere ve aaPanel'e dokunmaz.
set -e
REPO_URL=https://github.com/tankar2025/tanmedyaai.git
echo "[1/7] Sistem paketleri..."
dnf -y install git python3 python3-pip nss atk at-spi2-atk cups-libs libdrm libxkbcommon \
  libXcomposite libXdamage libXrandr libXfixes libXext libX11 mesa-libgbm pango alsa-lib \
  libxshmfence liberation-fonts >/dev/null
echo "[2/7] Node.js 22..."
if ! command -v node >/dev/null || [ "$(node -v | cut -d. -f1 | tr -d v)" -lt 18 ]; then
  curl -fsSL https://rpm.nodesource.com/setup_22.x | bash - >/dev/null && dnf -y install nodejs >/dev/null
fi
echo "[3/7] Sanal bellek (2 GB)..."
if ! swapon --show | grep -q /swapfile-anim; then
  fallocate -l 2G /swapfile-anim && chmod 600 /swapfile-anim && mkswap /swapfile-anim >/dev/null && swapon /swapfile-anim
  grep -q swapfile-anim /etc/fstab || echo '/swapfile-anim none swap sw 0 0' >> /etc/fstab
fi
echo "[4/7] Proje..."
if [ -d /opt/tanmedyaai-repo/.git ]; then git -C /opt/tanmedyaai-repo fetch -q --depth 1 origin main && git -C /opt/tanmedyaai-repo reset -q --hard origin/main
else git clone -q --depth 1 "$REPO_URL" /opt/tanmedyaai-repo; fi
mkdir -p /opt/animasyon-fabrikasi && tar xzf /opt/tanmedyaai-repo/animasyon-ajani/ajan.tgz -C /opt/animasyon-fabrikasi
sha1sum /opt/tanmedyaai-repo/animasyon-ajani/ajan.tgz | cut -d' ' -f1 > /opt/animasyon-fabrikasi/.surum
cd /opt/animasyon-fabrikasi
npm install --no-audit --no-fund >/dev/null && npx remotion browser ensure >/dev/null
echo "[5/7] Python ortamı..."
python3 -m venv .venv && .venv/bin/pip install -q --upgrade pip && .venv/bin/pip install -q numpy edge-tts
.venv/bin/python pipeline/sfx.py
echo "[6/7] Ses ayarı..."
if [ ! -f .env ]; then
  read -r -p "Gemini API anahtarı (AQ. ile başlar; boş bırakırsan ücretsiz edge sesi): " K </dev/tty || K=""
  if [ -n "$K" ]; then printf 'TTS_SAGLAYICI=gemini\nGEMINI_API_KEY=%s\n' "$K" > .env; else echo 'TTS_SAGLAYICI=edge' > .env; fi
  chmod 600 .env
fi
echo "[7/7] Servisler..."
chmod +x vps/ajan.sh
cat > /etc/systemd/system/animasyon-ajan.service <<U
[Unit]
Description=TAN Medya animasyon ajanı
After=network-online.target
[Service]
ExecStart=/opt/animasyon-fabrikasi/vps/ajan.sh
Restart=always
Nice=10
[Install]
WantedBy=multi-user.target
U
cat > /etc/systemd/system/animasyon-panel.service <<U
[Unit]
Description=TAN Medya video paneli
After=network-online.target
[Service]
WorkingDirectory=/opt/animasyon-fabrikasi
Environment=PORT=3000 CIKTI_KLASORU=/opt/animasyon-fabrikasi/videos
ExecStart=/usr/bin/node panel/server.js
Restart=always
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload && systemctl enable --now animasyon-ajan animasyon-panel >/dev/null
if systemctl is-active -q firewalld; then firewall-cmd -q --permanent --add-port=3000/tcp && firewall-cmd -q --reload; fi
IP=$(curl -s4 ifconfig.me || hostname -I | awk '{print $1}')
echo ""
echo "KURULUM TAMAM. Panel: http://$IP:3000"
echo "Not: aaPanel > Güvenlik bölümünde 3000 portu kapalıysa açın."
