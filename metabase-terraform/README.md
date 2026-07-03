# Metabase on AWS with Terraform

Infrastructure as Code สำหรับ deploy **Metabase** พร้อมฐานข้อมูล **PostgreSQL (RDS)** บน AWS
โดย Metabase เข้าใช้งานผ่าน web ได้จริงผ่าน Application Load Balancer และฐานข้อมูล
**ไม่สามารถเข้าถึงได้จาก public network โดยตรง**

## Architecture

```
                     Internet
                        │
                        ▼
              ┌──────────────────┐
              │  ALB (public)    │   :80 / :443
              │  public subnets  │
              └────────┬─────────┘
                       │ :3000 (SG: from ALB only)
                       ▼
              ┌──────────────────┐
              │  Metabase        │   ECS Fargate
              │  private subnets │   (no public IP, egress via NAT)
              └────────┬─────────┘
                       │ :5432 (SG: from Metabase only)
                       ▼
              ┌──────────────────┐
              │  RDS PostgreSQL  │   database subnets
              │  isolated subnets│   (no internet route at all)
              └──────────────────┘
```

### Network layers

| Layer | Subnets | Internet access |
|---|---|---|
| ALB | public (2 AZ) | inbound 80/443 จาก internet |
| Metabase (ECS Fargate) | private (2 AZ) | outbound เท่านั้น ผ่าน NAT Gateway |
| RDS PostgreSQL | database (2 AZ) | **ไม่มี route ออก internet เลย** + `publicly_accessible = false` |

### Security

- **Security groups เป็น chain**: internet → ALB (80/443) → Metabase (3000) → PostgreSQL (5432)
  ทุก hop อ้างอิง security group ต้นทาง ไม่เปิด CIDR กว้าง ๆ
- **DB password** ถูก generate โดย Terraform (`random_password`) และเก็บใน **AWS Secrets Manager**
  — ไม่มี password hardcode ในโค้ดหรือ tfvars
- ECS inject credentials เข้า container ผ่าน `secrets` (`valueFrom` → Secrets Manager)
  ไม่ปรากฏเป็น plain text ใน task definition / console
- `MB_ENCRYPTION_SECRET_KEY` ถูก generate และเก็บใน Secrets Manager เช่นกัน
  เพื่อให้ Metabase เข้ารหัส connection details ของ data source ที่บันทึกไว้
- RDS storage เข้ารหัส (encrypted at rest), backup retention 7 วัน
- IAM roles แยกระหว่าง execution role (pull image / read secrets / logs) กับ task role (least privilege)

## Files

| File | Description |
|---|---|
| `versions.tf` | Terraform / provider versions, remote backend (ตัวอย่าง) |
| `variables.tf` | ตัวแปรทั้งหมดพร้อมค่า default |
| `network.tf` | VPC, subnets 3 ชั้น, IGW, NAT, route tables |
| `security.tf` | Security groups (ALB / Metabase / DB) |
| `database.tf` | RDS PostgreSQL, subnet group, Secrets Manager |
| `alb.tf` | ALB, target group, HTTP/HTTPS listeners |
| `ecs.tf` | ECS cluster, task definition, service, IAM, logs |
| `outputs.tf` | URL, endpoints, ARNs |

## Prerequisites

- Terraform >= 1.5
- AWS credentials ที่มีสิทธิ์สร้าง VPC / ECS / RDS / IAM / Secrets Manager
  (เช่น `aws configure` หรือ environment variables)

## Usage

```bash
cd metabase-terraform

# (optional) ปรับค่าตัวแปร
cp terraform.tfvars.example terraform.tfvars

terraform init
terraform plan
terraform apply
```

รอประมาณ 10–15 นาที (RDS ใช้เวลาสร้างนานสุด) จากนั้น:

```bash
terraform output metabase_url
# => http://metabase-dev-alb-xxxxxxxx.ap-southeast-1.elb.amazonaws.com
```

เปิด URL ดังกล่าวในเบราว์เซอร์เพื่อทำ Metabase setup ครั้งแรก
(Metabase ใช้เวลา start ~2 นาทีหลัง task ขึ้น เพราะต้อง migrate schema ลง PostgreSQL)

### Enable HTTPS

สร้าง/นำเข้า certificate ใน ACM แล้วตั้งค่า:

```hcl
acm_certificate_arn = "arn:aws:acm:ap-southeast-1:...:certificate/..."
```

HTTP จะ redirect ไป HTTPS อัตโนมัติ จากนั้นชี้ CNAME ของ domain ไปที่ `alb_dns_name`

### Production checklist

ดูตัวอย่างใน `terraform.tfvars.example`:

- `db_multi_az = true`, `db_deletion_protection = true`
- `db_instance_class` ขนาดเหมาะสม (เช่น `db.t4g.medium`)
- `metabase_desired_count = 2` (ALB กระจาย load ให้ 2 AZ)
- เปิดใช้ remote state backend (S3 + DynamoDB lock) ใน `versions.tf`

## Verifying the DB is not publicly accessible

- `aws_db_instance.metabase` ตั้ง `publicly_accessible = false`
- database subnets ไม่มี route ไป IGW/NAT (route table ว่าง มีแค่ local route ของ VPC)
- security group ของ DB รับ inbound 5432 จาก security group ของ Metabase เท่านั้น

ทดสอบได้: `psql -h <rds_endpoint>` จากเครื่องภายนอกจะ connect ไม่ได้ (timeout)

## Teardown

```bash
terraform destroy
```

(ถ้าเปิด `db_deletion_protection` ต้องปิดก่อน apply แล้วค่อย destroy)
