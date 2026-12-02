# PREVENTATIVE: only images from our own registry may run on the cluster
resource "google_binary_authorization_policy" "policy" {
  global_policy_evaluation_mode = "ENABLE"

  default_admission_rule {
    evaluation_mode  = "ALWAYS_DENY"
    enforcement_mode = "ENFORCED_BLOCK_AND_AUDIT_LOG"
  }

  admission_whitelist_patterns {
    name_pattern = "us-central1-docker.pkg.dev/clgcporg10-167/apps/*"
  }
}

# DETECTIVE: alert on IAM policy and firewall changes
resource "google_logging_metric" "iam_fw_changes" {
  name   = "iam-and-firewall-changes"
  filter = "protoPayload.methodName=(\"SetIamPolicy\" OR \"storage.setIamPermissions\" OR \"v1.compute.firewalls.insert\" OR \"v1.compute.firewalls.patch\")"
  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
  }
}

resource "google_monitoring_notification_channel" "email" {
  display_name = "Security email"
  type         = "email"
  labels = {
    email_address = var.alert_email
  }
}

resource "google_monitoring_alert_policy" "iam_fw_changes" {
  display_name          = "IAM or firewall change detected"
  combiner              = "OR"
  notification_channels = [google_monitoring_notification_channel.email.id]

  conditions {
    display_name = "change detected"
    condition_threshold {
      filter          = "metric.type=\"logging.googleapis.com/user/${google_logging_metric.iam_fw_changes.name}\" AND resource.type=\"global\""
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      duration        = "0s"
      aggregations {
        alignment_period   = "60s"
        per_series_aligner = "ALIGN_COUNT"
      }
    }
  }
}
