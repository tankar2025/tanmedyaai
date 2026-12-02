#!/usr/bin/env bash
# Render için Debian konteyneri (AlmaLinux 9 glibc 2.34 < Remotion'un istediği 2.35)
set -e
dnf -y install podman >/dev/null
podman pull -q docker.io/library/node:22-bookworm >/dev/null
mkdir -p /opt/animasyon-kuyruk
cat > /etc/systemd/system/animasyon-ajan.service <<U
[Unit]
Description=TAN Medya animasyon ajani (konteyner)
After=network-online.target
[Service]
ExecStartPre=-/usr/bin/podman rm -f animasyon
ExecStart=/usr/bin/podman run --name animasyon --memory=1800m -v /opt/animasyon-fabrikasi:/app -v /opt/tanmedyaai-repo:/repo -v /opt/animasyon-kuyruk:/kuyruk docker.io/library/node:22-bookworm bash /app/vps/konteyner.sh
ExecStop=/usr/bin/podman stop -t 10 animasyon
Restart=always
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload && systemctl enable animasyon-ajan >/dev/null && systemctl restart animasyon-ajan
echo "KONTEYNER AJANI BASLADI. Ilk acilis 5-10 dk (bagimliliklar)."
