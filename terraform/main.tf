provider "aws" {
  region  = "eu-north-1"
  profile = var.aws_profile

  default_tags {
    tags = {
      Project = "pfa-zero-trust"
    }
  }
}

data "aws_caller_identity" "current" {}

# Sends alerts only: a budget does not stop spending.
resource "aws_budgets_budget" "monthly" {
  name         = "pfa-monthly"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  # Count usage before credits, otherwise no alert fires until they run out.
  cost_types {
    include_credit = false
    include_refund = false
  }

  dynamic "notification" {
    for_each = [50, 80, 100]
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = [var.alert_email]
    }
  }
}

output "aws_project_id" {
  value     = data.aws_caller_identity.current.account_id
  sensitive = true
}
