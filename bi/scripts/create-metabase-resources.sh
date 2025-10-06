#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Missing ${ENV_FILE}. Copy .env.example and populate credentials." >&2
  exit 1
fi

# shellcheck disable=SC1090
source "${ENV_FILE}"

: "${METABASE_URL:?METABASE_URL is required}"
: "${METABASE_EMAIL:?METABASE_EMAIL is required}"
: "${METABASE_PASSWORD:?METABASE_PASSWORD is required}"
: "${DB_HOST:?DB_HOST is required}"
: "${DB_PORT:?DB_PORT is required}"
: "${DB_NAME:?DB_NAME is required}"
: "${DB_USER:?DB_USER is required}"
: "${DB_PASSWORD:?DB_PASSWORD is required}"

for cmd in curl jq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Required dependency '$cmd' not found on PATH." >&2
    exit 1
  fi
done

SESSION_TOKEN=$(curl -sS -X POST "${METABASE_URL}/api/session" \
  -H 'Content-Type: application/json' \
  -d "{\"username\":\"${METABASE_EMAIL}\",\"password\":\"${METABASE_PASSWORD}\"}" | jq -r '.id')

if [[ -z "${SESSION_TOKEN}" || "${SESSION_TOKEN}" == "null" ]]; then
  echo "Failed to authenticate with Metabase." >&2
  exit 1
fi

echo "Authenticated with Metabase." >&2

metabase_api() {
  local method=$1
  local path=$2
  local data=${3:-}

  if [[ -n "$data" ]]; then
    curl -sS -X "$method" "${METABASE_URL}${path}" \
      -H "Content-Type: application/json" \
      -H "X-Metabase-Session: ${SESSION_TOKEN}" \
      -d "$data"
  else
    curl -sS -X "$method" "${METABASE_URL}${path}" \
      -H "Content-Type: application/json" \
      -H "X-Metabase-Session: ${SESSION_TOKEN}"
  fi
}

DB_PAYLOAD=$(jq -n \
  --arg name "Local Service Spotlight Warehouse" \
  --arg engine "postgres" \
  --arg host "${DB_HOST}" \
  --argjson port "${DB_PORT}" \
  --arg dbname "${DB_NAME}" \
  --arg user "${DB_USER}" \
  --arg password "${DB_PASSWORD}" '{
    name: $name,
    engine: $engine,
    details: {
      host: $host,
      port: $port,
      dbname: $dbname,
      user: $user,
      password: $password,
      ssl: true
    }
  }')

EXISTING_DB_ID=$(metabase_api GET "/api/database" | jq -r '.data[] | select(.name == "Local Service Spotlight Warehouse") | .id' || true)

if [[ -n "${EXISTING_DB_ID}" ]]; then
  metabase_api PUT "/api/database/${EXISTING_DB_ID}" "${DB_PAYLOAD}" >/dev/null
  DATABASE_ID=${EXISTING_DB_ID}
  echo "Updated existing Metabase database (ID: ${DATABASE_ID})." >&2
else
  DATABASE_ID=$(metabase_api POST "/api/database" "${DB_PAYLOAD}" | jq -r '.id')
  echo "Created Metabase database (ID: ${DATABASE_ID})." >&2
fi

if [[ -z "${DATABASE_ID}" || "${DATABASE_ID}" == "null" ]]; then
  echo "Failed to determine database ID." >&2
  exit 1
fi

COLLECTION_PAYLOAD=$(jq -n '{name:"Spotlight Dashboards", color:"#509EE3", description:"Curated dashboards for Local Service Spotlight clients."}')
COLLECTION_ID=$(metabase_api GET "/api/collection" | jq -r '.data[] | select(.name == "Spotlight Dashboards") | .id' || true)

if [[ -n "${COLLECTION_ID}" ]]; then
  metabase_api PUT "/api/collection/${COLLECTION_ID}" "${COLLECTION_PAYLOAD}" >/dev/null
else
  COLLECTION_ID=$(metabase_api POST "/api/collection" "${COLLECTION_PAYLOAD}" | jq -r '.id')
fi

echo "Collection ID: ${COLLECTION_ID}" >&2

