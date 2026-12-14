# CLAUDE.md

Grouper container build: the Dockerfile and the startup scripts in
container_files/usr-local-bin (entrypoint.sh, library*.sh).

## Environment variables

- Every setting a deployer sets is named GROUPER_*. Do not add settings
  with any other prefix.
- When a third-party tool needs its own variable (JAVA_HOME,
  PLAYWRIGHT_BROWSERS_PATH, ...), do not make it a setting.  Derive it
  from a GROUPER_ setting or hardcode it, and write it explicitly into
  /opt/grouper/grouperEnv.sh in setupFiles_storeEnvVars
  (librarySetupFiles.sh), the way JAVA_HOME is written from
  GROUPER_JAVA_HOME.
- Do not widen the "^declare -x GROUPER" grep in setupFiles_storeEnvVars.
- Prefer a hardcoded path over a new setting unless there is a real need
  to change it.
- Default a GROUPER_ setting in libraryPrep.sh only if it is empty, and
  log each export with the "grouperContainer; INFO: (file-function)"
  prefix, like the existing code.

## Branches

Branches are named by version (e.g. 7.10.1, 6.6.0, 4.27.0). New work goes
in the v7 branch only.
