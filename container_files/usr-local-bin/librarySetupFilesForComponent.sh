#!/bin/bash

setupFilesForComponent_ws() {

  # copy files to their appropriate locations based on passed in flags
  if [ "$GROUPER_WS" = "true" ]
     then
       cp -r /opt/grouper/grouperWebapp/WEB-INF/libWs/* /opt/grouper/grouperWebapp/WEB-INF/lib/
       returnCode=$?
       echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_ws) cp -r /opt/grouper/grouperWebapp/WEB-INF/libWs/* /opt/grouper/grouperWebapp/WEB-INF/lib/ , result: $returnCode"
       if [ $returnCode != 0 ]; then exit $returnCode; fi
       
       
       if [ ! -z "$GROUPERWS_URL_WITH_CONTEXT_NOSLASH" ]; then
        sed -i "s|http://localhost:8400/grouper-ws|$GROUPERWS_URL_WITH_CONTEXT_NOSLASH|g" /opt/grouper/grouperWebapp/docs/index.html
        returnCode=$?
        echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_ws) sed -i \"s|http://localhost:8400/grouper-ws|/$GROUPERWS_URL_WITH_CONTEXT_NOSLASH/|g\" /opt/grouper/grouperWebapp/docs/index.html , result: $returnCode"
        if [ $returnCode != 0 ]; then exit $returnCode; fi
       else
        echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_ws) GROUPERWS_URL_WITH_CONTEXT_NOSLASH is not set, so not adjusting URL in swagger , result: $returnCode"
       fi
       
       if [ ! -z "$GROUPERWS_URL_CONTEXT" ]; then
        sed -i "s|/grouper-ws/|/$GROUPERWS_URL_CONTEXT/|g" /opt/grouper/grouperWebapp/docs/index.json
        returnCode=$?
        echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_ws) sed -i \"s|/grouper-ws/|/$GROUPERWS_URL_CONTEXT/|g\" /opt/grouper/grouperWebapp/docs/index.json , result: $returnCode"
        if [ $returnCode != 0 ]; then exit $returnCode; fi
       else
        echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_ws) GROUPERWS_URL_CONTEXT is not set, so not adjusting context in swagger , result: $returnCode"
       fi
       
  else 
    rm -rf /opt/grouper/grouperWebapp/docs
    returnCode=$?
    echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_ws) rm -rf /opt/grouper/grouperWebapp/docs , result: $returnCode"
    if [ $returnCode != 0 ]; then exit $returnCode; fi
  fi

}


setupFilesForComponent_ui() {

  if [ "$GROUPER_UI" = "true" ] || [ "$GROUPER_DAEMON" = "true" ]
     then
       cp -r /opt/grouper/grouperWebapp/WEB-INF/libUiAndDaemon/* /opt/grouper/grouperWebapp/WEB-INF/lib/
       returnCode=$?
       echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_ui) cp -r /opt/grouper/grouperWebapp/WEB-INF/libUiAndDaemon/* /opt/grouper/grouperWebapp/WEB-INF/lib/ , result: $returnCode"
       if [ $returnCode != 0 ]; then exit $returnCode; fi
  fi

}

setupFilesForComponent_quickstart() {

    if [ ! -z "$GROUPERSYSTEM_QUICKSTART_PASS" ]
      then
        # a password in grouper.hibernate.properties starts with m2: (encrypted) or plain: (plain text), GRP-7654.
        # Leave a file name alone: the prefix is in the file
        quickstartPassPrefix='plain:'
        case "$GROUPERSYSTEM_QUICKSTART_PASS" in
          m2:*|plain:*|file:*) quickstartPassPrefix='' ;;
        esac
        if [ -f "$GROUPERSYSTEM_QUICKSTART_PASS" ]; then quickstartPassPrefix=''; fi
        if [ "$GROUPER_UI_GROUPER_AUTH" = 'true' ]
          then
            # ensure a trailing newline on the SAME file we append to (grouper.hibernate.properties),
            # otherwise the override concatenates onto the last existing property (GRP-6442)
            echo '' >> /opt/grouper/grouperWebapp/WEB-INF/classes/grouper.hibernate.properties
            echo 'grouperPasswordConfigOverride_UI_GrouperSystem_pass.elConfig = '"$quickstartPassPrefix"'${elUtils.processEnvVarOrFile('"'"'GROUPERSYSTEM_QUICKSTART_PASS'"'"')}' >> /opt/grouper/grouperWebapp/WEB-INF/classes/grouper.hibernate.properties
            returnCode=$?
            echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_quickstart) edit grouper.hibernate.properties with UI GrouperSystem password for quick start, result: $returnCode"
            if [ $returnCode != 0 ]; then exit $returnCode; fi
        fi
        if [ "$GROUPER_WS_GROUPER_AUTH" = 'true' ]
          then         
            # ensure a trailing newline on the SAME file we append to (grouper.hibernate.properties),
            # otherwise the override concatenates onto the last existing property (GRP-6442)
            echo '' >> /opt/grouper/grouperWebapp/WEB-INF/classes/grouper.hibernate.properties
            echo 'grouperPasswordConfigOverride_WS_GrouperSystem_pass.elConfig = '"$quickstartPassPrefix"'${elUtils.processEnvVarOrFile('"'"'GROUPERSYSTEM_QUICKSTART_PASS'"'"')}' >> /opt/grouper/grouperWebapp/WEB-INF/classes/grouper.hibernate.properties
            returnCode=$?
            echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_quickstart) edit grouper.hibernate.properties with WS GrouperSystem password for quick start, result: $returnCode"
            if [ $returnCode != 0 ]; then exit $returnCode; fi
        fi
    fi

}

setupFilesForComponent_playwrightInstallOsLibs() {
  if [ "$GROUPER_PLAYWRIGHT_INSTALL_OS_LIBS" = "true" ]
     then
     setupFilesForComponent_playwrightInstallOsLibsHelper
  fi

}

setupFilesForComponent_playwrightInstallOsLibsHelper() {

  if [[ $EUID -ne 0 ]]; then
     echo "grouperContainer; ERROR: (librarySetupFilesForComponent.sh-setupFilesForComponent_playwrightInstallOsLibsHelper) This script must be run as root" 
     exit 1
  fi

  dnf install -y alsa-lib at-spi2-atk at-spi2-core atk bash cairo cups-libs dbus-libs expat flac-libs gdk-pixbuf2 glib2 glibc gtk3 libX11 libXcomposite libXdamage libXext libXfixes libXrandr libXtst libcanberra-gtk3 libdrm libgcc libstdc++ libxcb libxkbcommon libxshmfence libxslt mesa-libgbm nspr nss nss-util pango policycoreutils policycoreutils-python-utils zlib
  returnCode=$?
  echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_playwrightInstallOsLibsHelper) dnf install -y alsa-lib at-spi2-atk at-spi2-core atk bash cairo cups-libs dbus-libs expat flac-libs gdk-pixbuf2 glib2 glibc gtk3 libX11 libXcomposite libXdamage libXext libXfixes libXrandr libXtst libcanberra-gtk3 libdrm libgcc libstdc++ libxcb libxkbcommon libxshmfence libxslt mesa-libgbm nspr nss nss-util pango policycoreutils policycoreutils-python-utils zlib , result: $returnCode"
  if [ $returnCode != 0 ]; then exit $returnCode; fi
}

setupFilesForComponent_playwrightInstallBrowsers() {
  # blank or false is off, true is chromium, anything else is the list of browsers
  if [ ! -z "$GROUPER_PLAYWRIGHT_INSTALL_BROWSERS" ] && [ "$GROUPER_PLAYWRIGHT_INSTALL_BROWSERS" != "false" ]
     then
     setupFilesForComponent_playwrightInstallBrowsersHelper
  fi

}

# install Playwright browsers (GROUPER_PLAYWRIGHT_INSTALL_BROWSERS, comma or space separated, true or blank is chromium) to the
# fixed path /opt/ms-playwright so they are not downloaded at runtime.  The container points Playwright there with
# PLAYWRIGHT_BROWSERS_PATH and PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 (see libraryPrep.sh and setupFiles_storeEnvVars).
# To install at build time, call this in a derived image Dockerfile with ENV GROUPER_PLAYWRIGHT_INSTALL_BROWSERS
setupFilesForComponent_playwrightInstallBrowsersHelper() {

  playwrightBrowsers="${GROUPER_PLAYWRIGHT_INSTALL_BROWSERS:-chromium}"
  # true is the boolean style of turning this on, so install the default browser
  if [ "$playwrightBrowsers" = "true" ]; then
    playwrightBrowsers=chromium
  fi
  playwrightBrowsers="${playwrightBrowsers//,/ }"
  playwrightBrowsersPath=/opt/ms-playwright

  mkdir -p "$playwrightBrowsersPath" 2> /dev/null
  if [ ! -w "$playwrightBrowsersPath" ]; then
    if [ -n "$(ls -A "$playwrightBrowsersPath" 2> /dev/null)" ]; then
      echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_playwrightInstallBrowsersHelper) $playwrightBrowsersPath is not writable but has files, so not installing browsers (installed in derived image)"
      return
    fi
    echo "grouperContainer; ERROR: (librarySetupFilesForComponent.sh-setupFilesForComponent_playwrightInstallBrowsersHelper) $playwrightBrowsersPath is not writable and is empty, run as root or install the browsers in a derived image"
    exit 1
  fi

  env -u PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD PLAYWRIGHT_BROWSERS_PATH="$playwrightBrowsersPath" npm_config_loglevel=silent NODE_NO_WARNINGS=1 PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS=1 \
    "${GROUPER_JAVA_HOME:-/usr/lib/jvm/java-17-amazon-corretto}/bin/java" -cp "/opt/grouper/grouperWebapp/WEB-INF/lib/*" com.microsoft.playwright.CLI install $playwrightBrowsers
  returnCode=$?
  echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_playwrightInstallBrowsersHelper) PLAYWRIGHT_BROWSERS_PATH=$playwrightBrowsersPath java -cp \"/opt/grouper/grouperWebapp/WEB-INF/lib/*\" com.microsoft.playwright.CLI install $playwrightBrowsers , result: $returnCode"
  if [ $returnCode != 0 ]; then exit $returnCode; fi

  chmod -R a+rX "$playwrightBrowsersPath"
  returnCode=$?
  echo "grouperContainer; INFO: (librarySetupFilesForComponent.sh-setupFilesForComponent_playwrightInstallBrowsersHelper) chmod -R a+rX $playwrightBrowsersPath , result: $returnCode"
  if [ $returnCode != 0 ]; then exit $returnCode; fi
}

setupFilesForComponent() {
  
  setupFilesForComponent_ws

  setupFilesForComponent_ui

  setupFilesForComponent_quickstart

  setupFilesForComponent_playwrightInstallOsLibs

  setupFilesForComponent_playwrightInstallBrowsers

}


setupFilesForComponent_unsetAll() {
  unset -f setupFilesForComponent
  unset -f setupFilesForComponent_quickstart
  unset -f setupFilesForComponent_ui
  unset -f setupFilesForComponent_unsetAll
  unset -f setupFilesForComponent_ws
  unset -f setupFilesForComponent_playwrightInstallOsLibs
  unset -f setupFilesForComponent_playwrightInstallOsLibsHelper
  unset -f setupFilesForComponent_playwrightInstallBrowsers
  unset -f setupFilesForComponent_playwrightInstallBrowsersHelper

}

setupFilesForComponent_exportAll() {
  export -f setupFilesForComponent
  export -f setupFilesForComponent_quickstart
  export -f setupFilesForComponent_ui
  export -f setupFilesForComponent_unsetAll
  export -f setupFilesForComponent_ws
  export -f setupFilesForComponent_playwrightInstallOsLibs
  export -f setupFilesForComponent_playwrightInstallOsLibsHelper
  export -f setupFilesForComponent_playwrightInstallBrowsers
  export -f setupFilesForComponent_playwrightInstallBrowsersHelper

}

# export everything
setupFilesForComponent_exportAll


