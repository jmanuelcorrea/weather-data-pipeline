output "data_lake_buckets_ids" {
    value = {for k,v in module.s3_data_lake : k => v.bucket_id}
}

output "data_lake_buckets_arns" {
    value = {for k,v in module.s3_data_lake : k => v.bucket_arn}
  
}


