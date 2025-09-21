#!/bin/bash

testContainerSlashRoot() {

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
  echo Running container as ui with slashRoot mounted
  echo "$containerCommand run --detach --name $containerName -v "$someDir:/opt/grouper/slashRoot" -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e 'GROUPER_AUTO_DDL_UPTOVERSION=5.*.*' -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 $imageName ui"
  echo '################'
  echo

  local someDir=$(pwd)/someDir
  rm -rf someDir
  mkdir -p someDir/tmp
  echo 'whatever' > someDir/tmp/temp.txt
  mkdir -p someDir/opt/grouper/grouperWebapp/WEB-INF/classes
  echo 'someSettings' > someDir/opt/grouper/grouperWebapp/WEB-INF/classes/log4j2.additionalLoggers.xml.txt
  echo 'otherSettings' > someDir/opt/grouper/grouperWebapp/WEB-INF/classes/log4j2.additionalAppenders.xml.txt
  chmod -R 777 someDir

  $containerCommand run --detach --name postgres-$containerName -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=pass -p 5434:5432 postgres:14
  sleep 2

  $containerCommand run --detach --name $containerName -v "$someDir:/opt/grouper/slashRoot" -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e 'GROUPER_AUTO_DDL_UPTOVERSION=5.*.*' -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 $imageName ui
  sleep $globalSleepSecondsAfterRun

  assertFileExists /tmp/temp.txt

  assertFileContains /opt/grouper/grouperWebapp/WEB-INF/classes/log4j2.xml "someSettings"
  assertFileContains /opt/grouper/grouperWebapp/WEB-INF/classes/log4j2.xml "otherSettings"


  #rm -rf someDir

}
export -f testContainerSlashRoot
