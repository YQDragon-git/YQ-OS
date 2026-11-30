FROM quay.io/fedora/fedora-bootc:44

RUN dnf -y install \
	'dnf5-command(copr)' \
	https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
	https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm \
	&& dnf -y copr enable atim/heroic-games-launcher

RUN dnf -y install \
	#KDE PLASMAAAAA
	plasma-desktop \
	plasma-login-manager \
	kcm-plasmalogin \
	plasma-setup \
	breeze-gtk \
	kde-gtk-config \
	plasma-breeze \
	breeze-icon-theme \
	breeze-cursor-theme \
	plasma-oxygen \
	oxygen-icon-theme \
	papirus-icon-theme \
	papirus-icon-theme-dark \
	papirus-icon-theme-light \
	adwaita-icon-theme \
	#plymouth
	plymouth \
	plymouth-theme-spinner \
	#System controls
	plasma-nm \
	plasma-pa \
	bluedevil \
	powerdevil \
	kscreen \
	initial-setup-gui \
	initial-setup-gui-wayland-plasma \
	#essential apps
	flatpak \
	konsole \
	dolphin \
	kate \
	ark \
	spectacle \
	firefox \
	git \
	neovim \
	micro \
	fastfetch \
	#games
	steam \
	heroic-games-launcher-bin \
	lutris \
	#hardware, networking, and audio
	linux-firmware \
	NetworkManager-wifi \
	pipewire \
	wireplumber \
	&& dnf clean all \
	&& rm -rf /var/cache/dnf

RUN systemctl enable --force plasmalogin.service \
	&& systemctl set-default graphical.target

#YQOS Update:
COPY yqos /usr/bin/yqos
RUN chmod +x /usr/bin/yqos

#__YQ-OS Branding__

#hostname is yqos
RUN echo "yqos" > /etc/hostname

#install logos
COPY yqos-logos/yqos-icon.svg /usr/share/icons/hicolor/scalable/apps/yqos-logo.svg
COPY yqos-logos/yqos-icon.png /usr/share/pixmaps/yqos-logo.png
COPY yqos-logos/yqos-wordmark.png /usr/share/pixmaps/yqos-wordmark.png
COPY yqos-logos/yqos-wallpaper.png /usr/share/backgrounds/yqos-wallpaper.png
COPY yqos-logos/ascii.txt /usr/share/yqos/ascii.txt

#allow white version of logo for dark mode
RUN sed 's|<svg\([^>]*\)>|<svg\1><style>*{fill:#ffffff !important;}</style>|' \
	 /usr/share/icons/hicolor/scalable/apps/yqos-logo.svg > /usr/share/icons/hicolor/scalable/apps/yqos-logo-white.svg

#replace fedora/plasma start menu icon
RUN find /usr/share/icons -type f,l \( -name "start-here*.svg" -o -name "*fedora-logo*.svg" \) | while read -r icon; do \
	 case "$icon" in \
	 	 *[Dd]ark*) cp -f /usr/share/icons/hicolor/scalable/apps/yqos-logo-white.svg "$icon" ;; \
	 	 *) cp -f /usr/share/icons/hicolor/scalable/apps/yqos-logo.svg "$icon" ;; \
	 esac; \
	done && \
	find /usr/share/icons -type f,l \( -name "start-here*.png" -o -name "*fedora-logo*.png" \) \
	 -exec cp -f /usr/share/pixmaps/yqos-logo.png {} \; && \
	for dir in /usr/share/icons/*/; do \
	 gtk-update-icon-cache -f "$dir" 2>/dev/null || true; \
	done


#set yqos wallpaper as default for plasma
RUN mkdir -p /usr/share/wallpapers/YQOS/contents/images && \
	cp /usr/share/backgrounds/yqos-wallpaper.png /usr/share/wallpapers/YQOS/contents/images/1920x1080.png && \
	cat << 'EOF' > /usr/share/wallpapers/YQOS/metadata.json
{
	"KPlugin": {
		"Id": "YQOS",
		"Name": "YQ-OS"
	}
}
EOF
#RUN mkdir -p /etc/skel/.config && cat << 'EOF' > /etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc
#[Containments][1]
#wallpaperplugin=org.kde.image

#[Containments][1][Wallpaper][org.kde.image][General]
#Image=/usr/share/wallpapers/YQOS/
#EOF

RUN cat << 'EOF' > /etc/plasmalogin.conf
[Greeter][Wallpaper][org.kde.image][General]
Image=file:///usr/share/backgrounds/yqos-wallpaper.png
EOF

RUN for f in /usr/share/plasma/look-and-feel/*/contents/defaults; do \
	 if [ -f "$f" ]; then \
	 	sed -i 's/^Image=.*/Image=YQOS/' "$f"; \
	 fi; \
	done

#Plymouth work damn you
RUN cp /usr/share/pixmaps/yqos-wordmark.png /usr/share/plymouth/themes/spinner/watermark.png && \
	plymouth-set-default-theme spinner && \
	KVER=$(ls /usr/lib/modules | head -n 1) && \
	dracut --no-hostonly --kver "$KVER" --reproducible --zstd -v --add ostree -f "/usr/lib/modules/$KVER/initramfs.img"
#Plymouth. Work. DAmn you.
RUN mkdir -p /usr/lib/bootc/kargs.d && cat << 'EOF' > /usr/lib/bootc/kargs.d/10-plymouth.toml
kargs = ["quiet", "splash"]
EOF

#override OS identity
RUN sed -i \
	-e 's/^NAME=.*/NAME="YQ-OS"/' \
	-e 's/^PRETTY_NAME=.*/PRETTY_NAME="YQ-OS"/' \
	-e 's/^LOGO=.*/LOGO=yqos-logo/' \
	/usr/lib/os-release && \
	grep -q '^ID_LIKE=' /usr/lib/os-release || echo 'ID_LIKE=fedora' >> /usr/lib/os-release

#Brand KDE
RUN mkdir -p /etc/xdg && cat << 'EOF' > /etc/xdg/kcm-about-distrorc
[General]
LogoPath=/usr/share/pixmaps/yqos-logo.png
Website=https://github.com/YQDragon-git/YQ-OS
EOF

#switch sddm theme to default
#switch sddm theme to default
RUN mkdir -p /etc/sddm.conf.d && \
	printf '[Theme]\nCurrent=breeze\n' > /etc/sddm.conf.d/10-yqos.conf

#set yqos wallpaper as default
RUN mkdir -p /usr/share/sddm/themes/breeze && cat << 'EOF' > /usr/share/sddm/themes/breeze/theme.conf.user
[General]
background=/usr/share/backgrounds/yqos-wallpaper.png
type=image
EOF

#YQOS Fastfetch
RUN mkdir -p /etc/fastfetch && cat << 'EOF' > /etc/fastfetch/config.jsonc
{
	"logo": {
		"source": "/usr/share/yqos/ascii.txt",
		"type": "file"
	}
}
EOF

#YQOS Neofetch
RUN mkdir -p /etc/skel/.config/neofetch && cat << 'EOF' > /etc/skel/.config/neofetch/config.conf
image_source="/usr/share/yqos/ascii.txt"
EOF



#validate bootc image
RUN bootc container lint
