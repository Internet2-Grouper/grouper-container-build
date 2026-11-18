#!/bin/bash

# These need to be set correctly
# ARG JAVA_HOME=/usr/lib/jvm/java-17-amazon-corretto
# ARG GROUPER_VERSION=2.x.x
# ARG TOMCAT_VERSION=9.0.124


printLog() {
    echo "grouperDockerfile; INFO: (containerDockerfileInstallGrouper.sh) $1"
}

runCmd() {
    cmd=$1
    eval "$cmd"
    returnCode=$?
    printLog "$cmd, result: $returnCode"
    if [ $returnCode != 0 ]; then exit $returnCode; fi
}


if [[ "$GROUPER_VERSION" =~ -SNAPSHOT$ ]]; then
    isSnapshot=1
    grouperSourceBranch=GROUPER_$(echo $GROUPER_VERSION | cut -c1)_BRANCH
else
    isSnapshot=0
    grouperSourceBranch=GROUPER_RELEASE_$GROUPER_VERSION
fi

printLog "detected isSnapshot=$isSnapshot and grouperSourceBranch=$grouperSourceBranch"

mountDir=/tmp/container_files
tarballDir=/tmp/tarballs
containerDir=/tmp/stage/grouper/$GROUPER_VERSION/container
containerTomcatDir=$containerDir/tomcat
webAppDir=$containerDir/grouper/grouperWebapp
# before the edu path
sonatypePrefix=https://repo1.maven.org/maven2

i2ServerBase=https://software.internet2.edu/grouper
mvnVersion=3.6.3
tomcatVersion=$TOMCAT_VERSION
MVN=$tarballDir/apache-maven-$mvnVersion/bin/mvn

# cp command is aliased to interactive which affects automated scripts
unalias cp
unalias rm

printLog "GROUPER_VERSION=$GROUPER_VERSION"
printLog "isSnapshot=$isSnapshot"
printLog "grouperSourceBranch=$grouperSourceBranch"
printLog "mvnVersion=$mvnVersion"
printLog "tomcatVersion=$tomcatVersion"


# Create the tarballs directory
runCmd "mkdir -p $tarballDir"

# Download and unpack Maven
runCmd "curl -L --retry 3 --retry-delay 5 --fail $i2ServerBase/downloads/tools/apache-maven-$mvnVersion-bin.tar.gz --output $tarballDir/apache-maven-$mvnVersion-bin.tar.gz"
runCmd "tar xzf $tarballDir/apache-maven-$mvnVersion-bin.tar.gz -C $tarballDir"

# Download and unpack Tomcat
runCmd "curl -L --retry 3 --retry-delay 5 --fail $i2ServerBase/downloads/tools/apache-tomcat-$tomcatVersion.tar.gz   --output $tarballDir/apache-tomcat-$tomcatVersion.tar.gz"
runCmd "tar xzf $tarballDir/apache-tomcat-$tomcatVersion.tar.gz -C $tarballDir"

# Download grouper source
if [ $isSnapshot != 1 ]; then
    runCmd "curl -L --retry 3 --retry-delay 5 --fail https://github.com/Internet2/grouper/archive/$grouperSourceBranch.tar.gz --output $tarballDir/$grouperSourceBranch.tar.gz"
    runCmd "tar xzf $tarballDir/$grouperSourceBranch.tar.gz -C $tarballDir"

    grouperReleaseDir=$tarballDir/grouper-$grouperSourceBranch
else
    runCmd "dnf install -y git"
    runCmd "rm -rf $tarballDir/grouper-$GROUPER_VERSION && git clone --depth 1 --branch $grouperSourceBranch https://github.com/Internet2/grouper.git $tarballDir/grouper-$GROUPER_VERSION"

    grouperReleaseDir=$tarballDir/grouper-$GROUPER_VERSION
fi

# set up staging directories
runCmd "mkdir -p $containerDir $containerTomcatDir $webAppDir"

# copy webapp
runCmd "rsync -avzpl $grouperReleaseDir/grouper-ui/webapp/* $webAppDir"

# create staging subfolders
#    skipping in v6: $webAppDir/WEB-INF/modules $webAppDir/WEB-INF/services
runCmd "mkdir -p $webAppDir/WEB-INF $webAppDir/conf $webAppDir/WEB-INF/lib $webAppDir/WEB-INF/libUiAndDaemon $webAppDir/WEB-INF/libWs $webAppDir/WEB-INF/classes/grouperText $webAppDir/WEB-INF/bin $webAppDir/docs"


# copy dependencies - API
runCmd "$MVN -f $grouperReleaseDir/grouper-container/grouper-api-container -DincludeScope=runtime -Dgrouper.version=$GROUPER_VERSION dependency:copy-dependencies"
runCmd "cp -p $grouperReleaseDir/grouper-container/grouper-api-container/target/dependency/*.jar $webAppDir/WEB-INF/lib"

