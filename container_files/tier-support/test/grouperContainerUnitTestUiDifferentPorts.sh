#!/bin/bash

testContainerUiDifferentPorts() {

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
  echo Running container as ui with self signed cert with different ports
  echo "$containerCommand run --detach --name $containerName -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 -e GROUPER_SELF_SIGNED_CERT=true -e GROUPER_TOMCAT_HTTPS_PORT=8600 -e GROUPER_TOMCAT_SHUTDOWN_PORT=8602 $imageName ui"
  echo '################'
  echo

  $containerCommand run --detach --name postgres-$containerName -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=pass -p 5434:5432 postgres:14
  sleep 2

  $containerCommand run --detach --name $containerName -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 -e GROUPER_SELF_SIGNED_CERT=true -e GROUPER_TOMCAT_HTTPS_PORT=8600 -e GROUPER_TOMCAT_SHUTDOWN_PORT=8602 $imageName ui
  sleep $globalSleepSecondsAfterRun

  assertEnvVar GROUPER_TOMCAT_HTTPS_PORT "8600"
  assertEnvVar GROUPER_TOMCAT_SHUTDOWN_PORT "8602"

  assertNumberOfTomcatProcesses 1

  assertNotListeningOnPort 444
  assertNotListeningOnPort 81
  assertNotListeningOnPort 443
  assertNotListeningOnPort 80
  assertListeningOnPort 8600
  #assertListeningOnPort 8602
  assertNotListeningOnPort 9001


}
export -f testContainerUiDifferentPorts
