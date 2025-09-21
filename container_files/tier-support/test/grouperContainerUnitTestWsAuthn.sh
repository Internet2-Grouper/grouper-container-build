#!/bin/bash

testContainerWsAuthn() {

  if [ "$#" -ne 0 ]; then
    echo "You must enter exactly 0 command line arguments"
    exit 1
  fi

  dockerRemoveContainer

  echo
  echo '################'
  echo Running postgres
  echo "$containerCommand run --detach --name postgres-$containerName -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=pass -p 5434:5432 postgres:14"
  echo   
  echo Running container as ws with tomcat authn
  echo "$containerCommand run --detach --name $containerName -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 -p 8080:8080 -e GROUPER_TOMCAT_HTTP_PORT=8080 -e GROUPER_SELF_SIGNED_CERT=true -e GROUPER_WS_TOMCAT_AUTHN=true $imageName ws"
  echo '################'
  echo

  $containerCommand run --detach --name postgres-$containerName -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=pass -p 5434:5432 postgres:14
  sleep 2

  $containerCommand run --detach --name $containerName -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 -p 8080:8080 -e GROUPER_TOMCAT_HTTP_PORT=8080 -e GROUPER_SELF_SIGNED_CERT=true -e GROUPER_WS_TOMCAT_AUTHN=true $imageName ws
  sleep $globalSleepSecondsAfterRun

  assertFileExists /opt/grouper/grouperWebapp/WEB-INF/libWs/jakarta.ws.rs-api-2.1.6.jar
  assertFileExists /opt/grouper/grouperWebapp/WEB-INF/lib/jakarta.ws.rs-api-2.1.6.jar
  assertFileNotExists /opt/grouper/grouperWebapp/WEB-INF/lib/stax-api-1.0-2.jar

  assertFileContains /opt/grouper/grouperWebapp/WEB-INF/web.xml "<auth-method>BASIC</auth-method>"
  assertFileContains /opt/tomcat/conf/server.xml 'tomcatAuthentication="true"'
  assertFileNotContains /opt/tomcat/conf/server.xml 'tomcatAuthentication="false"'

  assertFileContains /opt/tomcat/conf/Catalina/localhost/grouper-ws.xml 'cookies="false"'
  assertFileContains /opt/tomcat/conf/web.xml "<session-timeout>1</session-timeout>"

  assertFileContains /opt/grouper/grouperWebapp/WEB-INF/classes/log4j2.xml "grouper-ws;"

  assertEnvVar GROUPERWS_URL_CONTEXT "grouper-ws"
  assertEnvVar GROUPER_CHOWN_DIRS "true"
  assertEnvVar GROUPER_CONTAINER_VERSION "$containerVersion"
  assertEnvVar GROUPER_DAEMON "false"
  assertEnvVar GROUPER_GSH_CHECK_USER "true"
  assertEnvVar GROUPER_GSH_USER "tomcat"
  assertEnvVar GROUPER_HOME "/opt/grouper/grouperWebapp/WEB-INF"
  assertEnvVar GROUPER_LOG_PREFIX "grouper-ws"
  assertEnvVar GROUPER_MAX_MEMORY "1500m"
  assertEnvVar GROUPER_RUN_PROCESSES_AS_USERS "true"
  assertEnvVar GROUPER_RUN_TOMCAT "true"
  assertEnvVar GROUPER_TOMCAT_CONTEXT "grouper-ws"
  assertEnvVar GROUPER_UI "false"
  assertEnvVar GROUPER_UI_CONFIGURATION_EDITOR_SOURCEIPADDRESSES "127.0.0.1/32"
  assertEnvVar GROUPER_UI_GROUPER_AUTH "true"
  assertEnvVarNot GROUPER_UI_ONLY "true"
  assertEnvVar GROUPER_URL_CONTEXT "grouper"
  assertEnvVar GROUPER_USE_SSL "true"
  assertEnvVar GROUPER_WS "true"
  assertEnvVar GROUPER_WS_GROUPER_AUTH "true"
  assertEnvVar GROUPER_WS_ONLY "true"

  assertNumberOfTomcatProcesses 1

  assertListeningOnPort 8443
  assertListeningOnPort 8080
  assertNotListeningOnPort 9001

}
export -f testContainerWsAuthn
