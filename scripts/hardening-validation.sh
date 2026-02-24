#!/bin/bash

# Security Hardening Validation Script
# Verifies implementation of CIS Controls, OWASP Top 10, and STIGs

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

REPORT_FILE="./reports/hardening-validation-$(date +%Y%m%d_%H%M%S).txt"
mkdir -p ./reports

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Security Hardening Validation${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Create report
exec > >(tee -a "$REPORT_FILE")
exec 2>&1

echo "Security Hardening Validation Report"
echo "Date: $(date)"
echo "Hostname: $(hostname)"
echo "=========================================="
echo ""

PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

check_pass() {
    echo -e "${GREEN}[PASS]${NC} $1"
    ((PASS_COUNT++))
}

check_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    ((FAIL_COUNT++))
}

check_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
    ((WARN_COUNT++))
}

# CIS Control 1: Inventory and Control of Hardware Assets
echo "=========================================="
echo "CIS Control 1: System Inventory"
echo "=========================================="

# Check system information
if [ -f /etc/os-release ]; then
    check_pass "Operating system information available"
    cat /etc/os-release | head -5
else
    check_fail "Operating system information not found"
fi
echo ""

# CIS Control 2: Inventory and Control of Software Assets
echo "=========================================="
echo "CIS Control 2: Software Inventory"
echo "=========================================="

# Check package management
if command -v dpkg &> /dev/null; then
    PKG_COUNT=$(dpkg -l | grep "^ii" | wc -l)
    check_pass "Package inventory available ($PKG_COUNT packages installed)"
else
    check_warn "Package management tools not found"
fi
echo ""

# CIS Control 3: Continuous Vulnerability Management
echo "=========================================="
echo "CIS Control 3: Vulnerability Management"
echo "=========================================="

# Check if system is up to date
if command -v apt-get &> /dev/null; then
    UPDATES=$(apt list --upgradable 2>/dev/null | grep -v "Listing" | wc -l)
    if [ $UPDATES -eq 0 ]; then
        check_pass "System packages are up to date"
    else
        check_warn "System has $UPDATES pending updates"
    fi
fi
echo ""

# CIS Control 4: Controlled Use of Administrative Privileges
echo "=========================================="
echo "CIS Control 4: Administrative Privileges"
echo "=========================================="

# Check for root account status
if grep -q "^root:" /etc/passwd; then
    check_pass "Root account exists"
    if grep "^root:.*nologin" /etc/passwd &> /dev/null; then
        check_pass "Root login is disabled"
    else
        check_warn "Root login may be enabled"
    fi
fi

# Check sudo configuration
if [ -f /etc/sudoers ]; then
    check_pass "Sudoers file exists"
    if grep -q "NOPASSWD" /etc/sudoers; then
        check_warn "Passwordless sudo detected"
    else
        check_pass "Sudo requires password"
    fi
fi
echo ""

# CIS Control 5: Secure Configuration
echo "=========================================="
echo "CIS Control 5: Secure Configuration"
echo "=========================================="

# Check SSH configuration
if [ -f /etc/ssh/sshd_config ]; then
    check_pass "SSH configuration file exists"
    
    if grep -q "^PermitRootLogin no" /etc/ssh/sshd_config; then
        check_pass "SSH root login disabled"
    else
        check_fail "SSH root login not explicitly disabled"
    fi
    
    if grep -q "^PasswordAuthentication no" /etc/ssh/sshd_config; then
        check_pass "SSH password authentication disabled"
    else
        check_warn "SSH password authentication may be enabled"
    fi
    
    if grep -q "^Protocol 2" /etc/ssh/sshd_config; then
        check_pass "SSH Protocol 2 enforced"
    else
        check_warn "SSH protocol version not explicitly set"
    fi
fi
echo ""

# CIS Control 6: Maintenance, Monitoring and Analysis of Audit Logs
echo "=========================================="
echo "CIS Control 6: Audit Logging"
echo "=========================================="

# Check if auditd is installed and running
if command -v auditd &> /dev/null; then
    check_pass "Auditd is installed"
    if systemctl is-active --quiet auditd; then
        check_pass "Auditd service is running"
    else
        check_fail "Auditd service is not running"
    fi
else
    check_fail "Auditd is not installed"
fi

# Check log files
if [ -f /var/log/auth.log ]; then
    check_pass "Authentication logs exist"
fi

if [ -f /var/log/syslog ]; then
    check_pass "System logs exist"
fi
echo ""

# CIS Control 7: Email and Web Browser Protections
echo "=========================================="
echo "CIS Control 7: Web Security"
echo "=========================================="

# Check Apache configuration
if [ -f /etc/apache2/apache2.conf ]; then
    check_pass "Apache configuration exists"
    
    # Check for security headers
    if grep -rq "X-Frame-Options" /etc/apache2/; then
        check_pass "X-Frame-Options header configured"
    else
        check_fail "X-Frame-Options header not found"
    fi
    
    if grep -rq "X-Content-Type-Options" /etc/apache2/; then
        check_pass "X-Content-Type-Options header configured"
    else
        check_fail "X-Content-Type-Options header not found"
    fi
    
    if grep -rq "X-XSS-Protection" /etc/apache2/; then
        check_pass "X-XSS-Protection header configured"
    else
        check_fail "X-XSS-Protection header not found"
    fi
    
    if grep -rq "ServerTokens Prod" /etc/apache2/; then
        check_pass "Server version hiding enabled"
    else
        check_warn "Server version information may be exposed"
    fi
