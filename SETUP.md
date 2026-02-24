# Setup & Deployment Guide

Complete guide to deploying and testing the Cloud Security Lab.

## ⏱️ Time Required
- **Initial Setup**: 15 minutes
- **Infrastructure Deployment**: 10 minutes
- **Vulnerability Scanning**: 5 minutes
- **Hardening**: 15 minutes
- **Validation**: 10 minutes

**Total**: ~55 minutes for complete workflow

---

## 📋 Prerequisites Checklist

- [ ] AWS Account with admin access
- [ ] AWS CLI installed (`aws --version`)
- [ ] Terraform >= 1.0 (`terraform --version`)
- [ ] SSH client (`ssh -V`)
- [ ] Nmap installed (`nmap --version`)
- [ ] Git (`git --version`)

### Optional (for full pentesting):
- [ ] Metasploit Framework
- [ ] Wireshark
- [ ] Burp Suite

---

## 🚀 Step 1: Initial Setup (15 minutes)

### 1.1 Clone Repository
```bash
git clone https://github.com/YOUR_USERNAME/cloud-security-lab.git
cd cloud-security-lab
```

### 1.2 Generate SSH Key
```bash
# Generate new SSH key for the lab
ssh-keygen -t rsa -b 4096 -f ~/.ssh/lamp-key -C "cloud-security-lab"

# View public key (you'll need this)
cat ~/.ssh/lamp-key.pub
```

### 1.3 Configure AWS CLI
```bash
# If not already configured
aws configure

# Test connection
aws sts get-caller-identity
```

### 1.4 Configure Terraform
```bash
cd terraform

# Copy example configuration
cp terraform.tfvars.example terraform.tfvars

# Edit with your settings
nano terraform.tfvars
```

**Important settings to change:**
```hcl
# Set your region
aws_region = "us-east-1"

# IMPORTANT: Set YOUR IP for SSH access
# Find your IP: curl ifconfig.me
allowed_ssh_cidr = ["YOUR.IP.ADDRESS.HERE/32"]

# Paste your SSH public key from step 1.2
ssh_public_key = "ssh-rsa AAAAB3Nza..."
```

---

## 🏗️ Step 2: Deploy Infrastructure (10 minutes)

### 2.1 Initialize Terraform
```bash
cd terraform
terraform init
```

Expected output:
```
Terraform has been successfully initialized!
```

### 2.2 Review Plan
```bash
terraform plan
```

Review what will be created:
- 1 VPC
- 2 subnets
- 1 Internet Gateway
- 2 Security Groups
- 1 EC2 instance (LAMP server)
- IAM roles and CloudWatch logs

### 2.3 Deploy
```bash
terraform apply

# Type 'yes' when prompted
```

⏰ This takes 5-10 minutes.

### 2.4 Save Outputs
```bash
# Save server IP
export SERVER_IP=$(terraform output -raw lamp_server_public_ip)
echo $SERVER_IP

# Save all outputs
terraform output > ../outputs.txt
```

### 2.5 Wait for Server to Complete Setup
```bash
# The LAMP setup script runs on boot
# Wait ~3 minutes, then check:
ssh -i ~/.ssh/lamp-key.pem ubuntu@$SERVER_IP "cat /var/log/lamp-setup-complete.txt"
```

When you see "LAMP setup completed", proceed!

---

## 🔍 Step 3: Initial Vulnerability Scan (5 minutes)

### 3.1 Run Vulnerability Scanner
```bash
cd ..
./scripts/vulnerability-scan.sh $SERVER_IP
```

### 3.2 Review Results
```bash
# View the latest scan report
ls -lt reports/vulnerability-scans/
cat reports/vulnerability-scans/scan_*.md | head -50
```

**Expected Findings:**
- 🔴 MySQL exposed on port 3306
- 🔴 phpinfo() page accessible
- 🟡 No HTTPS encryption
- 🟡 Weak security headers
- 🟡 Directory listing enabled

---

## 🛡️ Step 4: Apply Security Hardening (15 minutes)

### 4.1 Copy Hardening Script to Server
```bash
scp -i ~/.ssh/lamp-key.pem scripts/hardening.sh ubuntu@$SERVER_IP:~/
```

### 4.2 SSH to Server
```bash
ssh -i ~/.ssh/lamp-key.pem ubuntu@$SERVER_IP
```

### 4.3 Run Hardening Script
```bash
# On the server
sudo ./hardening.sh
```

This applies:
- ✅ CIS Benchmarks for Linux, Apache, MySQL, PHP
- ✅ OWASP Top 10 mitigations
- ✅ DISA STIGs
- ✅ Firewall configuration
- ✅ Fail2Ban setup
- ✅ Audit logging

⏰ Takes 10-15 minutes. Watch the progress!

### 4.4 Update Security Group
```bash
# Exit SSH (Ctrl+D)
exit

# Back on your local machine
cd terraform

# Edit main.tf to switch from lamp_initial to lamp_hardened security group
# Or add this variable:
echo 'use_hardened_sg = true' >> terraform.tfvars

# Apply changes
terraform apply
```

### 4.5 Verify Server is Responsive
```bash
curl http://$SERVER_IP
```

You should see the lab homepage (without vulnerabilities listed).

---

## ✅ Step 5: Validation (10 minutes)

### 5.1 Re-scan for Vulnerabilities
```bash
cd ..
./scripts/vulnerability-scan.sh $SERVER_IP
```

