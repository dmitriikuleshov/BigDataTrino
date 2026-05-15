#!/usr/bin/env bash
set -euo pipefail

docker compose exec -T trino trino --file /scripts/trino/01_build_snowflake.sql
docker compose exec -T trino trino --file /scripts/trino/02_build_reports.sql
