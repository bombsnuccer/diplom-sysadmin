resource "yandex_vpc_network" "diplom" {
  name = "diplom-vpc"
}

resource "yandex_vpc_gateway" "nat_gw" {
  name = "diplom-nat-gw"
  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "private_rt" {
  name       = "diplom-private-rt"
  network_id = yandex_vpc_network.diplom.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat_gw.id
  }
}

# Публичные подсети (public-b нужна для размещения узла ALB во второй зоне)
resource "yandex_vpc_subnet" "public_a" {
  name           = "public-a"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.diplom.id
  v4_cidr_blocks = ["10.10.10.0/24"]
}

resource "yandex_vpc_subnet" "public_b" {
  name           = "public-b"
  zone           = "ru-central1-d"
  network_id     = yandex_vpc_network.diplom.id
  v4_cidr_blocks = ["10.10.11.0/24"]
}

# Приватные подсети с выходом в интернет через NAT-шлюз
resource "yandex_vpc_subnet" "private_a" {
  name           = "private-a"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.diplom.id
  v4_cidr_blocks = ["10.10.20.0/24"]
  route_table_id = yandex_vpc_route_table.private_rt.id
}

resource "yandex_vpc_subnet" "private_b" {
  name           = "private-b"
  zone           = "ru-central1-d"
  network_id     = yandex_vpc_network.diplom.id
  v4_cidr_blocks = ["10.10.30.0/24"]
  route_table_id = yandex_vpc_route_table.private_rt.id
}

# --- Security Groups ---

resource "yandex_vpc_security_group" "sg_bastion" {
  name       = "sg-bastion"
  network_id = yandex_vpc_network.diplom.id

  ingress {
    description    = "SSH only"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "sg_alb" {
  name       = "sg-alb"
  network_id = yandex_vpc_network.diplom.id

  ingress {
    description    = "HTTP from internet"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description       = "ALB healthchecks"
    protocol          = "TCP"
    port              = 30080
    predefined_target = "loadbalancer_healthchecks"
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "sg_zabbix" {
  name       = "sg-zabbix"
  network_id = yandex_vpc_network.diplom.id

  ingress {
    description    = "Zabbix Web HTTP"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Zabbix Web HTTPS"
    protocol       = "TCP"
    port           = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Zabbix Trapper / Active Agents from VPC"
    protocol       = "TCP"
    port           = 10051
    v4_cidr_blocks = ["10.10.0.0/16"]
  }

  ingress {
    description       = "SSH from Bastion"
    protocol          = "TCP"
    port              = 22
    security_group_id = yandex_vpc_security_group.sg_bastion.id
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "sg_web" {
  name       = "sg-web"
  network_id = yandex_vpc_network.diplom.id

  ingress {
    description       = "HTTP from ALB"
    protocol          = "TCP"
    port              = 80
    security_group_id = yandex_vpc_security_group.sg_alb.id
  }

  ingress {
    description       = "SSH from Bastion"
    protocol          = "TCP"
    port              = 22
    security_group_id = yandex_vpc_security_group.sg_bastion.id
  }

  ingress {
    description       = "Zabbix Agent from Zabbix Server"
    protocol          = "TCP"
    port              = 10050
    security_group_id = yandex_vpc_security_group.sg_zabbix.id
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "sg_kibana" {
  name       = "sg-kibana"
  network_id = yandex_vpc_network.diplom.id

  ingress {
    description    = "Kibana Web UI"
    protocol       = "TCP"
    port           = 5601
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description       = "SSH from Bastion"
    protocol          = "TCP"
    port              = 22
    security_group_id = yandex_vpc_security_group.sg_bastion.id
  }

  ingress {
    description       = "Zabbix Agent from Zabbix Server"
    protocol          = "TCP"
    port              = 10050
    security_group_id = yandex_vpc_security_group.sg_zabbix.id
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "sg_elasticsearch" {
  name       = "sg-elasticsearch"
  network_id = yandex_vpc_network.diplom.id

  ingress {
    description       = "Elasticsearch API from Web (Filebeat)"
    protocol          = "TCP"
    port              = 9200
    security_group_id = yandex_vpc_security_group.sg_web.id
  }

  ingress {
    description       = "Elasticsearch API from Kibana"
    protocol          = "TCP"
    port              = 9200
    security_group_id = yandex_vpc_security_group.sg_kibana.id
  }

  ingress {
    description       = "SSH from Bastion"
    protocol          = "TCP"
    port              = 22
    security_group_id = yandex_vpc_security_group.sg_bastion.id
  }

  ingress {
    description       = "Zabbix Agent from Zabbix Server"
    protocol          = "TCP"
    port              = 10050
    security_group_id = yandex_vpc_security_group.sg_zabbix.id
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}
