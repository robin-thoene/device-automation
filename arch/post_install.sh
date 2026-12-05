#!/bin/bash

set -eu -o pipefail

sudo passwd -l root
echo "disabled 'root' login"

#####################
# Installing packages
#####################

echo "[START] - installing packages ..."
packages=(
	# Base
	base-devel
	git
	reflector
	systemd-resolvconf
	# Security
	apparmor
	keepassxc
	sbctl
	ufw
	veracrypt
	# Graphical user interface
	## Display drivers
	intel-media-driver
	mesa
	vulkan-intel
	## Window managers or compositors
	bluez
	brightnessctl
	capitaine-cursors
	fuzzel
	grim
	mako
	qt5-wayland
	qt6-wayland
	slurp
	waybar
	xdg-desktop-portal
	xdg-desktop-portal-gtk
	xorg-xwayland
	## hyprland
	hypridle
	hyprland
	hyprlock
	hyprpaper
	xdg-desktop-portal-hyprland
	## Display manager
	lemurs
	## User directories
	xdg-user-dirs
	# Multimedia
	## Sound system
	pipewire
	pipewire-audio
	pipewire-alsa
	pipewire-pulse
	wireplumber
	# Appearance
	## Fonts
	noto-fonts-emoji
	ttf-font-awesome
	ttf-jetbrains-mono
	ttf-jetbrains-mono-nerd
	ttf-roboto
	# Console improvements
	alacritty
	tmux
	# User applications
	## utility
	android-file-transfer
	bluetui
	dosfstools
	exfatprogs
	fd
	firefox
	flac
	fzf
	htop
	ifuse
	impala
	iw
	jq
	ldns
	lego
	libfido2
	macchina
	nmap
	nsxiv
	obs-studio
	openssh
	perl-image-exiftool
	playerctl
	pulsemixer
	qt6-tools
	ripgrep
	rucola
	unzip
	whipper
	wireguard-tools
	wireshark-qt
	wl-clipboard
	yazi
	zathura
	zathura-pdf-poppler
	zip
	## Office
	hunspell-en_us
	libreoffice-still
	texlive-basic
	texlive-bin
	texlive-binextra
	texlive-fontsextra
	texlive-fontsrecommended
	texlive-langgerman
	texlive-latex
	texlive-latexextra
	texlive-latexrecommended
	texlive-pictures
	## Communication
	signal-desktop
	teamspeak3
	thunderbird
	## Entertainment
	mgba-qt
	steam
	vlc
	vlc-plugins-extra
	vlc-plugin-ffmpeg
	## Development
	aspnet-runtime
	dbeaver
	cargo-deny
	cargo-edit
	cargo-nextest
	dotnet-sdk
	gitleaks
	gitui
	go
	hyperfine
	kubectl
	mariadb
	minikube
	npm
	nuget
	pnpm
	podman
	rustup
	tree-sitter-cli
	watchexec
	yarn
	# GrapheneOS / Android support
	android-tools
	android-udev
)
sudo pacman -S "${packages[@]}" --noconfirm --needed
echo "[DONE] - finished installing packages"

############
# Networking
############

sudo systemctl enable systemd-resolved.service

##########
# Security
##########

echo "[START] - configuring security related settings ..."

echo "setting up a firewall ..."
sudo ufw default deny incoming
sudo ufw enable
sudo systemctl enable ufw
echo "done"

echo "setting up apparmor ..."
sudo systemctl enable apparmor
read -p "add apparmor kernel params: https://wiki.archlinux.org/title/AppArmor#Installation"
sudo vim /boot/loader/entries/arch.conf
sudo bootctl update
sudo aa-complain /etc/apparmor.d/*
sudo aa-enforce /etc/apparmor.d/usr.*
echo "done"

echo "[DONE] - configuring security"

####################
# Package management
####################

echo "[START] - configuring package managers ..."

echo "setting up reflector ..."
echo "--country Germany,France" | sudo tee -a /etc/xdg/reflector/reflector.conf
sudo systemctl enable reflector.timer
echo "done"

echo "[DONE] - configuring package managers"

###################
# Setup environment
###################

echo "[START] - configuring environment ..."

echo "enabling necessary services ..."
sudo systemctl enable bluetooth.service
sudo systemctl enable lemurs.service
echo "done"

# This creates the standard user home directories
echo "creating home directories ..."
xdg-user-dirs-update
echo "done"

# Ensure that all locales are definitely set up
echo "generate locales ..."
sudo locale-gen
echo "done"

# tmux plugin manager
echo "setting up plugin manager for tmux ..."
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
echo "done"

# oh my zsh installation
zsh_config_dir=~/.config/zsh
oh_my_zsh_commit=f5d571c66d43c47e4e3b47df2fcd0b07c20f0c5a
oh_my_zsh_expected_checksum=3f9f1b6269deddc51cdcab2a689f54821e6e62c24401f970de4bfafad328b2ef
echo "installing oh-my-zsh ..."
if [ -d "$zsh_config_dir/oh-my-zsh" ]; then
	echo "Oh My Zsh is already installed, skipping installation steps."
else
	curl -fsSL "https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/"$oh_my_zsh_commit"/tools/install.sh" \
		>oh_my_zsh_install.sh
	oh_my_zsh_install_script_path="$PWD"/oh_my_zsh_install.sh
	oh_my_zsh_downloaded_checksum=$(sha256sum "$oh_my_zsh_install_script_path" | awk '{print $1}')
	if [[ "$oh_my_zsh_downloaded_checksum" == "$oh_my_zsh_expected_checksum" ]]; then
		chmod +x "$oh_my_zsh_install_script_path"
		"$oh_my_zsh_install_script_path" "" --unattended --keep-zshrc
	else
		echo "Checksum for Oh My Zsh does not match, aborting"
		exit 1
	fi
	trap 'rm -f $oh_my_zsh_install_script_path' EXIT
fi
echo "done"
echo "installing fzf-tab plugin for oh-my-zsh ..."
git clone https://github.com/Aloxaf/fzf-tab "${ZSH_CUSTOM:-~/.oh-my-zsh/custom}"/plugins/fzf-tab
echo "done"

# Clone the automation repository, containing helper shell scripts
echo "cloning device-automation repositories ..."
git_user_name=robin-thoene
git_user_dir=~/dev/"$git_user_name"
git_automation_repo_name=device-automation
automation_repo_git_url=https://github.com/"$git_user_name"/"$git_automation_repo_name".git
mkdir -p "$git_user_dir"
cd "$git_user_dir" && git clone "$automation_repo_git_url"
echo "done"

# ensure all themes are set initially
echo "setting up application themes ..."
"$git_user_dir"/"$git_automation_repo_name"/arch/theme_toggle.sh
echo "done"

# Setup applications directory.
echo "creating application dir ..."
mkdir -p ~/Applications
echo "done"

# Setup development tools
echo "setting up dev tools ..."
## Rust
rustup default stable
cargo install sqlx-cli
# Wireshark permissions
sudo usermod -a -G wireshark robin
# minikube
minikube config set rootless true
minikube config set driver podman
minikube config set container-runtime cri-o
echo "done"

echo "[DONE] - configuring environment"
