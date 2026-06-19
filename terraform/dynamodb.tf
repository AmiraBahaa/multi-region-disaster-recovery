resource "aws_dynamodb_table" "sessions" {
  provider     = aws.primary
  name         = "${var.project_name}-sessions"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "session_id"

  attribute {
    name = "session_id"
    type = "S"
  }

  ttl {
    attribute_name = "expires_at"
    enabled        = true
  }

  replica {
    region_name = var.secondary_region
  }
}
