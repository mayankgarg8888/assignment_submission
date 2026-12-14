---
Task 1 — Five EC2 Instances from a Single Variable

What was built

All five instances defined in one map variable in terraform.tfvars. No hardcoded resource blocks — just two for_each loops in main.tf.

The five instances
Name	Instance Type	Volume Type	Volume Size	Key Pair
web-server	t3.micro	gp3	20 GB	web-keypair
app-server	t3.nano	gp2	21 GB	app-keypair
db-server	t3.medium	io2	22 GB	db-keypair
cache-server	t3.large	gp3	23 GB	cache-keypair
analytics-server	t3.xlarge	st1	24 GB	analytics-keypair

Every instance tagged with Name, Environment, and Owner.

Why two resource blocks instead of one

Terraform doesn't allow dynamic lifecycle blocks — you can't conditionally set prevent_destroy based on a variable. So the map is split in locals:

    4 instances → aws_instance.normal (no guard)
    1 instance → aws_instance.protected (prevent_destroy = true)

The caller still only touches one variable. The split happens internally.

Which instance is protected and why

db-server. It's the only one where accidental deletion causes immediate data loss with no quick recovery path. The other instances — web, app, cache, analytics — can be recreated in minutes. The database cannot.

Outputs

terraform output -json instance_ids      # name → instance ID
terraform output -json private_ips       # name → private IP

---
Task 2 — Remote State Backend

What was added

S3 bucket for storing state, with use_lockfile = true for locking. No DynamoDB — as of Terraform 1.11 it's deprecated and not needed.

backend "s3" {
  bucket       = "my-terraform-state-bucket-ec2-module"
  key          = "ec2-module/terraform.tfstate"
  region       = "ap-south-1"
  encrypt      = true
  use_lockfile = true
}

A bootstrap/ folder provisions the S3 bucket first — versioning on, public access blocked, AES-256 encryption. Run that once before terraform init on the main module.

What happens today without this (local state + two people applying simultaneously)

Both engineers run terraform apply at the same time. Both read the same state file at the same moment — neither knows the other is running. Engineer A finishes and writes their state. Engineer B finishes and overwrites it. Now the state only reflects B's run. The resources A created are orphaned — still running in AWS, invisible to Terraform, quietly costing money and drifting forever.

How the backend fixes it

Two things work together:

Shared state (S3) — everyone reads and writes the same file. No more local copies, no more diverging state between teammates or CI runs.

Locking (use_lockfile) — before writing, Terraform creates a .tflock file in S3 using a conditional write (If-None-Match: *). S3 only creates it if it doesn't already exist — that check is atomic. If a second apply tries while the lock is there, S3 rejects it immediately and Terraform shows who holds the lock and since when. Second person waits or investigates. No overlap, no corruption.
---
