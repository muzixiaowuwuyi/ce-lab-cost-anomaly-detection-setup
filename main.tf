# modules/cost-anomaly-detection/main.tf
 
variable "alert_email" {
  description = "Email address for anomaly alert notifications"
  type        = string
}
 
variable "anomaly_threshold" {
  description = "Dollar amount threshold to trigger alerts"
  type        = number
  default     = 10
}
 
variable "monitored_services" {
  description = "List of AWS services to create custom monitors for"
  type        = list(string)
  default     = ["Amazon Elastic Compute Cloud - Compute"]
}
 
resource "aws_sns_topic" "cost_anomaly_alerts" {
  name = "cost-anomaly-alerts"
}
 
resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.cost_anomaly_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}
 
resource "aws_ce_anomaly_monitor" "all_services" {
  name              = "all-services-monitor"
  monitor_type      = "DIMENSIONAL"
  monitor_dimension = "SERVICE"
}
 
resource "aws_ce_anomaly_monitor" "per_service" {
  for_each     = toset(var.monitored_services)
  name         = "${lower(replace(each.value, " ", "-"))}-monitor"
  monitor_type = "CUSTOM"
 
  monitor_specification = jsonencode({
    Dimensions = {
      Key          = "SERVICE"
      Values       = [each.value]
      MatchOptions = ["EQUALS"]
    }
  })
}
 
resource "aws_ce_anomaly_subscription" "immediate" {
  name      = "all-services-immediate"
  frequency = "IMMEDIATE"
 
  monitor_arn_list = [aws_ce_anomaly_monitor.all_services.arn]
 
  subscriber {
    type    = "SNS"
    address = aws_sns_topic.cost_anomaly_alerts.arn
  }
 
  threshold_expression {
    dimension {
      key           = "ANOMALY_TOTAL_IMPACT_ABSOLUTE"
      values        = [tostring(var.anomaly_threshold)]
      match_options = ["GREATER_THAN_OR_EQUAL"]
    }
  }
}
 
output "sns_topic_arn" {
  value = aws_sns_topic.cost_anomaly_alerts.arn
}
 
output "all_services_monitor_arn" {
  value = aws_ce_anomaly_monitor.all_services.arn
}