METRICS_QUERY=$(cat <<'SQL'
select b.name,
       m.metric_date,
       m.metric_name,
       m.metric_value,
       r.status as last_etl_status,
       r.finished_at as last_etl_finished_at
from metrics_daily m
join businesses b on b.id = m.business_id
left join lateral (
  select status, finished_at
  from etl_runs
  where pipeline_name = 'daily_metrics'
  order by finished_at desc
  limit 1
) r on true
where m.metric_date >= current_date - interval '30 days'
order by m.metric_date desc;
SQL
)

CARD_PAYLOAD=$(jq -n \
  --arg name "Daily Metrics Overview" \
  --argjson database_id "${DATABASE_ID}" \
  --arg query "${METRICS_QUERY}" '{
    name: $name,
    dataset_query: {
      type: "native",
      native: {
        query: $query,
        "template-tags": {}
      },
      database: ($database_id | tonumber)
    },
    display: "table",
    visualization_settings: {}
  }')

EXISTING_CARD_ID=$(metabase_api GET "/api/card" | jq -r '.[] | select(.name == "Daily Metrics Overview") | .id' || true)

if [[ -n "${EXISTING_CARD_ID}" ]]; then
  CARD_ID=${EXISTING_CARD_ID}
  metabase_api PUT "/api/card/${CARD_ID}" "${CARD_PAYLOAD}" >/dev/null
else
  CARD_ID=$(metabase_api POST "/api/card" "${CARD_PAYLOAD}" | jq -r '.id')
fi

echo "Card ID: ${CARD_ID}" >&2

DASHBOARD_PAYLOAD=$(jq -n \
  --arg name "Client Performance Dashboard" \
  --arg description "Daily metrics with ETL health indicators." '{name:$name,description:$description}')

DASHBOARD_ID=$(metabase_api GET "/api/dashboard" | jq -r '.[] | select(.name == "Client Performance Dashboard") | .id' || true)

if [[ -n "${DASHBOARD_ID}" ]]; then
  metabase_api PUT "/api/dashboard/${DASHBOARD_ID}" "${DASHBOARD_PAYLOAD}" >/dev/null
else
  DASHBOARD_ID=$(metabase_api POST "/api/dashboard" "${DASHBOARD_PAYLOAD}" | jq -r '.id')
fi

echo "Dashboard ID: ${DASHBOARD_ID}" >&2

DASHBOARD_CARDS=$(metabase_api GET "/api/dashboard/${DASHBOARD_ID}/cards")
HAS_CARD=$(jq --argjson card_id "${CARD_ID}" '.[] | select(.card.id == $card_id) | .id' <<<"${DASHBOARD_CARDS}" || true)

if [[ -z "${HAS_CARD}" ]]; then
  metabase_api POST "/api/dashboard/${DASHBOARD_ID}/cards" \
    "$(jq -n --argjson card_id "${CARD_ID}" '{cardId:$card_id,parameter_mappings:[],col:0,row:0,sizeX:24,sizeY:14})" >/dev/null
fi

echo "Dashboard updated with card." >&2

metabase_api POST "/api/dashboard/${DASHBOARD_ID}/publish" '{}' >/dev/null || true
EMBED_SECRET=$(metabase_api GET "/api/setting" | jq -r '.[] | select(.key == "embedding-secret-key") | .value')

if [[ -z "${EMBED_SECRET}" || "${EMBED_SECRET}" == "null" ]]; then
  EMBED_SECRET=$(uuidgen | tr 'A-Z' 'a-z')
  metabase_api PUT "/api/setting/embedding-secret-key" "{\"value\":\"${EMBED_SECRET}\"}" >/dev/null
fi

SIGNED_URL=$(metabase_api POST "/api/embed/dashboard/${DASHBOARD_ID}/token" \
  "{\"resource\":{\"dashboard\":${DASHBOARD_ID}},\"params\":{}}" | jq -r '.token' | \
  awk -v url="${METABASE_URL}" '{print url "/embed/dashboard/" $1 "#bordered=true&titled=true"}')

echo "Signed embed URL: ${SIGNED_URL}"
