# reachy-mini-daemon systemd installer

This directory contains a small installer for running `reachy-mini-daemon` as a
systemd service. The installer uses `pipx` to install the Python application for
the selected runtime user with Python 3.10, then writes and enables a
system-level unit.

## Usage

```bash
cd deploy/systemd
./install-reachy-mini-daemon-systemd.sh
```

By default the script:

- installs the `reachy-mini==1.3.1` package with `pipx`
- requires `python3.10` and `python3.10-venv` to already be installed
- creates the pipx virtual environment with `python3.10`
- runs the service as the invoking sudo user, or the current user
- creates `/etc/systemd/system/reachy-mini-deamon.service`
- enables and starts the service

## Useful overrides

Install from a local package directory:

```bash
./install-reachy-mini-daemon-systemd.sh --package /path/to/reachy-mini
```

Install a different released version:

```bash
./install-reachy-mini-daemon-systemd.sh --package 'reachy-mini==1.6.3'
```

If the package spec installs under a different pipx package name, pass it
explicitly:

```bash
./install-reachy-mini-daemon-systemd.sh --package /path/to/reachy-mini --pipx-package reachy-mini
```

Install from a git URL:

```bash
./install-reachy-mini-daemon-systemd.sh --package 'git+https://example.com/reachy-mini.git'
```

Run under a specific Linux user:

```bash
./install-reachy-mini-daemon-systemd.sh --user radxa
```

Use an explicit Python 3.10 path:

```bash
./install-reachy-mini-daemon-systemd.sh --python /usr/bin/python3.10
```

Create the unit without starting it:

```bash
./install-reachy-mini-daemon-systemd.sh --no-start
```

Check the service after installation:

```bash
systemctl status reachy-mini-deamon.service
journalctl -u reachy-mini-deamon.service -f
```
