# Linux Fleet Automation

[Русская версия](README_RU.md) · [Verification log / Журнал проверок](docs/verification.md)

Can an operator still reach the controller after a reboot while SSH stays blocked on its NAT interface? On **admin-01**, a key-based login from Windows succeeded over VMnet2. The same client reached the NAT address by ping, but UFW blocked TCP port 22.

The first milestone covers one Ubuntu Server 24.04 LTS controller on VMware Workstation. The controller is configured manually. Ansible roles and the three target nodes are planned.

## Network

```mermaid
flowchart TD
    W["Windows · 10.10.10.1"] -->|SSH| M["VMnet2 · Management"]
    M --> A["admin-01 · ens34 · 10.10.10.10"]
    A -->|ens33 · DHCP| N["VMnet8 · NAT"]
    N -->|APT and NTP| I["Internet"]
    W -->|TCP 22 via VMnet8| F["UFW on ens33 · blocked"]
```

[VMware networks](docs/screenshots/07-vmware-networks.png) · [Routes](docs/screenshots/02-admin-network.png) · [Firewall](docs/screenshots/04-ufw-firewall.png)

![Windows TCP checks for SSH on management and NAT](docs/screenshots/06-network-isolation.png)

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

The check script makes no configuration changes. For firewall changes, keep the VMware console available and test a second SSH connection before closing the first. If locked out, restore the management rule from the console and repeat both network tests. See the [recovery procedure](docs/verification.md#recovery). No snapshot restore or independent backup recovery is claimed.
