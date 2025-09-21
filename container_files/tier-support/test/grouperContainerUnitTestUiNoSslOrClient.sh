#!/bin/bash

testContainerUiNoSslOrClient() {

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
  echo Running container as ui without SSL with non-SSL client
  echo "$containerCommand run --detach --name $containerName -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8080:8080 -e GROUPER_USE_SSL=false -e GROUPER_TOMCAT_HTTP_PORT=8080 -e GROUPER_WEBCLIENT_IS_SSL=false $imageName ui"
  echo '################'
  echo

  $containerCommand run --detach --name postgres-$containerName -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=pass -p 5434:5432 postgres:14
  sleep 2

  $containerCommand run --detach --name $containerName -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8080:8080 -e GROUPER_USE_SSL=false -e GROUPER_TOMCAT_HTTP_PORT=8080 -e GROUPER_WEBCLIENT_IS_SSL=false $imageName ui
  sleep $globalSleepSecondsAfterRun

  assertFileNotContains /opt/tomcat/conf/server.xml 'secure="true"'
  assertFileNotContains /opt/tomcat/conf/server.xml 'scheme="https"'
  assertFileContains /opt/tomcat/conf/server.xml 'scheme="http"'

  assertEnvVar GROUPER_USE_SSL "false"
  assertEnvVar GROUPER_WEBCLIENT_IS_SSL "false"
  

  assertNotListeningOnPort 8443
  assertListeningOnPort 8080
  assertNotListeningOnPort 9001


}
export -f testContainerUiNoSsl
