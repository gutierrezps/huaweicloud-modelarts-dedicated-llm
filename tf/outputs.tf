output "ecs_eip" {
  value = huaweicloud_vpc_eip.main.address
}

output "swr_login_command" {
  value = "${huaweicloud_swr_temporary_login_command.main.x_swr_docker_login} swr.sa-brazil-1.myhuaweicloud.com"
}