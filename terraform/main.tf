module "s3_data_lake" {
    source = "./modules/s3_data_lake"
    for_each = var.data_lake_zones

    bucket_name = each.value.bucket_name
    environment = var.environment
    enable_versioning = each.value.enable_versioning
}