locals {
  analytics_schema = "public"
}

provider "postgresql" {
  host            = var.db_host
  port            = var.db_port
  database        = var.db_name
  username        = var.db_user
  password        = var.db_password
  sslmode         = var.db_sslmode
}

resource "postgresql_extension" "uuid_ossp" {
  name = "uuid-ossp"
}

resource "postgresql_role" "analytics_readonly" {
  name             = "analytics_readonly"
  login            = false
  skip_drop_role   = true
  create_database  = false
  create_role      = false
  inherit          = true
  replication      = false
  bypass_rls       = false
  valid_until      = "infinity"
  search_path      = [local.analytics_schema]
}

resource "postgresql_table" "businesses" {
  name      = "businesses"
  schema    = local.analytics_schema

  owner     = var.db_user

  depends_on = [postgresql_extension.uuid_ossp]

  column {
    name = "id"
    type = "uuid"
    default = "uuid_generate_v4()"
  }

  column {
    name = "name"
    type = "text"
    null = false
  }

  column {
    name = "category"
    type = "text"
    null = true
  }

  column {
    name = "location"
    type = "text"
    null = true
  }

  column {
    name = "created_at"
    type = "timestamp with time zone"
    default = "now()"
  }

  primary_key {
    name   = "businesses_pkey"
    columns = ["id"]
  }
}

resource "postgresql_table" "metrics_daily" {
  name      = "metrics_daily"
  schema    = local.analytics_schema
  owner     = var.db_user

  column {
    name = "business_id"
    type = "uuid"
    null = false
  }

  column {
    name = "metric_date"
    type = "date"
    null = false
  }

  column {
    name = "metric_name"
    type = "text"
    null = false
  }

  column {
    name = "metric_value"
    type = "numeric"
    null = false
  }

  column {
    name = "ingested_at"
    type = "timestamp with time zone"
    default = "now()"
  }

  primary_key {
    name    = "metrics_daily_pkey"
    columns = ["business_id", "metric_date", "metric_name"]
  }

  foreign_key {
    name = "metrics_daily_business_id_fkey"
    columns = ["business_id"]
    references {
      schema  = local.analytics_schema
      name    = postgresql_table.businesses.name
      columns = ["id"]
    }
    on_delete = "CASCADE"
  }
}

resource "postgresql_table" "etl_runs" {
  name      = "etl_runs"
  schema    = local.analytics_schema
  owner     = var.db_user

  column {
    name = "id"
    type = "uuid"
    default = "uuid_generate_v4()"
  }

  column {
    name = "pipeline_name"
    type = "text"
    null = false
  }

  column {
    name = "status"
    type = "text"
    null = false
  }

  column {
    name = "started_at"
    type = "timestamp with time zone"
    null = false
  }

  column {
    name = "finished_at"
    type = "timestamp with time zone"
    null = true
  }

  column {
    name = "records_processed"
    type = "integer"
    null = true
  }

  column {
    name = "error_message"
    type = "text"
    null = true
  }

  primary_key {
    name    = "etl_runs_pkey"
    columns = ["id"]
  }
}

resource "postgresql_grant" "grant_readonly" {
  database    = var.db_name
  schema      = local.analytics_schema
  object_type = "table"
  privileges  = ["SELECT"]
  roles       = [postgresql_role.analytics_readonly.name]
  objects     = [
    postgresql_table.businesses.name,
    postgresql_table.metrics_daily.name,
    postgresql_table.etl_runs.name
  ]
}