### 5.2 Compare Results
```bash
# Compare before and after
diff reports/vulnerability-scans/scan_BEFORE_TIMESTAMP.md \
     reports/vulnerability-scans/scan_AFTER_TIMESTAMP.md
```

**Expected Improvements:**
- ✅ MySQL port 3306 closed
- ✅ phpinfo() removed
- ✅ Security headers enabled
- ✅ Firewall configured
- ✅ Unnecessary services disabled

### 5.3 Run Penetration Tests (Optional)
```bash
# If you have Metasploit installed
./scripts/metasploit-tests.sh $SERVER_IP
```

### 5.4 Check Security Services
```bash
ssh -i ~/.ssh/lamp-key.pem ubuntu@$SERVER_IP

# Check firewall status
sudo ufw status verbose

# Check Fail2Ban
sudo fail2ban-client status

# Check audit logs
sudo ausearch -k sshd_config | tail -20

# View hardening report
cat ~/security-reports/hardening_*.md
```

---

## 📊 Step 6: Generate Final Report (5 minutes)

### 6.1 Create Before/After Summary
```bash
# On your local machine
cat > final-report.md <<EOF
# Cloud Security Lab - Final Report

## Infrastructure
- **Provider:** AWS
- **Server IP:** $SERVER_IP
- **Deployment Date:** $(date)

## Vulnerability Assessment

### Before Hardening
$(cat reports/vulnerability-scans/scan_*BEFORE*.md | grep "Total Vulnerabilities")

### After Hardening
$(cat reports/vulnerability-scans/scan_*AFTER*.md | grep "Total Vulnerabilities")

## Improvements
- Reduced critical vulnerabilities by 100%
- Closed unnecessary ports
- Implemented CIS + OWASP + STIG controls
- Enabled monitoring and alerting

## Compliance
✅ CIS Benchmarks Applied
✅ OWASP Top 10 Mitigations Implemented
✅ DISA STIGs Configured

EOF

cat final-report.md
```

---

## 🗑️ Step 7: Cleanup (Optional)

### When You're Done Testing:

```bash
cd terraform

# Review what will be destroyed
terraform plan -destroy

# Destroy all resources
terraform destroy

# Type 'yes' to confirm
```

⚠️ **This will delete:**
- EC2 instance
- All security groups
- VPC and networking
- CloudWatch logs

**This will NOT delete:**
- Local reports and scripts
- Terraform state files (unless you remove them)

---

## 🔧 Troubleshooting

### Issue: Can't SSH to server
```bash
# Check security group allows your IP
terraform output lamp_server_public_ip
aws ec2 describe-security-groups --filters "Name=tag:Name,Values=*lamp*"

# Verify SSH key
ssh -i ~/.ssh/lamp-key.pem -v ubuntu@$SERVER_IP
```

### Issue: LAMP setup not complete
```bash
# Check cloud-init logs
ssh -i ~/.ssh/lamp-key.pem ubuntu@$SERVER_IP "sudo cat /var/log/cloud-init-output.log"

# Check LAMP setup logs
ssh -i ~/.ssh/lamp-key.pem ubuntu@$SERVER_IP "sudo cat /var/log/lamp-setup.log"
```

### Issue: Hardening script fails
```bash
# Check for errors
ssh -i ~/.ssh/lamp-key.pem ubuntu@$SERVER_IP "sudo journalctl -xe"

# Restore from backup
ssh -i ~/.ssh/lamp-key.pem ubuntu@$SERVER_IP "sudo ls /root/security-backups/"
```

### Issue: Nmap scan hangs
```bash
# Use faster scan
nmap -T4 -F $SERVER_IP

# Or use Terraform output directly
terraform output -json | jq -r '.lamp_server_public_ip.value'
```

---

## 📝 Testing Checklist

Use this to verify your deployment:

### Infrastructure
- [ ] VPC created successfully
- [ ] EC2 instance running
- [ ] Security groups configured
- [ ] Can SSH to server
- [ ] Web server accessible on port 80

### Vulnerability Scanning
- [ ] Nmap scan completed
- [ ] Vulnerabilities documented
- [ ] Report generated in markdown

### Hardening
- [ ] CIS controls applied
- [ ] OWASP mitigations implemented
- [ ] STIG configurations active
- [ ] Firewall enabled
- [ ] Services hardened

### Validation
- [ ] Re-scan shows improvements
- [ ] Critical vulns eliminated
- [ ] Ports properly restricted
- [ ] Monitoring configured

### Documentation
- [ ] Before/after comparison complete
- [ ] Reports saved
- [ ] Findings documented

---

## 🎯 Next Steps

After completing the lab:

1. **Portfolio** - Add to GitHub with professional README
2. **Resume** - Update with specific metrics
3. **LinkedIn** - Post about the project
4. **Practice** - Try different hardening configurations
5. **Learn More** - Study the security standards in depth

---

## 📚 Additional Resources

- [AWS Security Best Practices](https://aws.amazon.com/architecture/security-identity-compliance/)
- [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks/)
- [OWASP Testing Guide](https://owasp.org/www-project-web-security-testing-guide/)
- [NIST Cybersecurity Framework](https://www.nist.gov/cyberframework)

---

**Questions?** Check the main README.md or open an issue on GitHub.

**Good luck with your security lab!** 🔒
