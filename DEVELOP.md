# Dedistracter Development

This document provides information for developers and contributors.

## Project Structure

```
dedistracter/
├── block-distractions.sh          # Enable distraction domains
├── unblock-distractions.sh        # Disable distraction domains
├── dedistracter-cron-generator    # Utility to generate cron entries
├── README.md                       # User documentation
├── INSTALL.md                      # Build and installation guide
├── LICENSE                         # MIT License
├── mise.toml                       # Pinned tools (node, aube, shellcheck)
├── script/                         # bootstrap, lint, package, cibuild and friends
├── docs/adr/                       # Architecture decision records
├── debian/                         # Debian packaging
│   ├── control                    # Package metadata
│   ├── rules                      # Build rules
│   ├── postinst                   # Post-installation script
│   ├── prerm                      # Pre-removal script
│   ├── copyright                  # Copyright information
│   ├── changelog                  # Version history
│   ├── compat                     # debhelper compatibility version
│   └── dedistracter.default       # Default configuration
└── DEVELOP.md                      # This file
```

## Design Decisions

### Why Shell Scripts?

- Minimal dependencies
- Works directly on Raspberry Pi
- Easy to audit and understand
- Directly integrates with cron
- No need for Python or other interpreters

### Database Approach

The scripts use SQLite directly instead of Pi Hole's API because:
- More reliable in cron context
- Simpler error handling
- Guaranteed atomicity
- Works offline if needed

### Comment-based Filtering

We use a `scheduling` comment in the domainlist to identify which domains should be affected:
- Easy to identify in the UI
- Allows mixed manual and scheduled domains
- Survives gravity updates
- Clear intent

## Pi Hole v6 Database Schema

Dedistracter is designed from the ground up for Pi Hole v6:
- Uses `gravity.db` SQLite database
- Interacts with `domainlist` table
- Relies on `enabled` column (1 = blocked, 0 = unblocked)
- Uses `comment` field for domain filtering

Our scripts are built with Pi Hole v6 in mind:
- Explicit error checking
- Path configuration via env variables
- Proper error messages
- Handles database locking gracefully

## Testing

### Manual Testing

```bash
# Add test domains
sqlite3 /etc/pihole/gravity.db <<EOF
INSERT INTO domainlist (domain, type, enabled, comment)
VALUES 
  ('example-block.local', 1, 1, 'scheduling'),
  ('example-unblock.local', 1, 0, 'scheduling');
EOF

# Test blocking
./block-distractions.sh

# Verify
sqlite3 /etc/pihole/gravity.db "SELECT domain, enabled FROM domainlist WHERE comment = 'scheduling';"

# Test unblocking
./unblock-distractions.sh

# Verify
sqlite3 /etc/pihole/gravity.db "SELECT domain, enabled FROM domainlist WHERE comment = 'scheduling';"
```

### Integration Testing

```bash
# Build the package
dpkg-buildpackage -us -uc

# Install in a test environment or VM
sudo dpkg -i ../dedistracter_*.deb

# Verify installation
sudo /opt/dedistracter/block-distractions.sh
sudo /opt/dedistracter/unblock-distractions.sh

# Check cron entries
crontab -l

# Simulate cron execution (as root)
sudo bash -lc '/opt/dedistracter/block-distractions.sh'
```

## Contributing

### Areas for Improvement

1. **Systemd service integration**
   - Create a systemd timer instead of cron

2. **Configuration UI**
   - Web interface to set times and domains

3. **Logging**
   - Better logging to syslog

4. **Testing framework**
   - Automated test suite

5. **Documentation**
   - Video tutorials
   - Troubleshooting guide expansion

6. **Multiple schedule sets**
   - Different schedules for different days
   - Holiday exceptions

### Code Style

- Bash scripts use `set -e` for error handling
- Explicit error messages to stderr (`>&2`)
- Double-quoted variables
- Comments for non-obvious code
- No fancy bash features (maintain compatibility)

### Testing Changes

Before submitting changes, run the same checks as CI. This needs [mise](https://mise.jdx.dev/) and Docker:

```bash
mise run bootstrap   # install tools and a frozen dependency tree
mise run cibuild     # audit, bash -n and shellcheck, then build the .deb in Docker
```

Then test on a Raspberry Pi if possible, and build the package and test installation.

### Dependencies

Node is used only for [semantic-release](https://semantic-release.gitbook.io/), installed by [aube](https://aube.jdx.dev/) from `aube-lock.yaml` (paranoid mode, seven-day cooling; see [ADR 0001](docs/adr/0001-aube-paranoid-package-manager.md)). [Renovate](https://docs.renovatebot.com/) keeps npm packages, GitHub Actions and the Docker base image current using the shared [johnsyweb/renovate-config](https://github.com/johnsyweb/renovate-config) preset, with access and the `require-ci-clean-build` branch ruleset managed in [johnsyweb/github-infra](https://github.com/johnsyweb/github-infra). The ruleset requires `renovate-verify` and `ci`. The `aube-lock` workflow regenerates `aube-lock.yaml` and runs `./script/cibuild` on Renovate branches; for other pull requests the `renovate-verify` job in `ci.yml` passes once `ci` succeeds (see [ADR 0002](docs/adr/0002-renovate-for-dependency-updates.md)). Run `mise run update-deps` to bump within the ranges in `package.json` locally.

Release commits are pushed to `main` over SSH with the write deploy key titled `semantic-release` (Actions secret `RELEASE_DEPLOY_KEY`), because `GITHUB_TOKEN` cannot bypass the ruleset. Keep only that write key.

## Version History

### v1.0.0 (Current)
- Initial release
- Pi Hole v6 support
- Debian package
- Environment variable configuration

### Future Versions

- v1.1.0: Systemd timer support
- v2.0.0: Configuration API
- v2.1.0: Advanced scheduling (e.g., per-day configuration)

## Contact

For issues, questions, or contributions, please visit:
https://github.com/johnsyweb/dedistracter
