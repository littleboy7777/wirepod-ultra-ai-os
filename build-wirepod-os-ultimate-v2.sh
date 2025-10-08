#!/bin/bash
set -e
echo "🧠 Wire-Pod Ultra AI Ultimate v2 Builder 시작!"

WORKDIR="$HOME/wirepod_os_build_v2"
IMG="$WORKDIR/wirepod-ultra-ai-ultimate-v2-ko.img"
BASE_URL="https://downloads.raspberrypi.com/raspios_lite_arm64_latest"

mkdir -p "$WORKDIR"
cd "$WORKDIR"

echo "📦 Raspberry Pi OS Lite 64bit 다운로드..."
wget -O base.img.xz "$BASE_URL"
unxz base.img.xz
mv base.img raspios.img

echo "💾 파티션 마운트 준비..."
sudo mkdir -p /mnt/piroot
LOOP=$(sudo losetup -f --show -P raspios.img)
sudo mount ${LOOP}p2 /mnt/piroot
sudo mount ${LOOP}p1 /mnt/piroot/boot
sudo cp /etc/resolv.conf /mnt/piroot/etc/resolv.conf

read -p "📶 Wi-Fi SSID: " SSID
read -p "🔑 Wi-Fi 비밀번호: " PASS

sudo chroot /mnt/piroot /bin/bash <<CHROOT
set -e
apt-get update
apt-get install -y locales fonts-unfonts-core ibus-hangul espeak-ng \
  python3 python3-pip git docker.io docker-compose portaudio19-dev \
  libasound2-dev libffi-dev libssl-dev ffmpeg bluealsa pulseaudio \
  libopencv-core-dev libopencv-imgproc-dev libopencv-videoio-dev mediapipe \
  nvme-cli
locale-gen ko_KR.UTF-8
update-locale LANG=ko_KR.UTF-8
systemctl enable ssh

# Wi-Fi 설정
cat <<EOF2 > /etc/wpa_supplicant/wpa_supplicant.conf
country=KR
ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
update_config=1
network={
    ssid="${SSID}"
    psk="${PASS}"
}
EOF2

# Wire-Pod 설치
cd /opt
git clone https://github.com/kercre123/wire-pod.git
cd wire-pod
bash setup.sh

# Ultimate Addon 자동 설치
wget -O /usr/local/bin/install-ultimate-addon.sh \
https://raw.githubusercontent.com/openai-guide/pi-wirepod-ultra/main/install-ultimate-addon.sh
chmod +x /usr/local/bin/install-ultimate-addon.sh
/usr/local/bin/install-ultimate-addon.sh

# NVMe SSD 부팅 활성화
echo "dtoverlay=pcie-ssd" >> /boot/config.txt

# rc.local 자동실행
cat <<'BOOT' > /etc/rc.local
#!/bin/bash
sleep 10
systemctl start wirepod
systemctl start ai-emotion
systemctl start audio-emotion
systemctl start emotion-dashboard
systemctl start speech-gateway
systemctl start camera-emotion
systemctl start control-center
exit 0
BOOT
chmod +x /etc/rc.local
CHROOT

echo "🧹 마운트 해제..."
sudo umount /mnt/piroot/boot
sudo umount /mnt/piroot
sudo losetup -d $LOOP

mv raspios.img "$IMG"
echo ""
echo "✅ Wire-Pod Ultimate v2 OS 이미지 생성완료!"
echo "📁 경로: $IMG"
echo "💾 Raspberry Pi Imager → Use Custom → $IMG 선택 후 SSD에 쓰기"
