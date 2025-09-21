#!/bin/bash

testContainerUiSubimageNonroot() {

  if [ "$#" -ne 0 ]; then
    echo "You must enter exactly 0 command line arguments"
    exit 1
  fi

  dockerRemoveContainer
  dockerRemoveSubimage

  subimageId="my_$containerName"
  subimageName="$subimageId:latest"
  myId="$(id -u)"

  echo "" > Dockerfile
  echo "FROM $imageName" >> Dockerfile
  echo "RUN /usr/local/bin/changeUid.sh tomcat $myId" >> Dockerfile
  echo "" >> Dockerfile

  echo
  echo '################'
  echo Running container with subimage as ui without root
  echo cat DockerFile
  cat Dockerfile
  echo "$containerCommand build -t $subimageId ."
  echo Running postgres
  echo "$containerCommand run --detach --name postgres-$containerName -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=pass -p 5434:5432 postgres:14"
  echo
  echo "$containerCommand run --detach --name $containerName -u $myId -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 $subimageId ui"
  echo '################'
  echo

  $containerCommand build -t "$subimageId" .

  $containerCommand run --detach --name postgres-$containerName -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=pass -p 5434:5432 postgres:14
  sleep 2

  $containerCommand run --detach --name $containerName -u $myId -e GROUPER_UI_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_WS_GROUPER_AUTH=true -e GROUPER_LOG_TO_HOST=true -e GROUPERSYSTEM_QUICKSTART_PASS=pass -e GROUPER_AUTO_DDL_UPTOVERSION=5.*.* -e GROUPER_DATABASE_URL=jdbc:postgresql://$ipAddress:5434/postgres -e GROUPER_DATABASE_USERNAME=postgres -e GROUPER_DATABASE_PASSWORD=pass -e GROUPER_MORPHSTRING_ENCRYPT_KEY=abcd1234 -p 8443:8443 $subimageId ui
  sleep $globalSleepSecondsAfterRun

  assertFileExists /opt/grouper/grouperWebapp/WEB-INF/libWs/jakarta.ws.rs-api-2.1.6.jar
  assertFileNotExists /opt/grouper/grouperWebapp/WEB-INF/lib/jakarta.ws.rs-api-2.1.6.jar
  assertFileNotExists /opt/grouper/grouperWebapp/WEB-INF/lib/stax-api-1.0-2.jar

  assertFileContains /opt/grouper/grouperWebapp/WEB-INF/classes/log4j2.xml "grouper-ui;"

  assertFileContains /opt/grouper/grouperWebapp/WEB-INF/classes/grouper.hibernate.properties grouperPasswordConfigOverride_UI_GrouperSystem_pass.elConfig
  assertFileNotContains /opt/grouper/grouperWebapp/WEB-INF/classes/grouper.hibernate.properties thisPassIsCopyrightedDontUse

  assertEnvVar GROUPERWS_URL_CONTEXT "grouper-ws"
  assertEnvVar GROUPER_CHOWN_DIRS "true"
  assertEnvVar GROUPER_CONTAINER_VERSION "$containerVersion"
  assertEnvVar GROUPER_DAEMON "false"
  assertEnvVar GROUPER_GSH_CHECK_USER "true"
  assertEnvVar GROUPER_GSH_USER "tomcat"
  assertEnvVar GROUPER_HOME "/opt/grouper/grouperWebapp/WEB-INF"
  assertEnvVar GROUPER_LOG_PREFIX "grouper-ui"
  assertEnvVar GROUPER_MAX_MEMORY "1500m"
  assertEnvVar GROUPER_RUN_PROCESSES_AS_USERS "false"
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

  #tomcat doesnt like no database there
  #assertNumberOfTomcatProcesses 13

  assertListeningOnPort 8443
  assertNotListeningOnPort 8080
  assertNotListeningOnPort 9001

}
export -f testContainerUiSubimageNonroot
