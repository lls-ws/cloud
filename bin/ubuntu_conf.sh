#!/bin/bash
# Script to configure a cloud Ubuntu Server
#
# Autor: Leandro Luiz
# email: lls.homeoffice@gmail.com

# Library Path
PATH=.:$(dirname $0):$PATH
. lib/cloud.lib		|| exit 1

ubuntu_upgrade()
{
	
	cp -fv bin/lls_update.sh /usr/bin
	
	lls_update.sh upgrade
	
}

profile_pt_BR()
{
	
	echo "Showing locale..."
	locale
	date
	
	echo "Installing pt_BR..."
	apt-get -y install language-pack-pt language-pack-pt-base
	
	echo "Gere a localidade pt_BR.UTF-8"
	sudo locale-gen pt_BR.UTF-8
	
	echo "Setting pt_BR..."
	dpkg-reconfigure locales
	
	echo "Changing profile to pt_BR..."
	update-locale LC_ALL=pt_BR.UTF-8 LANG=pt_BR.UTF-8 LANGUAGE=pt_BR
	
	echo "Changing timezone..."
	timedatectl set-timezone America/Sao_Paulo
	
	echo "Showing new locale and new date..."
	cat /etc/default/locale
	date
	
}

fonts_install()
{
	
	echo "Installing fonts..."
	apt-get -y install fonts-dejavu-core ttf-mscorefonts-installer
	
}

journald_config()
{

journalctl --disk-usage

sudo mkdir -p /etc/systemd/journald.conf.d
sudo tee /etc/systemd/journald.conf.d/99-size-limit.conf > /dev/null <<'EOF'
[Journal]
SystemMaxUse=100M
SystemKeepFree=500M
SystemMaxFileSize=25M
MaxRetentionSec=14day
EOF

sudo systemctl restart systemd-journald

sudo journalctl --vacuum-size=100M && journalctl --disk-usage && df -h /

}

case "$1" in
	upgrade)
		ubuntu_upgrade
		;;
	profile)
		profile_pt_BR
		;;
	fonts)
		fonts_install
		;;
	journald)
		journald_config
		;;
	version)
		check_version
		;;
		all)
		ubuntu_upgrade
		profile_pt_BR
		fonts_install
		journald_config
		check_version
		;;
	*)
		echo "Use: $0 {all|upgrade|profile|fonts|journald|version}"
		exit 1
		;;
esac
