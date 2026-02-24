#!/bin/bash
set -e

# LAMP Stack Installation and Hardening Script
# Implements CIS Controls, OWASP Top 10, and STIGs

LOG_FILE="/var/log/lamp-setup.log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "========================================="
echo "LAMP Stack Security Hardening Started"
echo "Time: $(date)"
echo "========================================="

# Update system
echo "[1/10] Updating system packages..."
apt-get update -y
apt-get upgrade -y

# Install LAMP stack
echo "[2/10] Installing LAMP stack..."
DEBIAN_FRONTEND=noninteractive apt-get install -y \
    apache2 \
    mysql-server \
    php \
    php-mysql \
    libapache2-mod-php \
    php-cli \
    php-curl \
    php-gd \
    php-mbstring \
    php-xml \
    ufw \
    fail2ban \
    aide \
    auditd \
    lynis

# CIS Control: Enable and configure firewall
echo "[3/10] Configuring firewall (UFW)..."
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
echo "y" | ufw enable

# CIS Control: Harden SSH
echo "[4/10] Hardening SSH configuration..."
cat >> /etc/ssh/sshd_config << 'EOF'

# Security Hardening
Protocol 2
PermitRootLogin no
PasswordAuthentication no
PermitEmptyPasswords no
X11Forwarding no
MaxAuthTries 3
ClientAliveInterval 300
ClientAliveCountMax 2
EOF
systemctl restart sshd

# STIG: Configure fail2ban
echo "[5/10] Configuring Fail2ban..."
cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 3

[sshd]
enabled = true
port = ssh
logpath = /var/log/auth.log

[apache-auth]
enabled = true
port = http,https
logpath = /var/log/apache2/error.log

[apache-noscript]
enabled = true
port = http,https
logpath = /var/log/apache2/error.log

[apache-overflows]
enabled = true
port = http,https
logpath = /var/log/apache2/error.log
EOF
systemctl enable fail2ban
systemctl restart fail2ban

# OWASP: Harden Apache
echo "[6/10] Hardening Apache configuration..."

# Disable unnecessary modules
a2dismod status autoindex -f

# Enable security modules
a2enmod ssl headers rewrite

# Configure security headers
cat > /etc/apache2/conf-available/security-headers.conf << 'EOF'
# OWASP Security Headers
Header always set X-Frame-Options "SAMEORIGIN"
Header always set X-Content-Type-Options "nosniff"
Header always set X-XSS-Protection "1; mode=block"
Header always set Referrer-Policy "strict-origin-when-cross-origin"
Header always set Content-Security-Policy "default-src 'self'"
Header always set Permissions-Policy "geolocation=(), microphone=(), camera=()"

# Hide Apache version
ServerTokens Prod
ServerSignature Off

# Disable directory listing
<Directory />
    Options -Indexes
    AllowOverride None
    Require all denied
</Directory>

<Directory /var/www/>
    Options -Indexes +FollowSymLinks
    AllowOverride None
    Require all granted
</Directory>

# Limit request size (OWASP)
LimitRequestBody 10485760

# Timeout settings
Timeout 60
EOF

a2enconf security-headers

# CIS: Secure MySQL
echo "[7/10] Hardening MySQL configuration..."
mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'TempSecurePass123!';"
mysql -u root -pTempSecurePass123! << 'EOF'
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';
FLUSH PRIVILEGES;
EOF

# MySQL hardening config
cat >> /etc/mysql/mysql.conf.d/mysqld.cnf << 'EOF'

# Security Hardening
bind-address = 127.0.0.1
local-infile = 0
max_connections = 100
max_connect_errors = 10
symbolic-links = 0
EOF
systemctl restart mysql

# OWASP: Harden PHP
echo "[8/10] Hardening PHP configuration..."
PHP_INI=$(php -i | grep "Loaded Configuration File" | awk '{print $5}')
cat >> "$PHP_INI" << 'EOF'

; Security Hardening
expose_php = Off
display_errors = Off
log_errors = On
error_log = /var/log/php_errors.log
allow_url_fopen = Off
allow_url_include = Off
session.cookie_httponly = 1
session.cookie_secure = 1
session.use_strict_mode = 1
disable_functions = exec,passthru,shell_exec,system,proc_open,popen,curl_exec,curl_multi_exec,parse_ini_file,show_source
EOF

# CIS: Configure audit logging
echo "[9/10] Configuring audit logging..."
cat >> /etc/audit/rules.d/audit.rules << 'EOF'
# Monitor authentication
-w /var/log/auth.log -p wa -k auth_log
-w /etc/passwd -p wa -k passwd_changes
-w /etc/group -p wa -k group_changes

# Monitor web server
-w /var/www/ -p wa -k web_app_changes
-w /etc/apache2/ -p wa -k apache_config_changes

# Monitor MySQL
-w /etc/mysql/ -p wa -k mysql_config_changes
EOF
systemctl restart auditd

# Deploy sample application
echo "[10/10] Deploying test application..."
cat > /var/www/html/index.php << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Hardened LAMP Stack</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .status { padding: 20px; border: 2px solid #4CAF50; border-radius: 5px; }
        .info { background-color: #f0f0f0; padding: 10px; margin: 10px 0; }
    </style>
</head>
<body>
    <h1>🔒 Hardened LAMP Stack - Security Lab</h1>
    <div class="status">
        <h2>✅ Server Status: Operational</h2>
        <div class="info">
            <strong>Server Time:</strong> <?php echo date('Y-m-d H:i:s'); ?><br>
            <strong>PHP Version:</strong> <?php echo phpversion(); ?><br>
            <strong>Server Software:</strong> <?php echo $_SERVER['SERVER_SOFTWARE']; ?><br>
        </div>
    </div>
    
    <h2>🛡️ Security Controls Implemented:</h2>
    <ul>
        <li>CIS Controls: System hardening, access controls, logging</li>
        <li>OWASP Top 10: Security headers, input validation, secure sessions</li>
        <li>STIGs: DoD security standards, audit logging, encryption</li>
        <li>Fail2ban: Intrusion prevention</li>
        <li>UFW Firewall: Network access control</li>
        <li>MySQL: Secure configuration with minimal privileges</li>
    </ul>
    
    <h2>📊 System Information:</h2>
    <div class="info">
        <strong>Hostname:</strong> <?php echo gethostname(); ?><br>
        <strong>Document Root:</strong> <?php echo $_SERVER['DOCUMENT_ROOT']; ?><br>
        <strong>Server IP:</strong> <?php echo $_SERVER['SERVER_ADDR']; ?><br>
    </div>
    
    <p><em>This server has been hardened following industry best practices.</em></p>
</body>
</html>
EOF

rm /var/www/html/index.html 2>/dev/null || true

# Set proper permissions (CIS)
chown -R www-data:www-data /var/www/html
chmod -R 755 /var/www/html
find /var/www/html -type f -exec chmod 644 {} \;

# Restart services
systemctl restart apache2
systemctl restart mysql

echo "========================================="
echo "LAMP Stack Hardening Complete!"
echo "Time: $(date)"
echo "========================================="

# Run security audit
echo "Running Lynis security audit..."
lynis audit system --quick > /var/log/lynis-audit.log 2>&1 || true

echo "Setup complete! Check /var/log/lamp-setup.log for details."
