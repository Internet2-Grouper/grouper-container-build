#!/bin/bash

if [ "$#" -ne 6 ]; then
  echo "You must enter exactly 5 command line arguments: container-command (docker|podman), container-name, image-name, container version, grouper version, and IP address, e.g. docker grouper-test my-grouper-2.5.27:latest 2.5.27 2.5.27 10.0.0.195"
  exit 1
fi

expectedSuccesses=327

export containerCommand=$1
export containerName=$2
export imageName=$3
export containerVersion=$4
export grouperVersion=$5
export ipAddress=$6
export globalSleepSecondsAfterRun=60
export globalExitOnError=false

export successCount=0
export failureCount=0

. ./grouperContainerUnitTestLibrary.sh

. ./grouperContainerUnitTestDaemon.sh
. ./grouperContainerUnitTestUi.sh
. ./grouperContainerUnitTestUi2.sh
. ./grouperContainerUnitTestUiNoSsl.sh
. ./grouperContainerUnitTestUiNoSslOrClient.sh
. ./grouperContainerUnitTestUiDifferentPorts.sh
. ./grouperContainerUnitTestSlashRoot.sh
. ./grouperContainerUnitTestSelfSigned.sh
. ./grouperContainerUnitTestWs.sh
. ./grouperContainerUnitTestWsAuthn.sh
. ./grouperContainerUnitTestQuickstart.sh
. ./grouperContainerUnitTestUiSubimage.sh
. ./grouperContainerUnitTestUiSubimageNonroot.sh

testContainerUi
testContainerUi2
testContainerUiNoSsl
testContainerUiNoSslOrClient
testContainerSlashRoot
testContainerSelfSigned
testContainerUiDifferentPorts
testContainerWs
testContainerWsAuthn
testContainerQuickstart
testContainerDaemon
testContainerUiSubimage
testContainerUiSubimageNonroot

dockerRemoveContainer
dockerRemoveSubimage



echo ""
echo "$successCount successes, $failureCount failures"
if [ "$successCount" = "$expectedSuccesses" ] && [ "$failureCount" = "0" ]  ; then
  success=true
  echo "SUCCESS!"
else
  success=false
  echo "ERROR, expected $expectedSuccesses successes and 0 failures"
fi
echo ""
unset -f containerName
unset -f imageName
unset -f containerVersion
unset -f globalSleepSecondsAfterRun
unset -f testContainerQuickstart
unset -f testContainerDaemon
unset -f testContainerUi
unset -f testContainerUiSubimage
unset -f testContainerUiSubimageNonroot
unset -f testContainerUiNoSsl
unset -f testContainerUiDifferentPorts
unset -f testContainerSlashRoot
unset -f testContainerSelfSigned
unset -f testContainerWs
unset -f successCount
unset -f failureCount
grouperContainerUnitTestLibrary_unsetAll

if [ "$success" = "true" ]; then
  exit 0
else
  exit 1
fi
