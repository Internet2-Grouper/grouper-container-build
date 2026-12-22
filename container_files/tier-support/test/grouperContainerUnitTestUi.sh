#!/bin/bash

testContainerUi() {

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
  echo Running container as ui
  echo "$containerCommand run --detach --name $containerName -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 $imageName ui"
  echo '################'
  echo

  $containerCommand run --detach --name postgres-$containerName -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=pass -p 5434:5432 postgres:14
  sleep 2

  $containerCommand run --detach --name $containerName -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 $imageName ui
  sleep $globalSleepSecondsAfterRun

  assertFileContains /opt/tomcat/conf/server.xml 'address="0.0.0.0"'
  
  assertFileExists /opt/grouper/grouperWebapp/WEB-INF/libWs/jakarta.ws.rs-api-2.1.6.jar
  assertFileNotExists /opt/grouper/grouperWebapp/WEB-INF/lib/jakarta.ws.rs-api-2.1.6.jar
  assertFileNotExists /opt/grouper/grouperWebapp/WEB-INF/lib/stax-api-1.0-2.jar

  assertEnvVar GROUPER_SSL_USE_CHAIN_FILE "false"
  assertEnvVar GROUPER_SSL_CERT_FILE "/opt/grouper/certs/localhost.pem"
  assertEnvVar GROUPER_SSL_KEY_FILE "/opt/grouper/certs/localhost.key"
  assertEnvVarNot GROUPER_SSL_CHAIN_FILE "/etc/pki/tls/certs/cachain.pem"

  assertFileContains /opt/tomcat/conf/Catalina/localhost/grouper.xml 'cookies="true"'

  assertFileContains /opt/tomcat/conf/web.xml "<session-timeout>600</session-timeout>"
  assertFileContains /opt/grouper/grouperWebapp/WEB-INF/classes/log4j.properties "grouper-ui;"

  assertFileContains /opt/grouper/grouperWebapp/WEB-INF/classes/grouper.hibernate.properties grouperPasswordConfigOverride_UI_GrouperSystem_pass.elConfig
  assertFileNotContains /opt/grouper/grouperWebapp/WEB-INF/classes/grouper.hibernate.properties thisPassIsCopyrightedDontUse

  assertFileNotContains /opt/tomcat/conf/server.xml "AccessLogValve"

  assertFileContains /opt/tomcat/conf/server.xml "maxHeaderCount"
  assertFileContains /opt/tomcat/conf/server.xml "200"
  assertFileNotContains /opt/tomcat/conf/server.xml "1235"

  assertFileContains /opt/tomcat/conf/server.xml "tomcatAuthentication"

  # multipart limits for UI file uploads (parsed by the container)
  assertFileContains /opt/tomcat/conf/server.xml 'maxPartCount="10000"'
  assertFileContains /opt/tomcat/conf/server.xml 'maxPostSize="10000000"'

  assertEnvVar GROUPER_TOMCAT_LOG_ACCESS "false"
  assertEnvVar GROUPERWS_URL_CONTEXT "grouper-ws"
  assertEnvVar GROUPER_CHOWN_DIRS "true"
  assertEnvVar GROUPER_CONTAINER_VERSION "$containerVersion"
  assertEnvVar GROUPER_DAEMON "false"
  assertEnvVar GROUPER_GSH_CHECK_USER "true"
  assertEnvVar GROUPER_GSH_USER "tomcat"
  assertEnvVar GROUPER_HOME "/opt/grouper/grouperWebapp/WEB-INF"
  assertEnvVar GROUPER_LOG_PREFIX "grouper-ui"
  assertEnvVar GROUPER_MAX_MEMORY "1500m"
  assertEnvVar GROUPER_RUN_PROCESSES_AS_USERS "true"
  assertEnvVar GROUPER_RUN_TOMCAT "true"
  assertEnvVar GROUPER_TOMCAT_CONTEXT "grouper"
  assertEnvVar GROUPER_UI "true"
  assertEnvVar GROUPER_UI_CONFIGURATION_EDITOR_SOURCEIPADDRESSES "127.0.0.1/32"
  assertEnvVar GROUPER_UI_GROUPER_AUTH "true"
  assertEnvVar GROUPER_UI_ONLY "true"
  assertEnvVar GROUPER_URL_CONTEXT "grouper"
  assertEnvVar GROUPER_USE_SSL "true"
  assertEnvVar GROUPER_WS "false"
  assertEnvVar GROUPER_WS_GROUPER_AUTH "true"

  assertNumberOfTomcatProcesses 1

  assertNotListeningOnPort 443
  assertNotListeningOnPort 80
  assertNotListeningOnPort 8009
  assertNotListeningOnPort 9001
  assertListeningOnPort 8443


}
export -f testContainerUi
