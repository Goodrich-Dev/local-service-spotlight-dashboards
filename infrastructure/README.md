# Warehouse Infrastructure

This directory contains Terraform configuration for provisioning the analytics
warehouse schema required by the Local Service Spotlight dashboards. The
configuration targets a managed PostgreSQL instance, but the pattern can be
adapted to self-hosted Postgres or cloud data warehouses such as BigQuery.

## Contents

- `terraform/` – Terraform configuration that creates the required database
  tables and roles.
- `.env.example` – Example environment variables used to keep credentials out of
  version control.

## Prerequisites

1. Install [Terraform](https://developer.hashicorp.com/terraform/downloads)
   version 1.4 or newer.
2. Ensure that the target PostgreSQL instance is reachable from the machine
   running Terraform. For managed services (e.g., RDS, Cloud SQL), set up a
   bastion host or VPN as needed.
3. Create a least-privileged database user with permissions to manage schemas,
   tables, and grants within the analytics database.
4. Copy `.env.example` to `.env` and populate the secrets:

   ```bash
   cp infrastructure/.env.example infrastructure/.env
   ```

   Update the `.env` file with the connection credentials for the
   provisioning user.

## Usage

1. Export the environment variables stored in `.env`:

   ```bash
   set -a
   source infrastructure/.env
   set +a
   ```

2. Initialize and apply the Terraform configuration:

   ```bash
   cd infrastructure/terraform
   terraform init
   terraform plan
   terraform apply
   ```

3. After the tables are created, provide application- or BI-specific users with
   read-only access by adding them to the `analytics_readonly` role that the
   Terraform code provisions.

## Extending the Configuration

- **BigQuery**: Replace the PostgreSQL provider with the
  [`google_bigquery` provider](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/bigquery_table)
  and translate the table definitions into BigQuery datasets and tables.
- **Secrets Management**: Instead of `.env`, integrate with a secret manager
  such as HashiCorp Vault, AWS Secrets Manager, or GCP Secret Manager. Update
  the provider configuration in `main.tf` to read credentials dynamically.
- **Automation**: Use CI/CD pipelines to run `terraform plan` for pull requests
  and `terraform apply` on merges to main.