fi
echo ""

# CIS Control 8: Malware Defenses
echo "=========================================="
echo "CIS Control 8: Malware Defenses"
echo "=========================================="

# Check fail2ban
if command -v fail2ban-client &> /dev/null; then
    check_pass "Fail2ban is installed"
    if systemctl is-active --quiet fail2ban; then
        check_pass "Fail2ban service is running"
        JAILS=$(fail2ban-client status | grep "Jail list" | cut -d: -f2 | tr -d '\t')
        check_pass "Active jails: $JAILS"
    else
        check_fail "Fail2ban service is not running"
    fi
else
    check_fail "Fail2ban is not installed"
fi
echo ""

# CIS Control 9: Limitation and Control of Network Ports
echo "=========================================="
echo "CIS Control 9: Network Port Control"
echo "=========================================="

# Check firewall
if command -v ufw &> /dev/null; then
    check_pass "UFW firewall is installed"
    if ufw status | grep -q "Status: active"; then
        check_pass "UFW firewall is active"
        echo "Firewall rules:"
        ufw status numbered | head -10
    else
        check_fail "UFW firewall is not active"
    fi
else
    check_warn "UFW firewall not found"
fi
echo ""

# OWASP Top 10 Checks
echo "=========================================="
echo "OWASP Top 10 Mitigations"
echo "=========================================="

# A01: Broken Access Control
echo "A01: Access Control"
if [ -d /var/www/html ]; then
    PERMS=$(stat -c "%a" /var/www/html)
    if [ "$PERMS" == "755" ] || [ "$PERMS" == "750" ]; then
        check_pass "Web root has secure permissions ($PERMS)"
    else
        check_warn "Web root permissions: $PERMS (should be 755 or 750)"
    fi
fi

# A02: Cryptographic Failures
echo "A02: Cryptographic Security"
if [ -f /etc/ssl/certs/ssl-cert-snakeoil.pem ]; then
    check_warn "Default self-signed certificate detected"
else
    check_pass "No default certificates found"
fi

# A03: Injection
echo "A03: Injection Prevention"
if [ -f /etc/php/*/apache2/php.ini ] || [ -f /etc/php/*/cli/php.ini ]; then
    PHP_INI=$(find /etc/php -name php.ini | head -1)
    if grep -q "^disable_functions.*exec" "$PHP_INI"; then
        check_pass "PHP dangerous functions disabled"
    else
        check_fail "PHP dangerous functions not disabled"
    fi
fi

# A05: Security Misconfiguration
echo "A05: Security Configuration"
if [ -f /etc/apache2/conf-available/security-headers.conf ]; then
    check_pass "Security headers configuration exists"
else
    check_warn "Custom security headers configuration not found"
fi

# A09: Security Logging and Monitoring
echo "A09: Security Logging"
LOG_COUNT=$(find /var/log -name "*.log" | wc -l)
if [ $LOG_COUNT -gt 5 ]; then
    check_pass "Multiple log files present ($LOG_COUNT)"
else
    check_warn "Limited logging detected"
fi
echo ""

# STIG Compliance Checks
echo "=========================================="
echo "STIG Compliance Checks"
echo "=========================================="

# Check password policy
if [ -f /etc/login.defs ]; then
    check_pass "Login definitions file exists"
    
    PASS_MAX=$(grep "^PASS_MAX_DAYS" /etc/login.defs | awk '{print $2}')
    if [ ! -z "$PASS_MAX" ] && [ "$PASS_MAX" -le 90 ]; then
        check_pass "Password maximum age: $PASS_MAX days"
    else
        check_warn "Password maximum age not enforced or too long"
    fi
fi

# Check for file integrity monitoring
if command -v aide &> /dev/null; then
    check_pass "AIDE (file integrity monitoring) installed"
else
    check_warn "AIDE not installed"
fi

# Check encryption
if [ -d /proc/sys/crypto ]; then
    check_pass "Cryptographic modules available"
fi
echo ""

# System Hardening Summary
echo "=========================================="
echo "Validation Summary"
echo "=========================================="
echo ""
echo -e "${GREEN}[PASS] Tests Passed: $PASS_COUNT${NC}"
echo -e "${RED}[FAIL] Tests Failed: $FAIL_COUNT${NC}"
echo -e "${YELLOW}[WARN] Warnings: $WARN_COUNT${NC}"
echo ""

TOTAL=$((PASS_COUNT + FAIL_COUNT + WARN_COUNT))
if [ $TOTAL -gt 0 ]; then
    SCORE=$((PASS_COUNT * 100 / TOTAL))
    echo "Security Score: $SCORE%"
fi
echo ""

if [ $FAIL_COUNT -eq 0 ]; then
    echo -e "${GREEN}✓ System meets minimum security requirements${NC}"
else
    echo -e "${RED}✗ System has $FAIL_COUNT critical security issues${NC}"
fi

echo ""
echo "Report saved to: $REPORT_FILE"
echo ""
echo "Recommended actions:"
echo "1. Address all [FAIL] items immediately"
echo "2. Review and resolve [WARN] items"
echo "3. Implement additional controls from CIS Benchmarks"
echo "4. Schedule regular security audits"
echo "5. Keep system packages updated"
