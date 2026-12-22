#!/bin/sh
set -eu

run_sql() {
    psql -X --set=ON_ERROR_STOP=1 --dbname="$1" --file="$2"
}

database_exists() {
    psql -X --set=ON_ERROR_STOP=1 --dbname=postgres --tuples-only --no-align \
        --command="SELECT 1 FROM pg_database WHERE datname = '$1'"
}

table_exists() {
    psql -X --set=ON_ERROR_STOP=1 --dbname="$1" --tuples-only --no-align \
        --command="SELECT to_regclass('$2') IS NOT NULL"
}

main_exists=$(database_exists sgte-db01)
if [ "$main_exists" != 1 ]; then
    run_sql postgres /sql/backend/00_crear_base.sql
fi
main_schema_exists=$(table_exists sgte-db01 sistema.usuarios)
if [ "$main_schema_exists" = f ]; then
    run_sql sgte-db01 /sql/backend/01_crear_esquema.sql
fi
run_sql sgte-db01 /sql/backend/02_catalogos_demo_uteq.sql
run_sql sgte-db01 /setup/cuentas-demo.sql
run_sql sgte-db01 /sql/backend/03_flujos_demo_uteq.sql

aux_exists=$(database_exists sga-auxiliar01)
if [ "$aux_exists" != 1 ]; then
    run_sql postgres /sql/aux/00_crear_base.sql
fi
aux_schema_exists=$(table_exists sga-auxiliar01 public.usuarios)
if [ "$aux_schema_exists" = f ]; then
    run_sql sga-auxiliar01 /sql/aux/01_crear_esquema.sql
fi
run_sql sga-auxiliar01 /sql/aux/02_datos_demo_uteq.sql
