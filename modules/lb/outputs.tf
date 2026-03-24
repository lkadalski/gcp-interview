output "lb_ip_address" {
  value = google_compute_global_address.lb_ip.address
}

output "lb_url" {
  value = "http://${google_compute_global_address.lb_ip.address}"
}
output "waf_policy_name" {
  value = google_compute_security_policy.waf.name
}
