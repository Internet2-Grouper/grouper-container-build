#!/bin/bash

printLog() {
    echo "grouperDockerfile; INFO: (containerDockerfileInstallPackages.sh) $1"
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


runCmd "dnf update -y"
runCmd "dnf --allowerasing install -y logrotate python3-pip rsync sudo patch wget tar unzip dos2unix file net-tools diffutils curl mlocate logrotate strace telnet man vim rsyslog cronie findutils procps"
runCmd "pip3 install --upgrade setuptools"
runCmd "dnf clean -y all"

# Install Corretto Java JDK (newer more arch independent way)
runCmd "rpm --import https://yum.corretto.aws/corretto.key"
runCmd "curl -L --retry 3 --retry-delay 5 --fail -o /etc/yum.repos.d/corretto.repo https://yum.corretto.aws/corretto.repo"
runCmd "dnf --allowerasing install -y java-17-amazon-corretto-devel"

runCmd "groupadd -g 994 -r tomcat"
runCmd "useradd -u 996 -r -m -s /sbin/nologin -g tomcat tomcat"

# file ownership
runCmd "chown -R tomcat.root /home/tomcat /usr/lib/jvm/java-17-amazon-corretto/lib/security/cacerts"

# file permissions
runCmd "chmod g+rwxs /home/tomcat"
runCmd "chmod -R g+rw /home/tomcat /usr/lib/jvm/java-17-amazon-corretto/lib/security/cacerts"

# remove non-group write
runCmd "find /usr/lib/jvm/java-17-amazon-corretto/lib/security/cacerts -type f -print0 | xargs -0 chmod o-w || true"

