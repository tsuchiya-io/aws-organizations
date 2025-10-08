# scp.tf
module "scp_policies" {
  source  = "boldlink/scp/aws"
  version = ">= 1.1.0"

  for_each   = local.policy_files
  name       = each.key
  content    = file(each.value) # JSON文字列を content に渡す 
  target_ids = local.scp_target_ids[each.key]

  # 任意:
  # type        = "SERVICE_CONTROL_POLICY"
  # description = "SCP: ${each.key}"
}