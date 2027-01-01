variable "aws_region" {
    description = "region de aws para desplegar los recursos"
    type = string
    default = "us-east-1"
}

variable "environment" {
    description = "entorno de ejcucion dev, qa, prod"
    type = string
    default = "dev"
}

variable "data_lake_zones" {
    description = "capas del data lake"
    type = map(object({
      bucket_name = string
      enable_versioning = bool
    }))
}