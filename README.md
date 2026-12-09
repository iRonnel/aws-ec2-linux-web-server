# Linux Web Server on Amazon EC2

![AWS](https://img.shields.io/badge/AWS-EC2-FF9900?logo=amazonwebservices&logoColor=white)
![Linux](https://img.shields.io/badge/Amazon_Linux-2023-232F3E?logo=linux&logoColor=white)
![Apache](https://img.shields.io/badge/Apache-HTTP_Server-D22128?logo=apache&logoColor=white)
![Bash](https://img.shields.io/badge/Bash-Automation-4EAA25?logo=gnubash&logoColor=white)

**Project 02 | Cloud Infrastructure Portfolio**  
**Status:** Implemented, tested and decommissioned

## Overview

This project demonstrates the deployment and administration of a Linux-based web server on Amazon EC2 using my personal AWS Free Tier account. I configured network access, secured the instance, deployed a static website and developed a reusable Bash script to automate application deployment and HTTP verification.

The objective was to gain practical experience in cloud infrastructure, Linux administration, security, automation and systematic troubleshooting while minimizing resource usage.

## Architecture

![AWS EC2 web server architecture](docs/architecture.png)

Website visitors accessed Apache over HTTP through the internet gateway. Administrative SSH access was restricted to my public IP address. The EC2 instance used an encrypted EBS root volume to store the operating system and website files.

[Editable Draw.io architecture](docs/architecture.drawio)

| Component | Configuration |
|---|---|
| AWS Region | Asia Pacific (Sydney), `ap-southeast-2` |
| Availability Zone | `ap-southeast-2c` |
| Compute | EC2 `t3.micro`, 2 vCPUs, 1 GiB RAM |
| Operating system | Amazon Linux 2023 (x86_64) |
| Networking | Default VPC, public subnet, internet gateway |
| Storage | 8 GiB encrypted gp3 EBS, delete on termination enabled |
| Web server | Apache HTTP Server 2.4.71 |
| Access | HTTP (TCP 80) public; SSH (TCP 22) restricted to administrator IP |
| Instance metadata | IMDSv2 required |
| Automation | Bash, SCP, systemd |

## Implementation

1. Provisioned an EC2 instance through the AWS Management Console.
2. Configured the security group, SSH key pair and encrypted EBS storage.
3. Connected remotely using SSH and installed Apache with `dnf`.
4. Enabled Apache to start automatically at boot and deployed HTML/CSS files using SCP.
5. Created a Bash deployment script with source-file validation, conditional package installation, consistent file permissions and HTTP checks.
6. Verified the deployment, tested security controls, simulated a service outage and cleaned up the infrastructure.

See the [deployment script](scripts/deploy.sh) and [deployment guide](docs/deployment-guide.md).

## Website Deployment

![Successfully deployed website](docs/screenshots/04-website-deployment-success.png)

The website was deployed with root-owned files and `644` permissions. The deployment script can be rerun to restore the intended website content and verify local HTTP connectivity.

## Testing and Verification

| Test | Observed result | Evidence |
|---|---|---|
| EC2 health | 3/3 status checks passed | [01](docs/screenshots/01-ec2-instance-running.png) |
| SSH connection | Successfully authenticated | [02](docs/screenshots/02-ssh-connection-success.png) |
| Apache configuration | Active, enabled, syntax OK | [03](docs/screenshots/03-apache-installation-verification.png) |
| Website accessibility | HTML and CSS returned HTTP 200; browser loaded website | [04](docs/screenshots/04-website-deployment-success.png) |
| Bash automation | Deployment completed successfully | [05](docs/screenshots/05-bash-deployment-success.png) |
| Repeatability | HTML/CSS SHA-256 checksums unchanged after redeployment | [06](docs/screenshots/06-deployment-repeatability.png) |
| Security controls | Restricted SSH rule, root-owned files with mode 644; IMDSv2 rejected tokenless requests (401) and accepted token-authenticated requests (200) | [07](docs/screenshots/07-security-verification.png) |
| Failure and recovery | Apache stopped, diagnosed and restored; HTTP 200 returned | [08](docs/screenshots/08-failure-and-recovery.png) |
| Backup | Local/deployed website checksums matched; compressed archive integrity passed | [09](docs/screenshots/09-backup-verification.png) |
| Resource cleanup | EC2 terminated, root volume absent, security group deleted, no Elastic IPs in region | [10](docs/screenshots/10-resource-cleanup-verification.png) |

The SSH restriction was verified through its configured inbound rule, not a live unauthorized-access test. Repeatability testing verified file content and service state, not every system property.

## Troubleshooting and Lessons Learned

**Controlled Apache outage:** I stopped Apache to simulate a service failure. The website became unavailable while SSH access remained functional. Using `systemctl` and `journalctl`, I identified the stopped service, started Apache and verified that local and external HTTP access returned.

**SSH connectivity incident:** After restarting the instance, SSH timed out during banner exchange even though the website remained accessible. I verified HTTP connectivity, private key readability and TCP connectivity, and reproduced the timeout in both WSL and PowerShell. Restarting my Wi-Fi router restored SSH access without recreating the instance. This suggested a local network issue, although the exact cause was not confirmed.

These experiences reinforced the importance of separating infrastructure health from application health, validating changes and isolating problems before modifying cloud resources.

## Cost Management and Cleanup

I used a single small EC2 instance, standard CPU credit mode, basic monitoring and baseline gp3 storage to limit credit consumption. An existing AWS Budget was used for cost monitoring.

After testing, I preserved the project files locally, verified the backup archive and terminated the instance. The root EBS volume was no longer listed, the project security group was deleted, and no Elastic IP addresses remained allocated in the region. My existing static portfolio remained accessible (HTTP 200) after cleanup.

Actual project-specific billing totals were not independently calculated. The EC2 demonstration is no longer running; the repository preserves the implementation and evidence.

## Design Trade-offs

- EC2 was selected to practice direct operating system administration rather than managed static hosting.
- A default VPC and single instance kept the project simple; a custom VPC is outside this project's scope.
- Public HTTP was used for a temporary, non-sensitive demonstration. A production deployment would require HTTPS and additional security controls.
- The single-instance architecture is not highly available. Load balancing, multi-AZ redundancy and advanced monitoring were outside scope.

## Repository Structure

```text
.
├── README.md
├── .gitignore
├── docs/
│   ├── architecture.drawio
│   ├── architecture.png
│   ├── deployment-guide.md
│   └── screenshots/
├── scripts/
│   └── deploy.sh
└── website/
    ├── index.html
    └── style.css
```

## Author

**Ronnel Vasquez, REE, RME**  
AWS re/Start | PHMAN33  
Transitioning from Building Management Systems engineering to cloud infrastructure engineering.

[Portfolio](https://d258c3asuokc79.cloudfront.net/) · [GitHub](https://github.com/iRonnel) · [LinkedIn](https://www.linkedin.com/in/ronnel-vasquez-ree-rme-b3500a182/)
