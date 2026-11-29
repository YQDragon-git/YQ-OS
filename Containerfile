FROM quay.io/fedora/fedora-bootc:44

RUN dnf -y install \
	#KDE PLASMAAAAA
	plasma-desktop \
	sddm \
	sddm-breeze \
	sddm-wayland-plasma \
	breeze-gtk \
	kde-gtk-config \
	#System controls
	plasma-nm \
	plasma-pa \
	bluedevil \
	powerdevil \
	kscreen \
	#essential apps
	konsole \
	dolphin \
	kate \
	ark \
	spectacle \
	firefox \
	git \
	nvim \
	micro \
	#hardware, networking, and audio
	linux-firmware \
	NetworkManager-wifi \
	pipewire \
	wireplumber \
	&& dnf clean all \
	&& rm -rf /var/cache/dnf

RUN systemctl enable sddm.service \
	&& systemctl set-default graphical.target

#YQOS Update:
COPY yqos /usr/bin/yqos
RUN chmod +x /usr/bin/yqos

#validate bootc image
RUN bootc container lint
