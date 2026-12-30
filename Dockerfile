# ----------------------------------------------------------------------------
# Grouper Container Dockerfile
#
# This file builds a multi-stage image for running Grouper on Tomcat with
# Amazon Corretto 17 on Rocky Linux 9.
#
# Layout overview:
#   os-base        -> Base layer that installs core OS packages via helper scripts
#   stage-download -> Downloads/installs Grouper bits using helper scripts
#   stage          -> Performs configuration
#   grouper        -> Final runtime image with copied artifacts and entrypoint
#
# Notes:
# - Build arguments below can be overridden at build time, e.g.:
#     docker build --build-arg GROUPER_VERSION=5.21.4 ...
# - Keep JAVA_HOME consistent across stages (we set a default and pass it through).
# - Helper scripts live under container_files/ and are executed inside stages.
# ----------------------------------------------------------------------------

# ------------------------
# Build-time arguments
# ------------------------
ARG GROUPER_CONTAINER_VERSION=7.11.0
ARG GROUPER_VERSION=7.11.0
# Keep in sync with tomcat-catalina in grouper-misc/grouper-ext-auth-logic/pom.xml in the grouper repo
ARG TOMCAT_VERSION=9.0.125
ARG JAVA_HOME=/usr/lib/jvm/java-17-amazon-corretto
# Rocky Linux major stream for the base image.  Deliberately a floating major
# tag (9 -> newest 9.x) rather than a pinned minor: the build runs an unpinned
# "dnf update -y" anyway, so pinning the minor buys no reproducibility while it
# does guarantee the base drifts years behind, which slows the build and bloats
# the image with superseded packages.  Override at build time if a specific
# minor is needed, e.g. --build-arg ROCKY_VERSION=9.8
ARG ROCKY_VERSION=9
    
# ------------------------
# Base OS stage
# ------------------------
FROM --platform=$TARGETPLATFORM rockylinux/rockylinux:${ROCKY_VERSION} AS os-base

ENV GROUPER_VERSION=$GROUPER_VERSION \
    GROUPER_CONTAINER_VERSION=$GROUPER_CONTAINER_VERSION \
    TOMCAT_VERSION=$TOMCAT_VERSION \
    JAVA_HOME=$JAVA_HOME

LABEL author="tier-packaging@internet2.edu <tier-packaging@internet2.edu>" \
      Vendor="TIER" \
      ImageType="Grouper" \
      ImageName=$imagename \
      ImageOS=centos7

COPY container_files/ /tmp/container_files/

# Ensure helper scripts are executable, normalize line endings, then install OS/base deps.
# The install script is expected to: (1) install packages, (2) install java,
# and (3) install the tomcat user/group
RUN chmod +x /tmp/container_files/docker-build-bin/*.sh /tmp/container_files/usr-local-bin/containerDockerfileInstallDos2unix.sh \
   && /tmp/container_files/usr-local-bin/containerDockerfileInstallDos2unix.sh /tmp/container_files/docker-build-bin/ \
   && /tmp/container_files/docker-build-bin/containerDockerfileInstallPackages.sh $JAVA_HOME $GROUPER_VERSION

# ------------------------
# Download/installation stage
# ------------------------
FROM os-base AS stage-download

# Re-declare args we need in this stage (Docker isolates ARG between stages)
ARG GROUPER_CONTAINER_VERSION
ARG GROUPER_VERSION
ARG TOMCAT_VERSION
ARG JAVA_HOME

ENV GROUPER_VERSION=$GROUPER_VERSION \
    GROUPER_CONTAINER_VERSION=$GROUPER_CONTAINER_VERSION \
    TOMCAT_VERSION=$TOMCAT_VERSION \
    JAVA_HOME=$JAVA_HOME \
    PATH=$PATH:$JAVA_HOME/bin \
    GROUPER_HOME=/opt/grouper/grouperWebapp/WEB-INF

COPY container_files/ /tmp/container_files/

# Download and install Grouper artifacts.
# Keep this stage minimal to maximize Docker layer caching.
RUN chmod +x /tmp/container_files/docker-build-bin/*.sh /tmp/container_files/usr-local-bin/containerDockerfileInstallDos2unix.sh \
   && /tmp/container_files/usr-local-bin/containerDockerfileInstallDos2unix.sh /tmp/container_files/docker-build-bin/ \
   && /tmp/container_files/docker-build-bin/containerDockerfileInstallGrouper.sh $JAVA_HOME $GROUPER_VERSION

# ------------------------
# Configuration stage (separate for better caching of heavy downloads)
# ------------------------
FROM stage-download AS stage

# Staging commands are in a new container so the maven downloads don't refresh for every adjustment
COPY container_files_stage/ /tmp/container_files/

# Execute configuration against the staged files
RUN chmod +x /tmp/container_files/docker-build-bin/*.sh /tmp/container_files/usr-local-bin/containerDockerfileInstallDos2unix.sh \
   && /tmp/container_files/usr-local-bin/containerDockerfileInstallDos2unix.sh /tmp/container_files/docker-build-bin/ \
   && /tmp/container_files/docker-build-bin/containerDockerfileConfigureGrouper.sh $JAVA_HOME $GROUPER_VERSION



# ------------------------
# Final runtime image
# ------------------------
FROM os-base AS grouper

ARG GROUPER_CONTAINER_VERSION
ARG GROUPER_VERSION
ARG TOMCAT_VERSION
ARG JAVA_HOME

ENV GROUPER_VERSION=$GROUPER_VERSION \
    GROUPER_CONTAINER_VERSION=$GROUPER_CONTAINER_VERSION \
    TOMCAT_VERSION=$TOMCAT_VERSION \
    JAVA_HOME=/usr/lib/jvm/java-17-amazon-corretto \
    PATH=$PATH:$JAVA_HOME/bin \
    GROUPER_HOME=/opt/grouper/grouperWebapp/WEB-INF

COPY --from=stage /tmp/stage/grouper/$GROUPER_VERSION/container /opt

COPY container_files/usr-local-bin/ /usr/local/bin/

# Final cleanup and normalization:
# - Ensure scripts are executable
# - Normalize line endings on /usr/local/bin/*
# - Run project-specific cleanup routine to slim the image
RUN chmod +x /usr/local/bin/*.sh \
  && /tmp/container_files/usr-local-bin/containerDockerfileInstallDos2unix.sh /usr/local/bin/ \
  && /usr/local/bin/containerDockerfileCleanupGrouper.sh

# testing container
# see output with  docker build . --tag my:grouper
# DOCKER_BUILDKIT=0 docker build --progress=plain -t mygrouper .
# docker run --detach --name mygrouper mygrouper:latest
# docker exec -it mygrouper bash

WORKDIR /opt/grouper/grouperWebapp/WEB-INF/

# Expose common HTTP/HTTPS and Tomcat ports. Map as needed at runtime with -p.
EXPOSE 80 443 8080 8443

# You can define a real HEALTHCHECK command if you want active health probing
HEALTHCHECK NONE

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Debug alternatives (uncomment to test networking or keep container alive):
#ENTRYPOINT ["ping"]
#CMD ["google.com"]
