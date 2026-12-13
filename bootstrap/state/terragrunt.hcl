inputs = {
  aws_region         = get_env("AWS_REGION")
  expected_account_id = get_env("AWS_ACCOUNT_ID")
  state_bucket_name  = get_env("STATE_BUCKET_NAME")

  tags = {
    Environment = "shared"
    Owner       = get_env("RESOURCE_OWNER")
  }
}
