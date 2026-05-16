# Static Website Infrastructure — Terraform + AWS

> **Author:** Utrains Team  
> Deploys a static website on AWS using S3, CloudFront, ACM, and Route53.  
> Final URL: `https://<subdomain>.<domain_name>`

---

## Architecture

```
Browser → Route53 (DNS) → CloudFront (CDN + HTTPS) → S3 (static files)
```

- **S3** — private bucket hosting static files (index.html)
- **CloudFront** — CDN with HTTPS, OAC, and custom domain
- **ACM** — SSL/TLS certificate (us-east-1, DNS validated)
- **Route53** — A and AAAA alias records pointing to CloudFront

---

## Prerequisites

### 1. Install Terraform
Download from: https://developer.hashicorp.com/terraform/downloads  
Verify installation:
```bash
terraform -version
```

### 2. Install AWS CLI

**Windows:**  
Download and run the installer:  
https://awscli.amazonaws.com/AWSCLIV2.msi

Verify installation:
```bash
aws --version
```

### 3. Configure AWS CLI

Run the following command and fill in your credentials:
```bash
aws configure
```

You will be prompted for:
```
AWS Access Key ID:     → your IAM user access key
AWS Secret Access Key: → your IAM user secret key
Default region name:   → us-east-1
Default output format: → json
```

> To get your Access Key and Secret Key:  
> AWS Console → IAM → Users → your user → Security credentials → Create access key

### 4. Verify AWS CLI is working
```bash
aws sts get-caller-identity
```
Should return your account ID, user ARN, and user ID.

---

## Project Structure

```
Terraform/
├── main.tf          # Terraform core configuration and required providers
├── providers.tf     # AWS provider configuration (default + us-east-1 alias)
├── variables.tf     # Input variables (domain, subdomain, region)
├── s3.tf            # S3 bucket, encryption, versioning, policy, index.html upload
├── acm.tf           # ACM certificate + DNS validation
├── cloudfront.tf    # CloudFront distribution + OAC + deployment wait
├── route53.tf       # Route53 A and AAAA alias records
├── outputs.tf       # Output values (site URL, CloudFront ID, etc.)
└── index.html       # Your static website file (must be placed here manually)
```

---

## Configuration

### Change the domain name and subdomain

Open `variables.tf` and update the default values to match **your AWS Route53 domain**:

```hcl
variable "domain_name" {
  description = "Root domain name"
  type        = string
  default     = "your-domain.com"   # ← replace with your domain
}

variable "subdomain" {
  description = "Target subdomain"
  type        = string
  default     = "cv"                # ← replace with your subdomain (e.g. cv, www, app)
}

variable "region" {
  description = "Main AWS region"
  type        = string
  default     = "us-east-1"        # ← change if needed
}
```

> ⚠️ Your Route53 hosted zone for `your-domain.com` must already exist in your AWS account.  
> Terraform looks it up via a `data source` — it does not create it.

### Place your index.html

Copy your `index.html` file into the root of the Terraform project:
```
Terraform/index.html
```

Verify it is there and not empty:
```bash
ls -lh index.html
# Should show a file size > 0
```

---

## Deployment

### Step 1 — Initialize Terraform
Downloads required providers (AWS, null):
```bash
terraform init
```

### Step 2 — Preview the plan
Shows all resources that will be created without applying:
```bash
terraform plan
```

### Step 3 — Deploy
```bash
terraform apply -auto-approve
```

Terraform will:
1. Create the ACM certificate and validate it via Route53 (~1-2 min)
2. Create the S3 bucket and upload index.html
3. Create the CloudFront distribution
4. Wait for CloudFront to reach "Deployed" status (~3-5 min)
5. Create Route53 A and AAAA records pointing to CloudFront
6. Apply the S3 bucket policy restricting access to CloudFront only

Total deployment time: **~10-15 minutes**

### Step 4 — Get the site URL
```bash
terraform output site_url
```

---

## Destroy

To delete all created resources:
```bash
terraform destroy -auto-approve
```

> ⚠️ This will delete the S3 bucket and its contents, the CloudFront distribution,
> the ACM certificate, and the Route53 records.  
> The Route53 hosted zone itself is **NOT** deleted (it was not created by Terraform).

---

## Troubleshooting

### CloudFront is still "In Progress" after apply

This is normal. CloudFront can take 5-15 minutes to fully deploy globally.  
The `null_resource` in `cloudfront.tf` polls every 10 seconds and waits up to 10 minutes automatically.  
If you see this message at the end of apply:

```
CloudFront still not Deployed after 10 min, continuing anyway...
```

Simply wait a few more minutes and run:
```bash
terraform apply -auto-approve
```

Terraform will detect that all resources already exist and make no changes.  
Your site will be accessible once CloudFront finishes deploying.

---

### DNS resolution errors during apply

If you see:
```
dial tcp: lookup cloudfront.amazonaws.com: no such host
```

Your local DNS is dropping. Fix it permanently:

**Windows (PowerShell as Administrator):**
```powershell
Set-DnsClientServerAddress -InterfaceAlias "Wi-Fi" -ServerAddresses ("8.8.8.8", "1.1.1.1")
Clear-DnsClientCache
```

Then re-run:
```bash
terraform apply -auto-approve
```

---

### index.html shows placeholder content

Make sure your real `index.html` is in `Terraform/` and is not empty:
```bash
ls -lh index.html
```

Then re-run apply — Terraform detects file changes via `etag` and re-uploads automatically:
```bash
terraform apply -auto-approve
```

---

### AccessDenied errors

Your IAM user is missing permissions. Attach the `AdministratorAccess` policy:  
AWS Console → IAM → Users → your user → Permissions → Add permissions → Attach policies directly → **AdministratorAccess**

---

## Outputs

| Output | Description |
|---|---|
| `site_url` | Public HTTPS URL of the website |
| `cloudfront_domain` | CloudFront domain name (for debugging) |
| `cloudfront_distribution_id` | CloudFront distribution ID (for cache invalidation) |
| `s3_bucket_name` | Name of the S3 bucket |
| `acm_certificate_arn` | ARN of the ACM certificate |

---

## Update index.html

To push a new version of your site:

1. Replace `Terraform/index.html` with your new file
2. Run:
```bash
terraform apply -auto-approve
```

Terraform will detect the change via `etag` and re-upload the file to S3 automatically.

To invalidate the CloudFront cache immediately after upload:
```bash
aws cloudfront create-invalidation \
  --distribution-id $(terraform output -raw cloudfront_distribution_id) \
  --paths "/*"
```

---

*© Utrains Team — All rights reserved*