resource "huaweicloud_vpc" "main" {
  name = "vpc-main"
  cidr = "192.168.0.0/16"
}

resource "huaweicloud_vpc_subnet" "main" {
  name              = "subnet-main"
  cidr              = "192.168.0.0/24"
  gateway_ip        = "192.168.0.1"
  vpc_id            = huaweicloud_vpc.main.id
  availability_zone = var.availability_zone
}

resource "huaweicloud_obs_bucket" "main" {
  bucket     = var.obs_bucket_name
  acl        = "private"
  encryption = true
}

resource "huaweicloud_modelarts_network" "main" {
  name = "network-modelarts"
  cidr = "172.18.0.0/16"
}

resource "huaweicloud_lts_group" "main" {
  group_name  = "lts-group-modelarts"
  ttl_in_days = 30
}

resource "huaweicloud_lts_stream" "main" {
  group_id    = huaweicloud_lts_group.main.id
  stream_name = "lts-stream-modelarts"
}