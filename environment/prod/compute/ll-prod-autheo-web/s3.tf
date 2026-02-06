module "images_cdn" {
  source = "C:/repos/autheo-network/launchlegends-aws-terraform-modules/images-cdn"

  project      = "ll-autheo-web"
  environment  = "prod"
  cost_center  = "PROD001"
}