# copy dependencies - UI
runCmd "$MVN -f $grouperReleaseDir/grouper-container/grouper-uiDaemon-container -DincludeScope=runtime -Dgrouper.version=$GROUPER_VERSION dependency:copy-dependencies"
runCmd "cp -p $grouperReleaseDir/grouper-container/grouper-uiDaemon-container/target/dependency/*.jar $webAppDir/WEB-INF/libUiAndDaemon"

# copy dependencies - WS
runCmd "$MVN -f $grouperReleaseDir/grouper-container/grouper-ws-container -DincludeScope=runtime -Dgrouper.version=$GROUPER_VERSION dependency:copy-dependencies"
runCmd "cp -p $grouperReleaseDir/grouper-container/grouper-ws-container/target/dependency/*.jar $webAppDir/WEB-INF/libWs"


# download grouper jars
for app in grouper grouperClient; do
    runCmd "curl -L --retry 3 --retry-delay 5 --fail $sonatypePrefix/edu/internet2/middleware/grouper/$app/$GROUPER_VERSION/$app-$GROUPER_VERSION.jar --output $webAppDir/WEB-INF/lib/$app-$GROUPER_VERSION.jar"
done

# Removed in v6: grouper-pspng  grouper-box grouper-duo grouper-azure-provisioner
for app in grouper-ui; do
    runCmd "curl -L --retry 3 --retry-delay 5 --fail $sonatypePrefix/edu/internet2/middleware/grouper/$app/$GROUPER_VERSION/$app-$GROUPER_VERSION.jar --output $webAppDir/WEB-INF/libUiAndDaemon/$app-$GROUPER_VERSION.jar"
done

for app in grouper-ws; do
    runCmd "curl -L --retry 3 --retry-delay 5 --fail $sonatypePrefix/edu/internet2/middleware/grouper/$app/$GROUPER_VERSION/$app-$GROUPER_VERSION.jar --output $webAppDir/WEB-INF/libWs/$app-$GROUPER_VERSION.jar"
done

# build the authentication plugin
# [root@i2midev6 grouper-parent]# /tmp/apache-maven-3.6.3/bin/mvn versions:set -DnewVersion=5.20.6
runCmd "$MVN -f $grouperReleaseDir/grouper-parent versions:set -DnewVersion=$GROUPER_VERSION"

# replace the parent version in the authentication plugin pom from 7.0.0-SNAPSHOT to the actual version
runCmd "sed -i \"s|7.0.0-SNAPSHOT|$GROUPER_VERSION|g\" $grouperReleaseDir/grouper-misc/grouper-ext-auth/pom.xml"

# /tmp/apache-maven-3.6.3/bin/mvn -Dgrouper.version=5.20.6 install
runCmd "$MVN -f $grouperReleaseDir/grouper-misc/grouper-ext-auth -Dgrouper.version=$GROUPER_VERSION install"

# copy the authentication plugin jar
runCmd "mkdir -p $containerDir/grouper/plugins"

# COPY grouper-authentication-plugin-1.0.0.jar /opt/grouper/plugins/grouper-authentication-plugin.jar
runCmd "cp -p $grouperReleaseDir/grouper-misc/grouper-ext-auth/target/grouper-authentication-plugin.jar $containerDir/grouper/plugins/grouper-authentication-plugin.jar"

# Copy the public Grouper wiki documentation (markdown, ~9MB) into the image so it is
# present on disk in the running container for reference / doc search.  The docs are
# already checked out with the grouper source (they live in the grouper git tree under
# grouper-misc/grouper-docs/wikiMirror/spaces/Grouper), so this is just a local copy --
# nothing extra is downloaded.  $containerDir/grouper maps to /opt/grouper in the final
# image, so the docs land at /opt/grouper/docs/wiki/Grouper.  Only the public "Grouper"
# space is included (internal-development spaces are intentionally left out).
wikiDocsSource=$grouperReleaseDir/grouper-misc/grouper-docs/wikiMirror/spaces/Grouper
wikiDocsTarget=$containerDir/grouper/docs/wiki/Grouper
if [ ! -d "$wikiDocsSource" ]; then
    # the wiki docs are expected in the grouper source tree; fail the build if missing
    printLog "ERROR: wiki docs source $wikiDocsSource not found"
    exit 1
fi
runCmd "mkdir -p $wikiDocsTarget"
runCmd "rsync -rlp $wikiDocsSource/ $wikiDocsTarget/"
# make sure the copy actually produced files, otherwise fail the build
runCmd "test \"\$(find $wikiDocsTarget -type f | head -1)\" != ''"

