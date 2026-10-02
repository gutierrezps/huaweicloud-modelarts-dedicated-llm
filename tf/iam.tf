resource "huaweicloud_identityv5_policy" "main" {
  name = "ecs-model-download-agency-policy"
  policy_document = jsonencode(
    {
      "Version" : "5.0",
      "Statement" : [
        {
          "Effect" : "Allow",
          "Action" : [
            "kms:cmk:get",
            "kms:cmk:list",
            "kms:dek:create",
            "kms:dek:encrypt",
            "kms:dek:decrypt",
            "obs:bucket:listAllMyBuckets",
            "obs:bucket:listBucket",
            "obs:object:getObject",
            "obs:object:getObjectAcl",
            "obs:object:putObject"
          ]
        }
      ]
  })
}

resource "huaweicloud_identity_agency" "main" {
  name                  = "ecs-model-download-agency"
  delegated_domain_name = "op_svc_ecs"

  all_resources_roles = []

  lifecycle {
    ignore_changes = [
      # Issue where this legacy argument is always updated to "null" when
      # delegating access to a cloud service like ECS (op_svc_ecs)
      delegated_service_name
    ]
  }
}

resource "huaweicloud_identityv5_policy_agency_attach" "main" {
  policy_id = huaweicloud_identityv5_policy.main.id
  agency_id = huaweicloud_identity_agency.main.id
}
