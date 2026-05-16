provider "aws" {
  region = var.region
}

# Required for ACM certificates used with CloudFront (must be in us-east-1)
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

