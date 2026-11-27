resource "huaweicloud_swr_organization" "main" {
  name = var.swr_org_name
}

resource "huaweicloud_swr_temporary_login_command" "main" {}