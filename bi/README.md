# Business Intelligence Integration

This module documents how to connect a BI tool to the analytics warehouse and
embed dashboards inside WordPress.

## Metabase Automation

- `metabase-connection.yaml` – Example configuration for provisioning a
  Metabase database connection and collection via the Metabase API.
- `scripts/create-metabase-resources.sh` – Shell script that uses the Metabase
  API to apply the configuration and generate a signed embed URL.

## Workflow Overview

1. **Configure Environment Variables**
   - Copy `scripts/.env.example` to `scripts/.env` and set the Metabase admin
     credentials and session token.

2. **Run the Provisioning Script**
   - Execute `scripts/create-metabase-resources.sh` to create or update the
     PostgreSQL connection, upload the sample question/dashboard, and output a
     signed iframe URL suitable for WordPress embeds.

3. **Embed in WordPress**
   - Update the iframe src in `wordpress/dashboard-template.php` or use the
     `[spotlight_dashboard]` shortcode filter to inject the signed URL.

4. **Schedule Refreshes**
   - Use the Metabase UI or API to schedule dashboard caches aligned with ETL
     completion times recorded in the `etl_runs` table.

5. **Access Control**
   - Grant the Metabase service user read-only database access via the
     `analytics_readonly` role created by Terraform.

## Alternative BI Tools

- **Looker Studio**: Create a data source using the PostgreSQL connector and
  publish the report with embed permissions restricted to authenticated users.
- **Tableau**: Use Tableau Bridge or Tableau Cloud with the warehouse and embed
  using Tableau’s Trusted Tickets API. Update the shortcode filter to inject the
  trusted ticket URL.

