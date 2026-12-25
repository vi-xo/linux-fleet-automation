# Linux Fleet Automation

[Русская версия](README_RU.md) · [Verification log / Журнал проверок](docs/verification.md)

## Lab

Four VMware Workstation guests share a total allocation of 8 vCPUs and 9 GiB of RAM. Manual OS installation and initial connectivity checks are complete. Web services, the worker job and Ansible roles are planned.

| Host | Role | OS | VMnet2 | VMnet3 | RAM |
|---|---|---|---|---|---|
| admin-01 | Controller | Ubuntu 24.04.5 LTS | 10.10.10.10 | — | 2 GiB |
| web-a | Web server | Ubuntu 24.04.5 LTS | 10.10.10.21 | 10.10.20.21 | 2 GiB |
| web-b | Web server | AlmaLinux 9.9 | 10.10.10.22 | 10.10.20.22 | 2 GiB |
| worker-a | Background jobs | Ubuntu 24.04.5 LTS | 10.10.10.31 | 10.10.20.31 | 3 GiB |

![Four VMware guests](docs/screenshots/13-vmware-infrastructure.png)

## Networks

```mermaid
flowchart TD
    W["Windows · 10.10.10.1"] --- M["VMnet2 · 10.10.10.0/24"]
    M --- C["admin-01"]
    M --- A["web-a"]
    M --- B["web-b"]
    M --- D["worker-a"]
    A --- P["VMnet3 · 10.10.20.0/24"]
    B --- P
    D --- P
```

All four guests also use VMnet8 (NAT, DHCP) with 192.168.80.2 as their only default gateway. VMnet2 carries management traffic. Only the three targets connect to VMnet3. Lines show network membership.

[OS comparison and connectivity checks (RU)](docs/fleet-matrix.md)

After reboot, admin-01 accepted SSH keys over VMnet2. Its NAT address answered ping while UFW blocked TCP port 22.

[VMware networks](docs/screenshots/07-vmware-networks.png) · [Routes](docs/screenshots/02-admin-network.png) · [Firewall](docs/screenshots/04-ufw-firewall.png)

![Windows TCP checks for SSH on management and NAT](docs/screenshots/06-network-isolation.png)

## Worker storage

Two additional virtual disks provide dedicated storage for worker-a.
The logical volume was extended from 4 GiB to 10 GiB.
The ext4 filesystem was expanded online.

```mermaid
flowchart TD
    A["Disk 1 · 6 GiB"] --> VG["vg_data · 11.99 GiB"]
    B["Disk 2 · 6 GiB"] --> VG
    VG --> LV["lv_app · 10 GiB"]
    VG --> R["Free extents · 1.99 GiB"]
    LV --> FS["ext4 · app_data"]
    FS --> M["/srv/app-data"]
```

| Verification | Result |
|---|---|
| Physical volumes | 2 × 6 GiB |
| Logical volume | 4 → 10 GiB |
| Persistent mount | UUID in /etc/fstab |
| Mount options | nodev, nosuid |
| Test dataset | 1,005 files |
| SHA256 after expansion | Matched |
| Mount after reboot | Verified |
| Test restore | 1,005 files restored |

[Storage architecture (RU)](docs/storage.md) ·
[Backup and restore (RU)](docs/backup-restore.md) ·
[Final verification](docs/screenshots/25-storage-final-verification.png)

### Incident investigation

During storage expansion, a device name referred to an existing
physical volume. LVM rejected the initialization attempt.

The original PV was identified using its UUID.
The second disk was verified before continuing the expansion.
The test dataset remained intact.

[Root cause analysis and preventive measures (RU)](docs/incidents/01-lvm-device-renaming.md)

## Controller maintenance

Seven packages were updated on admin-01, including libc6.
After the required reboot, SSH and Chrony were active
and no failed services were reported.

[Package maintenance procedure (RU)](docs/package-management.md) ·
[Post-reboot verification](docs/screenshots/27-admin-post-update.png)

## Run the local checks

On the configured controller, review the [Bash script](scripts/checks/verify-baseline.sh) before running it as root. From the repository root, run

```bash
bash -n scripts/checks/verify-baseline.sh &&
sudo bash scripts/checks/verify-baseline.sh
echo "$?"
```

The [recorded run](docs/evidence/admin-01-baseline.txt) passed all 42 checks. Exit codes are 0 for success, 1 for a failure and 2 for warnings only. The checks assume the lab hostname, NIC names, addresses and LVM layout. They do not provision a fresh server or test connectivity from Windows.

<details>
<summary>Controller report · 42 passed</summary>

![Baseline results](docs/screenshots/01-admin-baseline.png)

</details>

## Recovery and scope

The check script makes no configuration changes. For firewall changes, keep the VMware console available and test a second SSH connection before closing the first. If locked out, restore the management rule from the console and repeat both network tests. See the [recovery procedure](docs/verification.md#recovery). Test data was restored to a separate directory and compared with the original files. Recovery from the Windows-host copy, snapshot recovery and full system recovery remain unverified.
