#!/bin/bash

# These need to be set correctly
# ARG JAVA_HOME=/usr/lib/jvm/java-17-amazon-corretto
# ARG GROUPER_VERSION=2.x.x


printLog() {
    echo "grouperDockerfile; INFO: (containerDockerfileCleanupGrouper.sh) $1"
}

runCmd() {
    cmd=$1
    eval "$cmd"
    returnCode=$?
    printLog "$cmd, result: $returnCode"
    if [ $returnCode != 0 ]; then exit $returnCode; fi
}


# cp command is aliased to interactive which affects automated scripts
unalias cp
unalias rm

runCmd "ln -sf /usr/share/zoneinfo/UTC /etc/localtime"
runCmd "rm -f /etc/alternatives/java"
runCmd "ln -s ${JAVA_HOME}/bin/java /etc/alternatives/java"
runCmd "chmod u+w ${JAVA_HOME}/lib/security/cacerts"
runCmd "/usr/lib/jvm/java/bin/keytool -import -noprompt -cacerts -storepass changeit -alias localhost -file /opt/grouper/certs/localhost.pem"
runCmd "chmod u-w ${JAVA_HOME}/lib/security/cacerts"
runCmd "printf '%s\n' 'umask 002' >> /home/tomcat/.bashrc"
runCmd "find /usr/local/bin -maxdepth 1 -type f -name '*.sh' -exec chmod +x {} +"
runCmd "mkdir -p /opt/container_files/docker-build-bin"
runCmd "cp /usr/local/bin/containerDockerfileInstallPermissions.sh /opt/container_files/docker-build-bin/"
runCmd "chmod +x /opt/container_files/docker-build-bin/containerDockerfileInstallPermissions.sh"
runCmd "/usr/local/bin/containerDockerfileInstallPermissions.sh tomcat root"
runCmd "chown -R tomcat.root /opt/grouper/logs"
runCmd "chmod -R g+rwxs /opt/grouper/logs"
runCmd "chmod -R o-w /opt/grouper/logs"
runCmd "updatedb"

