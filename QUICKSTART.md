# Quick Setup Guide

## 🚀 Get Started in 15 Minutes

### Step 1: Prerequisites (2 minutes)

```bash
# Verify you have these installed:
aws --version       # AWS CLI
terraform --version # Terraform >= 1.0
ssh -V             # SSH client
```

### Step 2: AWS Setup (3 minutes)

```bash
# Configure AWS credentials
aws configure

# Create SSH key pair (if you don't have one)
aws ec2 create-key-pair \
  --key-name security-lab-key \
  --query 'KeyMaterial' \
  --output text > ~/.ssh/security-lab-key.pem

chmod 400 ~/.ssh/security-lab-key.pem
```

### Step 3: Configure Project (2 minutes)

```bash
cd terraform

# Copy and edit configuration
cp terraform.tfvars.example terraform.tfvars

# Edit with your settings
nano terraform.tfvars

# Required changes:
# - key_name: "security-lab-key" (or your key name)
# - allowed_ssh_cidr: ["YOUR_IP/32"]  # Get IP: curl ifconfig.me
```

### Step 4: Deploy (10 minutes)

```bash
# Initialize Terraform
terraform init

# Preview changes
terraform plan

# Deploy infrastructure
terraform apply
# Type 'yes' when prompted

# Wait ~10 minutes for deployment
```

### Step 5: Access Your Lab

```bash
# Get connection info
terraform output

# Save IPs
LAMP_IP=$(terraform output -raw lamp_server_public_ip)
KALI_IP=$(terraform output -raw kali_pentest_public_ip)

# Connect to LAMP server (target)
ssh -i ~/.ssh/security-lab-key.pem ubuntu@$LAMP_IP

# Connect to Kali Linux (attacker)
ssh -i ~/.ssh/security-lab-key.pem kali@$KALI_IP
```

## ✅ Verify Deployment

### Check LAMP Server

```bash
# SSH into LAMP server
ssh -i ~/.ssh/security-lab-key.pem ubuntu@$LAMP_IP

# Verify services
sudo systemctl status apache2
sudo systemctl status mysql
sudo systemctl status fail2ban

# Check firewall
sudo ufw status

# View hardening log
sudo cat /var/log/lamp-setup.log

# Access web server
curl http://localhost
```

### Check Kali Linux

```bash
# SSH into Kali
ssh -i ~/.ssh/security-lab-key.pem kali@$KALI_IP

# Verify tools
nmap --version
msfconsole -v
wireshark --version

# Check pentest scripts
ls -la /opt/pentest-scripts/

# Read instructions
cat /root/README.txt
```

## 🔬 Run Your First Test

### From Kali Linux

```bash
# Run automated vulnerability scan
/opt/pentest-scripts/auto-scan.sh $LAMP_PRIVATE_IP

# View results
ls -lh /root/pentest-reports/

# Read summary
cat /root/pentest-reports/*/scan-summary.txt
```

### From Your Local Machine

```bash
cd scripts

# Run comprehensive scan
./vulnerability-scan.sh $LAMP_IP

# View report
cat reports/vulnerability-scan-*/EXECUTIVE_SUMMARY.md
```

## 🔍 What to Check

### 1. Security Hardening
- ✅ Firewall active (only ports 22, 80, 443 open)
- ✅ Fail2ban running (intrusion prevention)
- ✅ Security headers configured
- ✅ SSH hardened (no root login, no password auth)
- ✅ MySQL secured (localhost only)

### 2. Vulnerability Scan Results
- Check for open ports
- Review service versions
- Identify any vulnerabilities
- Compare before/after hardening

### 3. Network Traffic
- Capture packets between Kali and LAMP
- Analyze HTTP/HTTPS traffic
- Verify encryption

## ⚠️ Important Notes

**Security:**
- Change `allowed_ssh_cidr` to your IP only
- Never use `0.0.0.0/0` in production
- Rotate passwords after testing
- Delete resources when done

**Testing:**
- Only test the LAMP server you deployed
- This is YOUR infrastructure - authorized testing
- Document all findings
- Follow responsible disclosure

**Costs:**
- ~$50/month if left running 24/7
- Stop instances when not in use to save money
- Delete with `terraform destroy` when done

## 🐛 Quick Troubleshooting

**Can't connect via SSH:**
```bash
# Check security groups allow your IP
aws ec2 describe-security-groups --group-ids <sg-id>

# Verify key permissions
chmod 400 ~/.ssh/security-lab-key.pem

# Try verbose SSH
ssh -vvv -i ~/.ssh/security-lab-key.pem ubuntu@$LAMP_IP
```

**Services not starting:**
```bash
# Check user-data logs
ssh ubuntu@$LAMP_IP
sudo cat /var/log/cloud-init-output.log
sudo cat /var/log/lamp-setup.log
```

**Scans timing out:**
```bash
# Use faster scan
nmap -T4 -F $TARGET

# Or increase timeout
nmap --host-timeout 30m $TARGET
```

## 🎯 Next Steps

1. ✅ Run vulnerability scans
2. ✅ Review security reports
3. ✅ Test with Metasploit
4. ✅ Capture network traffic
5. ✅ Document findings
6. ✅ Apply to resume/portfolio

## 📞 Need Help?

1. Check the main [README.md](README.md)
2. Review [SETUP.md](docs/SETUP.md) for detailed steps
3. Check troubleshooting section
4. Review Terraform error messages

## 🧹 Cleanup

When you're done:

```bash
# Destroy all resources
terraform destroy
# Type 'yes' to confirm

# Verify cleanup
aws ec2 describe-instances --filters "Name=tag:Project,Values=Security-Lab"
```

---

**You're all set! Happy testing! 🔒**
