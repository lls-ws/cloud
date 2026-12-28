export CATALINA_OPTS="$CATALINA_OPTS -Xms128m -Xmx256m -Xss192k"
export CATALINA_OPTS="$CATALINA_OPTS -XX:MaxMetaspaceSize=160m -XX:ReservedCodeCacheSize=64m"
export CATALINA_OPTS="$CATALINA_OPTS -XX:+UseSerialGC"

export CATALINA_OPTS="$CATALINA_OPTS -server"
export CATALINA_OPTS="$CATALINA_OPTS -XX:+DisableExplicitGC"
export JAVA_OPTS="$JAVA_OPTS -Duser.timezone=America/Sao_Paulo"
