#!/bin/sh
# Runs once, when the database volume is created.
set -eu
psql -v ON_ERROR_STOP=1 -U meet -d meet -v password="$KEYCLOAK_DB_PASSWORD" <<'SQL'
CREATE ROLE keycloak LOGIN PASSWORD :'password';
CREATE DATABASE keycloak OWNER keycloak;
SQL
