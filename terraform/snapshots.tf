resource "yandex_compute_snapshot_schedule" "daily_backup" {
  name             = "diplom-daily-snapshots"
  description      = "Daily snapshots of all VM boot disks with 7-day retention"
  retention_period = "168h"

  schedule_policy {
    expression = "0 3 * * *"
  }

  snapshot_spec {
    description = "Daily automated backup"
  }

  disk_ids = [
    yandex_compute_instance.bastion.boot_disk.0.disk_id,
    yandex_compute_instance.web_1.boot_disk.0.disk_id,
    yandex_compute_instance.web_2.boot_disk.0.disk_id,
    yandex_compute_instance.zabbix.boot_disk.0.disk_id,
    yandex_compute_instance.elasticsearch.boot_disk.0.disk_id,
    yandex_compute_instance.kibana.boot_disk.0.disk_id,
  ]
}
