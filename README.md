# Дипломная работа по профессии «Системный администратор» Сидоренко Алексей

## 1. Доступ к развёрнутым сервисам
- **Сайт (Application Load Balancer):** http://51.250.65.106
- **Мониторинг (Zabbix 7.0 LTS):** http://89.169.131.124/zabbix (логин: `Admin`, пароль: `zabbix`)
- **Логи (Kibana 8.11.4):** http://84.252.131.137:5601 (раздел **Analytics → Discover**, Data View `Nginx Logs`)

## 2. Архитектура, решения и компромиссы
- **IaC и безопасность:** вся облачная инфраструктура описана в Terraform (`terraform/`), конфигурация ПО — в Ansible (`ansible/`). Ключ сервисного аккаунта и `terraform.tfvars` исключены из Git через `.gitignore`; в репозитории сохранён только шаблон `terraform.tfvars.example`.
- **Отказоустойчивость и зоны доступности:** вместо недоступной для размещения новых ресурсов зоны `ru-central1-b` использована `ru-central1-d`. Веб-серверы `web-1` (`ru-central1-a`) и `web-2` (`ru-central1-d`) разнесены по разным зонам, узлы ALB размещены в обеих зонах (`public-a`, `public-b`).
- **Квоты дисков:** из-за ограничений учебного облака (`network-hdd` — 20 ГБ на зону, `network-ssd` — 10 ГБ на зону) ВМ распределены поровну между зонами: `web-1`, `kibana` (HDD) и `zabbix` (SSD) — в `ru-central1-a`; `web-2`, `bastion` (HDD) и `elasticsearch` (SSD) — в `ru-central1-d`. На этапе разработки использовались прерываемые ВМ (`preemptible = true`), перед сдачей переведены в постоянно работающие (`preemptible = false`).
- **Сеть и изоляция:** один VPC (`diplom-vpc`), публичные и приватные подсети, выход приватных ВМ (`web-1`, `web-2`, `elasticsearch`) в интернет организован через NAT-шлюз (`shared_egress_gateway`). Настроены 6 Security Groups с минимально необходимыми портами; на `bastion` открыт только входящий TCP `22`.
- **Ansible Inventory без IP-адресов:** используются исключительно внутренние FQDN `*.ru-central1.internal` (`name == hostname` в Terraform), `ansible/inventory/hosts.yml` генерируется автоматически с подключением через `ProxyCommand` поверх `bastion`.
- **Стек ELK в Docker:** согласно рекомендации задания, Elasticsearch, Kibana и Filebeat (сбор `access.log` и `error.log` Nginx) развёрнуты в Docker-контейнерах версии `8.11.4`.
- **Мониторинг Zabbix:** Zabbix Agent 2 установлен на всех 6 ВМ; на `bastion` используются активные проверки (`Linux by Zabbix agent active`), чтобы не открывать входящий порт `10050`. Настроен отдельный USE-дашборд `USE Metrics (Diplom)` (CPU, RAM, Disk, Network + ошибки, HTTP Nginx через `stub_status`) с порогами (Thresholds).
- **Резервное копирование:** создано расписание ежедневных снапшотов `diplom-daily-snapshots` (`0 3 * * *`) для загрузочных дисков всех 6 ВМ со сроком хранения 7 дней (`168h` / `604800s`).

## 3. Ход работы и проверка работоспособности

### 3.1. Инфраструктура и Security Groups (Terraform)
![docs/img/01-yc-vms.png](docs/img/01-yc-vms.png)

![docs/img/02-yc-network-sg.png](docs/img/02-yc-network-sg.png)

### 3.2. Проверка сайта и балансировщика (`curl -v`)
```text
$ curl -v http://51.250.65.106:80
< HTTP/1.1 200 OK
< server: ycalb
< content-type: text/html
< x-served-by: web-1

$ curl -I http://51.250.65.106:80
HTTP/1.1 200 OK
server: ycalb
x-served-by: web-2
```

![docs/img/04-alb-site.png](docs/img/04-alb-site.png)

![docs/img/05-alb-health.png](docs/img/05-alb-health.png)

### 3.3. Мониторинг Zabbix (все 6 хостов и USE-дашборд)
![docs/img/06-zabbix-hosts.png](docs/img/06-zabbix-hosts.png)

![docs/img/07-zabbix-use-dashboard.png](docs/img/07-zabbix-use-dashboard.png)

### 3.4. Сбор и просмотр логов (Filebeat -> Elasticsearch -> Kibana)
```text
$ curl -s http://127.0.0.1:9200/_cat/indices?v | grep nginx
yellow open .ds-nginx-logs-2026.12.23-2026.12.23-000001  1  1  9130  0  2mb  2mb
```

![docs/img/08-kibana-nginx-logs.png](docs/img/08-kibana-nginx-logs.png)

### 3.5. Резервное копирование (ежедневные снапшоты, TTL 7 дней)
```text
$ yc compute snapshot-schedule get diplom-daily-snapshots
name: diplom-daily-snapshots
status: ACTIVE
schedule_policy:
  expression: 0 3 * * *
retention_period: 604800s
```

![docs/img/09-snapshots.png](docs/img/09-snapshots.png)
