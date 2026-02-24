#!/bin/bash
set -e

# Kali Linux Penetration Testing Setup
LOG_FILE="/var/log/kali-setup.log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "========================================="
echo "Kali Linux Penetration Testing Setup"
echo "Time: $(date)"
echo "========================================="

# Update system
echo "[1/5] Updating Kali Linux..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y

# Install additional tools
echo "[2/5] Installing penetration testing tools..."
apt-get install -y \
    nmap \
    metasploit-framework \
    wireshark \
    tcpdump \
    nikto \
    sqlmap \
    hydra \
    john \
    aircrack-ng \
    burpsuite \
    zaproxy \
    gobuster \
    dirb \
    wpscan \
    exploitdb \
    searchsploit

# Initialize Metasploit database
echo "[3/5] Initializing Metasploit..."
msfdb init || true

# Create pentest scripts directory
echo "[4/5] Setting up pentest scripts..."
mkdir -p /opt/pentest-scripts

# Create automated scanning script
cat > /opt/pentest-scripts/auto-scan.sh << 'EOF'
#!/bin/bash

TARGET=$1

if [ -z "$TARGET" ]; then
    echo "Usage: $0 <target_ip>"
    exit 1
fi

REPORT_DIR="/root/pentest-reports/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$REPORT_DIR"

echo "Starting automated scan of $TARGET..."
echo "Report directory: $REPORT_DIR"

# Nmap comprehensive scan
echo "[1/5] Running Nmap scan..."
nmap -sV -sC -O -A -p- --script vuln -oN "$REPORT_DIR/nmap-full.txt" -oX "$REPORT_DIR/nmap-full.xml" $TARGET

# Nikto web scan
echo "[2/5] Running Nikto web vulnerability scan..."
nikto -h http://$TARGET -o "$REPORT_DIR/nikto-scan.txt"

# Directory enumeration
echo "[3/5] Running directory enumeration..."
gobuster dir -u http://$TARGET -w /usr/share/wordlists/dirb/common.txt -o "$REPORT_DIR/gobuster-dirs.txt" -q

# SSL/TLS testing
echo "[4/5] Testing SSL/TLS..."
nmap --script ssl-enum-ciphers -p 443 $TARGET -oN "$REPORT_DIR/ssl-test.txt"

# Generate summary
echo "[5/5] Generating summary..."
cat > "$REPORT_DIR/scan-summary.txt" << SUMMARY
Penetration Test Summary
========================
Target: $TARGET
Date: $(date)
Scan Directory: $REPORT_DIR

Scans Performed:
1. Nmap comprehensive scan (all ports, service detection, OS detection, vulnerability scripts)
2. Nikto web vulnerability scan
3. Directory enumeration (gobuster)
4. SSL/TLS configuration testing

Files Generated:
- nmap-full.txt: Full Nmap scan results
- nmap-full.xml: Nmap XML output
- nikto-scan.txt: Nikto vulnerability scan
- gobuster-dirs.txt: Discovered directories
- ssl-test.txt: SSL/TLS configuration
- scan-summary.txt: This summary

Next Steps:
1. Review Nmap output for open ports and services
2. Check Nikto results for web vulnerabilities
3. Examine discovered directories for sensitive information
4. Assess SSL/TLS configuration for weaknesses
5. Perform manual testing based on findings
SUMMARY

echo "Scan complete! Results in: $REPORT_DIR"
ls -lh "$REPORT_DIR"
EOF

chmod +x /opt/pentest-scripts/auto-scan.sh

# Create Wireshark capture script
cat > /opt/pentest-scripts/capture-traffic.sh << 'EOF'
#!/bin/bash

TARGET=$1
DURATION=${2:-60}

if [ -z "$TARGET" ]; then
    echo "Usage: $0 <target_ip> [duration_in_seconds]"
    exit 1
fi

CAPTURE_DIR="/root/captures"
mkdir -p "$CAPTURE_DIR"

FILENAME="$CAPTURE_DIR/capture_${TARGET}_$(date +%Y%m%d_%H%M%S).pcap"

echo "Capturing traffic to/from $TARGET for $DURATION seconds..."
echo "Output: $FILENAME"

timeout $DURATION tcpdump -i any host $TARGET -w "$FILENAME"

echo "Capture complete!"
echo "Analyze with: wireshark $FILENAME"
EOF

chmod +x /opt/pentest-scripts/capture-traffic.sh

# Create Metasploit automation script
cat > /opt/pentest-scripts/msf-auto-scan.sh << 'EOF'
#!/bin/bash

TARGET=$1

if [ -z "$TARGET" ]; then
    echo "Usage: $0 <target_ip>"
    exit 1
fi

REPORT_DIR="/root/pentest-reports/msf_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$REPORT_DIR"

echo "Running Metasploit auxiliary scans on $TARGET..."

# Create Metasploit resource script
cat > /tmp/msf_scan.rc << MSFRC
workspace -a auto_scan_$(date +%Y%m%d)
db_nmap -sV $TARGET
use auxiliary/scanner/portscan/tcp
set RHOSTS $TARGET
run
exit
MSFRC

msfconsole -q -r /tmp/msf_scan.rc

echo "Metasploit scan complete. Check Metasploit database for results."
EOF

chmod +x /opt/pentest-scripts/msf-auto-scan.sh

# Setup completion
echo "[5/5] Creating README..."
cat > /root/README.txt << 'EOF'
Kali Linux Penetration Testing Environment
==========================================

Available Scripts:
------------------
1. /opt/pentest-scripts/auto-scan.sh <target_ip>
   - Comprehensive automated scanning suite
   - Runs Nmap, Nikto, Gobuster, SSL tests
   - Generates detailed reports

2. /opt/pentest-scripts/capture-traffic.sh <target_ip> [duration]
   - Captures network traffic using tcpdump
   - Saves pcap files for Wireshark analysis

3. /opt/pentest-scripts/msf-auto-scan.sh <target_ip>
   - Automated Metasploit scanning
   - Port scanning and service enumeration

Common Commands:
---------------
# Scan target
nmap -sV -sC <target_ip>

# Web vulnerability scan
nikto -h http://<target_ip>

# Directory enumeration
gobuster dir -u http://<target_ip> -w /usr/share/wordlists/dirb/common.txt

# Launch Metasploit
msfconsole

# Capture traffic
tcpdump -i any host <target_ip> -w capture.pcap

# SQL injection testing
sqlmap -u "http://<target_ip>/page.php?id=1"

# Brute force
hydra -l admin -P /usr/share/wordlists/rockyou.txt <target_ip> http-post-form

Reports Location:
----------------
/root/pentest-reports/

Network Captures:
----------------
/root/captures/

For full tool documentation, run: man <tool_name>
EOF

echo "========================================="
echo "Kali Linux Setup Complete!"
echo "Time: $(date)"
echo "========================================="
echo ""
echo "Pentest scripts available in: /opt/pentest-scripts/"
echo "Read README: cat /root/README.txt"
