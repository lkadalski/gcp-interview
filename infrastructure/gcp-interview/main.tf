resource "google_project_service" "enabled_apis" {
  for_each = toset([
    "compute.googleapis.com",
    "run.googleapis.com",
    "sqladmin.googleapis.com",
    "servicenetworking.googleapis.com",
    "storage.googleapis.com",
    "vpcaccess.googleapis.com"
  ])
  project = var.project_id
  service = each.key

  disable_dependent_services = false
  disable_on_destroy         = false
}

module "network" {
  source      = "../../modules/vpc"
  environment = var.environment
  region      = var.region
  depends_on  = [google_project_service.enabled_apis]
}

module "database" {
  source = "../../modules/cloudsql"

  environment = var.environment
  region      = var.region
  vpc_id      = module.network.vpc_id
  depends_on  = [module.network, google_project_service.enabled_apis]
}

module "storage" {
  source = "../../modules/gcs"

  project_id        = var.project_id
  region            = var.region
  environment       = var.environment
  cloudrun_sa_email = module.iam.cloudrun_sa_email
  depends_on        = [module.iam]
}

module "loadbalancer" {
  source = "../../modules/lb"

  project_id            = var.project_id
  region                = var.region
  environment           = var.environment
  cloudrun_service_name = module.cloudrun.service_name
  depends_on            = [module.cloudrun]
}

module "iam" {
  source = "../../modules/iam"

  project_id = var.project_id
}

module "cloudrun" {
  source = "../../modules/cloudrun"

  environment           = var.environment
  region                = var.region
  vpc_connector_id      = module.network.vpc_connector_id
  service_account_email = module.iam.cloudrun_sa_email
  scale_max             = 10
  scale_min             = 0
  depends_on            = [module.network, module.database, module.iam, google_project_service.enabled_apis]
}

output "cloud_run_url" {
  value = module.cloudrun.service_url
}

output "cloud_run_direct_url" {
  value = module.cloudrun.service_url
}

output "load_balancer_url" {
  value = module.loadbalancer.lb_url
}

output "load_balancer_ip" {
  value = module.loadbalancer.lb_ip_address
}

output "gcs_bucket" {
  value = module.storage.bucket_name
}

output "db_private_ip" {
  value = module.database.private_ip
}
