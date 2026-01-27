# 🚀 Quick Start Guide

This is a condensed guide to get your infrastructure running quickly. For detailed information, see [README.md](README.md).

## ⚡ 5-Minute Setup

### 1️⃣ Get Your IP Address

```bash
curl ifconfig.me
# Example output: 203.0.113.25
```

### 2️⃣ Create terraform.tfvars

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and set:
```hcl
operator_ip = "203.0.113.25/32"  # Replace with YOUR IP from step 1
```

### 3️⃣ Bootstrap Backend (One-Time)

```bash
cd backend-bootstrap/

# IMPORTANT: Edit variables.tf and change the bucket name to something unique!
# The default name might be taken. Make it: terraform-state-yourname-random123

terraform init
terraform apply
# Type 'yes' when prompted

# 📝 Copy these outputs - you'll need them!
terraform output backend_configuration
cd ..
```

### 4️⃣ Configure Backend

Edit `backend.tf`:
1. Uncomment lines 28-48 (the entire backend "s3" block)
2. Replace these values with outputs from step 3:
   - `bucket = "your-actual-bucket-name"`
   - `dynamodb_table = "terraform-state-locks"`
   - `region = "eu-west-1"` (or your region)

### 5️⃣ Deploy Infrastructure

```bash
# Initialize (downloads providers, configures backend)
terraform init

# Preview what will be created
terraform plan

# Create the infrastructure
terraform apply
# Type 'yes' when prompted
```

⏱️ **Deployment takes ~2-3 minutes**

### 6️⃣ Access Your Instance

After successful deployment, copy the SSH command from outputs:

```bash
# Example output:
ssh_connection_command = "ssh -i terraform-key.pem ec2-user@54.123.45.67"

# Run it!
ssh -i terraform-key.pem ec2-user@54.123.45.67
```

### 7️⃣ (Optional) Install Web Server

```bash
# Inside the EC2 instance:
sudo yum update -y
sudo yum install -y httpd
sudo systemctl start httpd
echo "<h1>Hello from Terraform!</h1>" | sudo tee /var/www/html/index.html

# Exit SSH
exit

# Visit in browser (from terraform outputs):
# http://54.123.45.67
```

### 8️⃣ Clean Up (When Done)

```bash
# Destroy infrastructure
terraform destroy
# Type 'yes' when prompted

# (Optional) Destroy backend resources
cd backend-bootstrap/
terraform destroy
cd ..
```

## 🎯 All Commands in One Place

```bash
# Step 1: Get your IP
curl ifconfig.me

# Step 2: Configure
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your IP

# Step 3: Bootstrap backend
cd backend-bootstrap/
# Edit variables.tf to set unique bucket name
terraform init && terraform apply
terraform output backend_configuration
cd ..

# Step 4: Edit backend.tf (uncomment and configure)

# Step 5: Deploy
terraform init
terraform plan
terraform apply

# Step 6: Get outputs
terraform output ssh_connection_command
terraform output http_url

# Step 7: Connect
ssh -i terraform-key.pem ec2-user@$(terraform output -raw ec2_public_ip)

# Step 8: Clean up
terraform destroy
```

## 📸 Deliverables Checklist

Take screenshots of:
- [ ] `terraform plan` output
- [ ] `terraform apply` completion
- [ ] AWS Console showing EC2 instance
- [ ] AWS Console showing S3 bucket
- [ ] AWS Console showing DynamoDB table
- [ ] SSH connection to EC2 instance
- [ ] Web browser accessing HTTP URL
- [ ] `terraform destroy` completion

Save screenshots to `screenshots/` directory.

## ⚠️ Common Issues

### "operator_ip variable not set"
**Fix**: Edit `terraform.tfvars` and set your IP address

### "Backend bucket doesn't exist"
**Fix**: Run the backend-bootstrap first (Step 3)

### "Bucket name already taken"
**Fix**: S3 bucket names are globally unique. Edit `backend-bootstrap/variables.tf` and change `state_bucket_name` to something unique like `terraform-state-yourname-random123`

### "Cannot connect via SSH"
**Fix**: Your IP might have changed. Update `operator_ip` in `terraform.tfvars` and run `terraform apply` again

### "Permission denied (publickey)"
**Fix**: Ensure you're using the correct key file:
```bash
chmod 400 terraform-key.pem
ssh -i terraform-key.pem ec2-user@<ip-address>
```

## 🆘 Need Help?

1. Read the detailed [README.md](README.md)
2. Check [REVIEW_SUMMARY.md](REVIEW_SUMMARY.md) for code changes
3. Review `backend-bootstrap/README.md` for backend setup details

## 💡 Pro Tips

1. **Check state location**: After `terraform init`, verify backend is configured:
   ```bash
   terraform state list
   # Should show resources without errors
   ```

2. **Save your outputs**: 
   ```bash
   terraform output > deployment-info.txt
   ```

3. **Format code**: Keep your code clean:
   ```bash
   terraform fmt
   ```

4. **Validate config**: Check for errors:
   ```bash
   terraform validate
   ```

5. **View specific output**:
   ```bash
   terraform output ec2_public_ip
   terraform output -raw ssh_connection_command | pbcopy  # Copies to clipboard (macOS)
   ```

## 🎉 Success Criteria

You'll know everything works when:
- ✅ `terraform apply` completes without errors
- ✅ EC2 instance is visible in AWS Console
- ✅ You can SSH into the instance
- ✅ (Optional) Web server responds at HTTP URL
- ✅ State file is in S3 bucket (not local)
- ✅ DynamoDB table shows lock entries during operations

---

**Need detailed information?** See [README.md](README.md)

**Want to understand the changes?** See [REVIEW_SUMMARY.md](REVIEW_SUMMARY.md)
