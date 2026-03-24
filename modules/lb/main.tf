resource "google_compute_global_address" "lb_ip" {
  name = "${var.environment}-app-lb-ip"
}
# ==================== CLOUD ARMOR WAF POLICY ====================
resource "google_compute_security_policy" "waf" {
  name        = "${var.environment}-waf-policy"
  description = "WAF with OWASP Core Rule Set (v33) for DevOps interview task"

  # Rule 1: SQL Injection protection
  rule {
    action   = "deny(403)"
    priority = 1000
    preview  = false

    match {
      expr {
        expression = "evaluatePreconfiguredWaf('sqli-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "Block SQL Injection (OWASP CRS v33 - sensitivity 1)"
  }

  # Rule 2: XSS protection
  rule {
    action   = "deny(403)"
    priority = 1010
    preview  = false

    match {
      expr {
        expression = "evaluatePreconfiguredWaf('xss-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "Block Cross-Site Scripting (OWASP CRS v33 - sensitivity 1)"
  }

  # Rule 3: Local & Remote File Inclusion
  rule {
    action   = "deny(403)"
    priority = 1020
    preview  = false

    match {
      expr {
        expression = "evaluatePreconfiguredWaf('lfi-v33-stable', {'sensitivity': 1}) || evaluatePreconfiguredWaf('rfi-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "Block LFI / RFI attacks"
  }

  # Rule 4: Rate limiting (100 requests na 60 sekund na IP)
  rule {
    action   = "throttle"
    priority = 2000
    preview  = false

    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }

    rate_limit_options {
      conform_action = "allow"
      exceed_action  = "deny(429)"

      rate_limit_threshold {
        count        = 100
        interval_sec = 60
      }
    }
    description = "Rate limit: 100 req / 60s per IP"
  }

  # Default rule – allow all other traffic
  rule {
    action   = "allow"
    priority = 2147483647

    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
    description = "Default allow"
  }
}
resource "google_compute_region_network_endpoint_group" "cloudrun_neg" {
  name                  = "${var.environment}-cloudrun-neg"
  region                = var.region
  network_endpoint_type = "SERVERLESS"

  cloud_run {
    service = var.cloudrun_service_name
  }
}

resource "google_compute_backend_service" "backend" {
  name                  = "${var.environment}-cloudrun-backend"
  protocol              = "HTTP"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  security_policy       = google_compute_security_policy.waf.id

  backend {
    group = google_compute_region_network_endpoint_group.cloudrun_neg.id
  }

  log_config {
    enable      = true
    sample_rate = 1.0
  }
}

resource "google_compute_url_map" "url_map_v2" {
  name            = "${var.environment}-url-map-v2"
  default_service = google_compute_backend_service.backend.id

  host_rule {
    hosts        = ["*"]
    path_matcher = "https-redirect"
  }

  path_matcher {
    name            = "https-redirect"
    default_service = google_compute_backend_service.backend.id

    path_rule {
      paths   = ["/*"]
      service = google_compute_backend_service.backend.id
    }
  }
}

resource "google_compute_ssl_certificate" "self_signed" {
  name        = "${var.environment}-self-signed-cert"
  private_key = tls_private_key.key.private_key_pem
  certificate = tls_self_signed_cert.cert.cert_pem
}

resource "tls_private_key" "key" {
  algorithm = "RSA"
}

resource "tls_self_signed_cert" "cert" {
  private_key_pem = tls_private_key.key.private_key_pem

  subject {
    common_name = "example.com"
  }

  validity_period_hours = 8760 # 1 rok
  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
  ]
}
resource "google_compute_target_https_proxy" "https_proxy" {
  name             = "${var.environment}-https-proxy"
  url_map          = google_compute_url_map.url_map_v2.id
  ssl_certificates = [google_compute_ssl_certificate.self_signed.id]
}

resource "google_compute_global_forwarding_rule" "https" {
  name       = "${var.environment}-lb-https"
  target     = google_compute_target_https_proxy.https_proxy.id
  ip_address = google_compute_global_address.lb_ip.address
  port_range = "443"
}

resource "google_compute_target_http_proxy" "http_proxy" {
  name    = "${var.environment}-http-proxy"
  url_map = google_compute_url_map.url_map_v2.id
}

resource "google_compute_global_forwarding_rule" "http" {
  name       = "${var.environment}-lb-http"
  target     = google_compute_target_http_proxy.http_proxy.id
  ip_address = google_compute_global_address.lb_ip.address
  port_range = "80"
}
