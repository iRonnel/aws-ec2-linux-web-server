# Deployment Guide — Linux Web Server on Amazon EC2

**Project 02 | Cloud Infrastructure Portfolio**

This guide reproduces the temporary EC2 web server deployed and tested in December 2026 using a personal AWS Free Tier account. The original instance has been decommissioned. A new deployment is only necessary if you want to reproduce the project.

[Project overview](../README.md) · [Architecture diagram](architecture.png) · [Deployment script](../scripts/deploy.sh)

## 1. Prerequisites

- AWS account with access to EC2, VPC and EBS in the selected region.
- MFA-protected sign-in and appropriate permissions to create and remove resources.
- Local WSL terminal with Bash, SSH and SCP (PowerShell with OpenSSH is also suitable for remote access).
- A local copy of this repository containing `website/index.html`, `website/style.css` and `scripts/deploy.sh`.
- Review available AWS credits, plan restrictions and billing alerts before provisioning.

Free Tier eligibility does not mean that every resource is cost-free. Usage may consume credits or incur charges depending on the account plan. Budgets are alerts, not hard spending caps.

## 2. Provision EC2

In the [EC2 console](https://ap-southeast-2.console.aws.amazon.com/ec2/home?region=ap-southeast-2), select **Launch instances**. Use the following configuration:

| Setting | Value |
|---|---|
| Region | Asia Pacific (Sydney), `ap-southeast-2` |
| Name | `RMV-Project02-Linux-WebServer` |
| AMI | Amazon Linux 2023, 64-bit (x86) |
| Instance type | `t3.micro` (2 vCPUs, 1 GiB RAM) |
| Number of instances | 1 |
| Purchasing option | On-Demand |
| Key pair | Create `project02-key`, RSA, `.pem` |
| VPC | Existing default VPC (`172.31.0.0/16` in original deployment) |
| Subnet | Public subnet; original: `172.31.16.0/20`, `ap-southeast-2c` |
| Auto-assign public IPv4 | Enable |
| Security group | Create `project02-webserver-sg` |
| Root storage | 8 GiB gp3, 3000 IOPS, 125 MiB/s |
| Encryption | Enabled, default `aws/ebs` key |
| Delete on termination | Yes |
| CPU credit specification | Standard |
| Detailed CloudWatch monitoring | Disabled |
| IAM instance profile | None required for this workload |
| Metadata accessible | Enabled |
| Metadata version | IMDSv2 only (token required) |
| Metadata response hop limit | 1 recommended for this non-container workload |
| User data | Blank |

The original subnet and AZ are reference values; use an available public subnet in your account with a route to an internet gateway. Confirm the AMI and instance type are permitted by your account plan. Leave optional paid storage features unset.

Configure inbound rules:

| Type | Protocol | Port | Source |
|---|---|---:|---|
| SSH | TCP | 22 | My IP (administrator public IPv4 `/32`) |
| HTTP | TCP | 80 | `0.0.0.0/0` |

Keep the default outbound rules for package installation and normal connectivity. Do not expose SSH to the entire internet. Public HTTP is intentional for a short-lived static demonstration without sensitive data.

Download the private key securely. Launch one instance, then confirm the state is **Running** and all status checks pass. Record its current public IPv4 and root EBS volume ID privately.

Evidence: [EC2 instance running](screenshots/01-ec2-instance-running.png).

## 3. Connect using SSH

In **local WSL**, copy the downloaded key from Windows into the Linux filesystem. Replace `WINDOWS_USERNAME` with the actual folder name.

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
cp "/mnt/c/Users/WINDOWS_USERNAME/Downloads/project02-key.pem" ~/.ssh/
chmod 400 ~/.ssh/project02-key.pem
```

Set the public IP to the address currently shown in EC2 (replace the placeholder):

```bash
EC2_IP="YOUR_CURRENT_PUBLIC_IPV4"
ssh -i ~/.ssh/project02-key.pem "ec2-user@$EC2_IP"
```

Verify the server host fingerprint against trusted instance information (such as the SSH host fingerprint in the EC2 system log) before accepting the first connection.

In the **EC2 SSH session**:

```bash
whoami
cat /etc/os-release
```

Expected: `ec2-user` and Amazon Linux 2023.

Evidence: [SSH connection](screenshots/02-ssh-connection-success.png).

## 4. Install Apache and deploy the website

In the **EC2 SSH session**:

```bash
sudo dnf install -y httpd
sudo systemctl enable --now httpd
httpd -v
systemctl is-active httpd
systemctl is-enabled httpd
sudo apachectl configtest
```

Expected: Apache version, `active`, `enabled` and `Syntax OK`.

Open a second **local WSL terminal**, navigate to the repository root, and set `EC2_IP` again if needed. Transfer the project source and deployment script:

```bash
EC2_IP="YOUR_CURRENT_PUBLIC_IPV4"
bash -n scripts/deploy.sh
ssh -i ~/.ssh/project02-key.pem "ec2-user@$EC2_IP" 'mkdir -p ~/project02-deploy'
scp -i ~/.ssh/project02-key.pem -r scripts website \
    "ec2-user@$EC2_IP:~/project02-deploy/"
```

Return to the **EC2 SSH session** and execute:

```bash
cd ~/project02-deploy
bash scripts/deploy.sh
```

The script validates the source files, installs Apache if needed, deploys the HTML/CSS into `/var/www/html` as `root:root` with mode `644`, validates Apache configuration, enables and starts the service, and checks local HTTP connectivity.

Expected final output: `SUCCESS: Website deployed and verified.`

Verify the website from the EC2 terminal:

```bash
curl -I http://localhost/
curl -I http://localhost/style.css
```

Both should return HTTP 200. From **local WSL**:

```bash
curl -I --max-time 15 "http://$EC2_IP/"
```

Open `http://YOUR_CURRENT_PUBLIC_IPV4/` in a browser to verify the page and styling. No Apache restart is needed for static HTML/CSS changes; update the local files, transfer them and rerun the script.

Evidence: [Apache installation](screenshots/03-apache-installation-verification.png) · [Website deployment](screenshots/04-website-deployment-success.png) · [Bash deployment](screenshots/05-bash-deployment-success.png).

## 5. Test and troubleshoot

Run the following checks in the **EC2 SSH session**.

### Deployment repeatability

```bash
cd ~/project02-deploy
sha256sum /var/www/html/{index.html,style.css} > /tmp/project02-checksums.txt
bash scripts/deploy.sh && sha256sum -c /tmp/project02-checksums.txt
systemctl is-active httpd
```

Expected: both files report `OK` and Apache remains `active`. This verifies content repeatability, not unchanged timestamps or every system property.

[Repeatability evidence](screenshots/06-deployment-repeatability.png).

### Security verification

```bash
stat -c '%a %U:%G %n' /var/www/html/{index.html,style.css}
curl -sS --max-time 5 -o /dev/null -w '%{http_code}\n' \
    http://169.254.169.254/latest/meta-data/instance-id
TOKEN=$(curl -fsS --max-time 5 -X PUT \
    http://169.254.169.254/latest/api/token \
    -H 'X-aws-ec2-metadata-token-ttl-seconds: 60')
curl -sS --max-time 5 -o /dev/null -w '%{http_code}\n' \
    -H "X-aws-ec2-metadata-token: $TOKEN" \
    http://169.254.169.254/latest/meta-data/instance-id
unset TOKEN
```

Expected: files are `644 root:root`; metadata request without token returns `401`, with token returns `200`. In the EC2 console verify SSH is restricted to the administrator's `/32` and HTTP is public. This checks the rule configuration, not an unauthorized connection attempt.

[Security evidence](screenshots/07-security-verification.png).

### Controlled Apache failure and recovery

Perform this only on the temporary demonstration instance, not a production server.

```bash
sudo systemctl stop httpd
systemctl is-active httpd
curl --max-time 5 http://localhost/
systemctl status httpd --no-pager
sudo journalctl -u httpd -n 5 --no-pager
```

Expected: `inactive` and an HTTP connection failure. Restore the service promptly:

```bash
sudo systemctl start httpd
systemctl is-active httpd
curl -I http://localhost/
```

Expected: `active` and HTTP 200. Refresh the browser to verify external recovery.

[Failure and recovery evidence](screenshots/08-failure-and-recovery.png).

### SSH troubleshooting reference

If access fails, first verify the current instance IP and status checks, then refresh the SSH rule with your current public IP if it changed. In local WSL:

```bash
ssh -v -o ConnectTimeout=15 -i ~/.ssh/project02-key.pem "ec2-user@$EC2_IP"
curl -I --max-time 10 "http://$EC2_IP/"
```

During the original deployment, TCP connected but SSH timed out during banner exchange in both WSL and PowerShell, while HTTP returned 200. Restarting the Wi-Fi router restored access. This suggested a local network problem; the exact cause was not confirmed. Check system logs and test another network if necessary. Do not regenerate keys or open SSH to all IPs as a first response.

## 6. Preserve files and clean up resources

Before termination, compare local website checksums with those of the deployed files:

```bash
# Local WSL, repository root
sha256sum website/{index.html,style.css}
```

```bash
# EC2 SSH session
sha256sum /var/www/html/{index.html,style.css}
```

Confirm matching checksums and preserve any additional server-only data required. Save screenshots locally and create a backup outside the repository. From **local WSL**, at the repository root:

```bash
mkdir -p ~/aws-projects/backups
BACKUP="$HOME/aws-projects/backups/project02-$(date +%Y%m%d-%H%M%S).tar.gz"
tar -czf "$BACKUP" README.md .gitignore docs scripts website
gzip -t "$BACKUP" && echo "PASS: Backup integrity"
tar -tzf "$BACKUP"
```

Keep the private key outside the project and backup. Confirm the archive listing includes all required files. This is a compression integrity and inventory check, not a full restoration test.

In the EC2 console, after confirming the backup and that no required server-only data remains:

1. Record the root EBS volume ID and verify Delete on termination is enabled.
2. Select the project instance, then **Instance state > Terminate (delete) instance**. Confirm it reaches `Terminated`. Termination is irreversible.
3. In **Volumes**, filter by the recorded root volume ID and confirm no matching volume exists.
4. Delete only the dedicated `project02-webserver-sg` after termination. Verify no project-related Elastic IPs or additional resources remain. Delete the project key pair only if no longer needed elsewhere.
5. Retain default VPC resources, shared resources and any unrelated workloads. Verify the existing portfolio remains accessible if reproducing in the original account.
6. Review billing and credits. Historical usage can appear after cleanup; do not assume the entire account has zero costs.

Evidence: [Backup verification](screenshots/09-backup-verification.png) · [Resource cleanup](screenshots/10-resource-cleanup-verification.png).

The original deployment successfully completed these tracked cleanup checks. The website is no longer hosted on its EC2 instance. This single-instance architecture is intended for learning, not production high availability or secure handling of sensitive traffic.
