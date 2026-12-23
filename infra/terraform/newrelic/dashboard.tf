# Not using dashbaord as IaC, the imported JSON breaks when I copy from the manual one i created

# resource "newrelic_one_dashboard_json" "dashboard" {
#   json = file("${path.module}/dashboard.json")
# }

# output "dashboard_url" {
#   description = "The URL for viewing the dashboard"
#   value       = newrelic_one_dashboard_json.dashboard.permalink
# }

# output "dashboard_guid" {
#   description = "The unique entity identifier of the dashboard in New Relic"
#   value       = newrelic_one_dashboard_json.dashboard.guid
# }