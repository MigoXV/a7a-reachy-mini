# reachy-mini-deamon systemd installer

This directory contains a small installer for running `reachy-mini-deamon` as a
systemd service. The installer uses `pipx` to install the Python application for
the selected runtime user with Python 3.10, then writes and enables a
system-level unit.

## Usage

```bash
cd deploy/systemd
./install-reachy-mini-deamon-systemd.sh
```

By default the script:

- installs the `reachy-mini-deamon` package with `pipx`
- requires `python3.10` and `python3.10-venv` to already be installed
- creates the pipx virtual environment with `python3.10`
- runs the service as the invoking sudo user, or the current user
- creates `/etc/systemd/system/reachy-mini-deamon.service`
- enables and starts the service

## Useful overrides

Install from a local package directory:

```bash
./install-reachy-mini-deamon-systemd.sh --package /path/to/reachy-mini-deamon
```

Install from a git URL:

```bash
./install-reachy-mini-deamon-systemd.sh --package 'git+https://example.com/reachy-mini-deamon.git'
```

Run under a specific Linux user:

```bash
./install-reachy-mini-deamon-systemd.sh --user radxa
```

Use an explicit Python 3.10 path:

```bash
./install-reachy-mini-deamon-systemd.sh --python /usr/bin/python3.10
```

Create the unit without starting it:

```bash
./install-reachy-mini-deamon-systemd.sh --no-start
```

Check the service after installation:

```bash
systemctl status reachy-mini-deamon.service
journalctl -u reachy-mini-deamon.service -f
```
