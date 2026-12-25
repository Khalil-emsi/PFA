variable "aws_profile" {
  description = "Local AWS CLI profile, refreshed with `aws login`"
  type        = string
  default     = "aws-toolkit"
}

variable "alert_email" {
  description = "Address that receives the budget alerts"
  type        = string
}

variable "monthly_budget_usd" {
  description = "Monthly amount the alerts are based on"
  type        = number
  default     = 10
}
