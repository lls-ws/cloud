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
	
	if [ $? == 1 ]; then
	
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
	apt-get -y install tomcat${TOMCAT_VERSION} tomcat${TOMCAT_VERSION}-admin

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
	apt -y purge tomcat${TOMCAT_VERSION} tomcat${TOMCAT_VERSION}-admin
	apt -y autoremove
	
}

tomcat_cache()
{
sudo swapoff /swapfile && sudo rm /swapfile && sudo fallocate -l 512M /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile

sudo mkdir -p /var/cache/fontconfig && sudo chown -R tomcat:tomcat /var/cache/fontconfig

sudo systemctl restart tomcat9 && sleep 15 && sudo systemctl status tomcat9 --no-pager -l

df -h / && free -h && sudo tail -n 20 /var/log/tomcat9/catalina.$(date +%F).log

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
	all)
		tomcat_install
		tomcat_opts
		tomcat_cache
		tomcat_users
		tomcat_show
		memory_show
		;;
	*)
		echo "Use: $0 {all|search|install|check|opts|cache|users|show|memory|remove}"
		exit 1
		;;
esac
