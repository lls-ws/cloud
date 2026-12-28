#!/bin/sh
# Script to configure Tomcat on cloud Ubuntu Server
# Note: Find the required Apache Tomcat package and replace the variable TOMCAT_VERSION on cloud.lib
#
# Autor: Leandro Luiz
# email: lls.homeoffice@gmail.com

# Library Path
PATH=.:$(dirname $0):$PATH
. lib/cloud.lib		|| exit 1

tomcat_search()
{
	
	echo "Check the availability of Apache Tomcat ${TOMCAT_VERSION} packages..."
	apt-cache search tomcat | grep -i ^tomcat${TOMCAT_VERSION}
	
	if [ $? = 1 ]; then
	
		echo "Package tomcat${TOMCAT_VERSION} not found!"
		
		echo "Add tomcat${TOMCAT_VERSION} repository..."
		
		add-apt-repository -y -s "deb http://archive.ubuntu.com/ubuntu/ jammy main universe"
		
		echo "Update repositories..."
		
		apt update
		
		tomcat_search
		
	else
	
		echo "Package tomcat${TOMCAT_VERSION} found!"
		
	fi
	
}

tomcat_install()
{

	tomcat_search
 
 	echo "Install Apache Tomcat Server on Ubuntu..."
	apt-get -y install tomcat${TOMCAT_VERSION}

 	tomcat_check
	
}

tomcat_check()
{
	
	echo "Check ports for Apache Tomcat Server..."
	ss -ltn
	
}

tomcat_opts()
{	
	
	FILE_CONF="tomcat9"
	DIR_CONF="etc/default"
	
	lib_update
	
	chmod -v 755 /${DIR_CONF}/${FILE_CONF}
	
	sudo systemctl restart tomcat9 && ps -ef | grep '[j]ava' | tr ' ' '\n' | grep -E 'Xmx|Metaspace|CodeCache|SerialGC|timezone'
	
}

tomcat_users()
{	
	
	ARQ_CONFIG="${DIR_TOMCAT_ETC}/tomcat-users.xml"
	
	file_backup
	
	sed -i '/<\/tomcat-users>/i <role rolename="admin-gui"\/>' ${ARQ_CONFIG}
	sed -i '/<\/tomcat-users>/i <role rolename="manager-gui"\/>' ${ARQ_CONFIG}
	sed -i '/<\/tomcat-users>/i <user username="admin" password="'${PASSWORD}'" fullName="Administrator" roles="admin-gui,manager-gui"\/>' ${ARQ_CONFIG}
	
	cat ${ARQ_CONFIG}
	
	systemctl restart tomcat${TOMCAT_VERSION}
	
}

tomcat_show()
{
	
	clear &&
	ps aux | grep tomcat | head -1 &&
	echo "" &&
	free -m &&
	echo "" &&
	
	echo "Check service status..."
	systemctl status tomcat${TOMCAT_VERSION}
	
	tomcat_check
	
}

memory_show()
{
	echo "Memory Statistics:"
	vmstat -s
	
	echo "Memory Info:"
	cat /proc/meminfo
}

tomcat_remove()
{
	
	echo "Remove Apache Tomcat Server from Ubuntu..."
	apt -y purge tomcat${TOMCAT_VERSION}
	apt -y autoremove
	
}

tomcat_cache()
{
sudo swapoff /swapfile 2>/dev/null || true
sudo rm -f /swapfile
sudo fallocate -l 512M /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
echo 'vm.swappiness=20' | sudo tee /etc/sysctl.d/99-swap.conf > /dev/null && sudo sysctl -p /etc/sysctl.d/99-swap.conf

sudo mkdir -p /var/cache/fontconfig && sudo chown -R tomcat:tomcat /var/cache/fontconfig

sudo systemctl restart tomcat9 && sleep 15 && sudo systemctl status tomcat9 --no-pager -l

df -h / && free -h && sudo tail -n 20 /var/log/tomcat9/catalina.$(date +%F).log

}

tomcat_clean()
{
sudo du -sh /var/log/tomcat9 && sudo ls -lhS /var/log/tomcat9 | head -n 15
ls -l /etc/logrotate.d/tomcat9 && cat /etc/logrotate.d/tomcat9

sudo tee /etc/logrotate.d/tomcat9 > /dev/null <<'EOF'
/var/log/tomcat9/catalina.out {
    copytruncate
    daily
    maxsize 20M
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 640 tomcat adm
    su tomcat adm
}
EOF

sudo logrotate -d /etc/logrotate.d/tomcat9

sudo tee /etc/systemd/system/tomcat9-log-cleanup.service > /dev/null <<'EOF'
[Unit]
Description=Remove logs antigos do Tomcat 9

[Service]
Type=oneshot
ExecStart=/usr/bin/find /var/log/tomcat9 -maxdepth 1 -type f ( -name "*.log" -o -name "*.txt" ) -mtime +14 -delete
EOF

sudo tee /etc/systemd/system/tomcat9-log-cleanup.timer > /dev/null <<'EOF'
[Unit]
Description=Executa limpeza diaria dos logs do Tomcat 9

[Timer]
OnCalendar=*-*-* 18:20:00
Persistent=true

[Install]
WantedBy=timers.target
EOF

sudo mkdir -p /etc/systemd/system/logrotate.timer.d
sudo tee /etc/systemd/system/logrotate.timer.d/override.conf > /dev/null <<'EOF'
[Timer]
OnCalendar=
OnCalendar=*-*-* 18:15:00
RandomizedDelaySec=0
Persistent=true
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now tomcat9-log-cleanup.timer
sudo systemctl restart logrotate.timer tomcat9-log-cleanup.timer
sudo systemctl start tomcat9-log-cleanup.service
systemctl list-timers logrotate.timer tomcat9-log-cleanup.timer --no-pager

}

case "$1" in
	search)
		tomcat_search
		;;
	install)
		tomcat_install
		;;
	check)
		tomcat_check
		;;
	opts)
		tomcat_opts
		;;
	users)
		tomcat_users
		;;
	show)
		tomcat_show
		;;
	memory)
		memory_show
		;;
	remove)
		tomcat_remove
		;;
	cache)
		tomcat_cache
		;;
	clean)
		tomcat_clean
		;;
	all)
		tomcat_install
		tomcat_opts
		tomcat_cache
		tomcat_clean
		tomcat_show
		memory_show
		;;
	*)
		echo "Use: $0 {all|search|install|check|opts|cache|clean|users|show|memory|remove}"
		exit 1
		;;
esac
