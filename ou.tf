data "aws_organizations_organization" "org" {}

locals {
  root_id        = data.aws_organizations_organization.org.roots[0].id
  yaml           = yamldecode(file(var.yaml_path))
  ou_root        = local.yaml["ou-tree"][0]
  policy_files   = { for p in local.yaml.scp : p.name => p.filepath }
  root_scp_names = try(local.ou_root.scp, [])

  # 5階層フラット展開（再帰なし）
  level1 = [for c in try(local.ou_root.children, []) : {
    path = c.name, name = c.name, parent_path = "ROOT", scp = try(c.scp, []), children = try(c.children, [])
  }]
  level2 = flatten([for p in local.level1 : [
    for c in try(p.children, []) : {
      path = "${p.path}/${c.name}", name = c.name, parent_path = p.path, scp = try(c.scp, []), children = try(c.children, [])
    }
  ]])
  level3 = flatten([for p in local.level2 : [
    for c in try(p.children, []) : {
      path = "${p.path}/${c.name}", name = c.name, parent_path = p.path, scp = try(c.scp, []), children = try(c.children, [])
    }
  ]])
  level4 = flatten([for p in local.level3 : [
    for c in try(p.children, []) : {
      path = "${p.path}/${c.name}", name = c.name, parent_path = p.path, scp = try(c.scp, []), children = try(c.children, [])
    }
  ]])
  level5 = flatten([for p in local.level4 : [
    for c in try(p.children, []) : {
      path = "${p.path}/${c.name}", name = c.name, parent_path = p.path, scp = try(c.scp, []), children = []
    }
  ]])

  l1_map = { for ou in local.level1 : ou.path => ou }
  l2_map = { for ou in local.level2 : ou.path => ou }
  l3_map = { for ou in local.level3 : ou.path => ou }
  l4_map = { for ou in local.level4 : ou.path => ou }
  l5_map = { for ou in local.level5 : ou.path => ou }
}

# ---- OU (boldlink/organizations/aws) —— ドキュメントの入力定義に一致 ----
module "ou_level1" {
  source       = "boldlink/organizations/aws"
  version      = ">= 1.0.0"
  for_each     = local.l1_map
  ou_name      = each.value.name
  ou_parent_id = local.root_id
  tags         = var.tags
}

module "ou_level2" {
  source       = "boldlink/organizations/aws"
  version      = ">= 1.0.0"
  for_each     = local.l2_map
  ou_name      = each.value.name
  ou_parent_id = module.ou_level1[each.value.parent_path].ou_id[0]
  tags         = var.tags
}

module "ou_level3" {
  source       = "boldlink/organizations/aws"
  version      = ">= 1.0.0"
  for_each     = local.l3_map
  ou_name      = each.value.name
  ou_parent_id = module.ou_level2[each.value.parent_path].ou_id[0]
  tags         = var.tags
}

module "ou_level4" {
  source       = "boldlink/organizations/aws"
  version      = ">= 1.0.0"
  for_each     = local.l4_map
  ou_name      = each.value.name
  ou_parent_id = module.ou_level3[each.value.parent_path].ou_id[0]
  tags         = var.tags
}

module "ou_level5" {
  source       = "boldlink/organizations/aws"
  version      = ">= 1.0.0"
  for_each     = local.l5_map
  ou_name      = each.value.name
  ou_parent_id = module.ou_level4[each.value.parent_path].ou_id[0]
  tags         = var.tags
}

# OU path -> id
locals {
  ou_ids_by_path = merge(
    { for k, m in module.ou_level1 : k => m.ou_id[0] },
    { for k, m in module.ou_level2 : k => m.ou_id[0] },
    { for k, m in module.ou_level3 : k => m.ou_id[0] },
    { for k, m in module.ou_level4 : k => m.ou_id[0] },
    { for k, m in module.ou_level5 : k => m.ou_id[0] },
  )

  # policy_name => そのポリシーを要求している OU path の配列（全階層）
  policy_paths = {
    for pname, _ in local.policy_files :
    pname => concat(
      [for p, ou in local.l1_map : p if contains(ou.scp, pname)],
      [for p, ou in local.l2_map : p if contains(ou.scp, pname)],
      [for p, ou in local.l3_map : p if contains(ou.scp, pname)],
      [for p, ou in local.l4_map : p if contains(ou.scp, pname)],
      [for p, ou in local.l5_map : p if contains(ou.scp, pname)],
    )
  }

  # policy_name => 実ターゲットID（Root + 各OU）
  scp_target_ids = {
    for pname, _ in local.policy_files :
    pname => distinct(concat(
      contains(local.root_scp_names, pname) ? [local.root_id] : [],
      [for path in local.policy_paths[pname] : local.ou_ids_by_path[path]]
    ))
  }
}
