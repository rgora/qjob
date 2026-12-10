# Global queue across independent clusters

[English](README-GLOBAL.md) | [Polski](README-GLOBAL.pl.md)

The optional `global` dispatcher forwards single-node file-based jobs to a
configured target Slurm controller. It is separate from WCSS and requires a
shared working filesystem and a per-user coordinator service.

```bash
cd /shared/my-project
Orca -p global -c 8 -m 20 -t 72 calculation.inp
qglobal status
qglobal cancel global-IDENTIFIER
```

`squeue` shows jobs already forwarded to the local controller;
`qglobal status` also shows jobs waiting at the coordinator. Interpret a local
job ID together with its hostname.

The dispatcher checks candidate starts using `sbatch --test-only` and forwards
to one target expected to start now. An estimate is not a reservation: the job
may still wait in that controller's queue. Forwarded or running jobs do not
migrate. Inputs and auxiliary data must remain accessible under the configured
shared root; the dispatcher neither copies local home directories nor snapshots
input contents at submission. Each target uses its own scratch configuration.

Requests are not reduced to fit a smaller host. Configure host capacities in
`/etc/qjob/global.json`. The bundled Solvay example uses bohr/bose (32 cores,
488 GiB) and ligol (8 physical cores, 175 GiB); adjust it for another deployment.
Host pinning, scheduler identities, QoS, reservations, GRES, dependencies,
exclusive requests and local execution are rejected for global submissions.
Directory/argument-based jobs such as TURBOMOLE are not supported.

## Administrator setup

Install and configure local qjob on each target, then run
`sudo bash site/install-global.sh`. Set the coordinator, shared root and target
limits in `/etc/qjob/global.json`, and `QJOB_DISPATCH_HOST` in the site configuration.
The supplied installer/service template uses bose as the coordinator.

```bash
sudo systemctl enable --now qjob-global@USERNAME
systemctl status qjob-global@USERNAME
journalctl -u qjob-global@USERNAME
```

Each user needs their own service instance, checked host keys and noninteractive
SSH access from the coordinator to every target, including itself.
The dispatcher runs as that user, not root. A dedicated
`~/.ssh/qjob-global_ed25519` is used when present. Queue state is private under
`~/.local/state/qjob-global` on the coordinator.

## Interrupted submissions

Before contacting Slurm, the dispatcher durably records `SUBMITTING` and a
unique `global-<UUID>` job name. If the reply is lost, it checks `squeue` and
`sacct` rather than submitting again. An uncertain record remains `SUBMITTING`
for investigation. Do not reset it to `PENDING` without ruling out an existing
job on the recorded target.

`qglobal cancel` stops a globally waiting job or sends `scancel` to the target
for an already forwarded job. It refuses to guess an unknown local job ID.
Tests: `python3 tests/test_global.py`.
