variable "hwc_access_key" {
  type        = string
  description = "Access Key (AK) of your Huawei Cloud account or IAM User"
}

variable "hwc_secret_key" {
  type        = string
  sensitive   = true
  description = "Secret Access Key (SK) of your Huawei Cloud account or IAM User"
}

variable "region" {
  type        = string
  description = "Region where cloud resources will be deployed by default"
}

variable "availability_zone" {
  type        = string
  description = "AZ where cloud resources will be deployed, when relevant"
}

variable "default_password" {
  type        = string
  sensitive   = true
  description = "Default password for resources"
}

variable "obs_bucket_name" {
  type        = string
  description = "OBS bucket name where model weights will be stored"
}

variable "swr_org_name" {
  type        = string
  description = "Name of the SWR Organization to be created in order to store the vLLM container image. Must be globally unique."
}