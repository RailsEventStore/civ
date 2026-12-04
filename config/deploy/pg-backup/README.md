# pg-backup

Daily dump of every database in the fuji Postgres cluster, encrypted by restic
and stored in Cloudflare R2. Keeps 7 daily, 4 weekly and 12 monthly snapshots.

## R2

1. Create a private bucket.
2. Create an R2 API token with Object Read & Write, limited to that bucket.
   Its Access Key ID and Secret Access Key go to the env file.

R2 has no object versioning, so whoever holds the token on fuji can delete
the backups. Bucket locks are off on purpose, because `restic forget --prune`
deletes files.

## Install on fuji

Run everything below as `civ`, which has sudo, from
`/home/deploy/civ/config/deploy/pg-backup` after `bin/deploy`. The `deploy`
user has no sudo.

Ubuntu 22.04 ships restic 0.12, so take the current `linux_amd64` binary from
https://github.com/restic/restic/releases instead:

```
bunzip2 restic_*_linux_amd64.bz2
sudo install -m 755 restic_*_linux_amd64 /usr/local/bin/restic
sudo install -m 755 pg-backup /usr/local/bin/pg-backup
sudo install -m 644 pg-backup.service pg-backup.timer /etc/systemd/system/
sudo install -d -m 750 -g postgres /etc/pg-backup
sudo install -m 640 -g postgres pg-backup.env.example /etc/pg-backup/pg-backup.env
sudo install -m 640 -g postgres /dev/null /etc/pg-backup/restic.pass
```

Fill in `/etc/pg-backup/pg-backup.env`, put a long random password in
`/etc/pg-backup/restic.pass` and keep a copy outside fuji. Without it the
backups cannot be read.

```
sudo -u postgres bash -c 'set -a; . /etc/pg-backup/pg-backup.env; restic init'
sudo systemctl daemon-reload
sudo systemctl start pg-backup.service
sudo journalctl -u pg-backup -n 50 --no-pager
sudo systemctl enable --now pg-backup.timer
```

## Restore

```
sudo -u postgres bash -c 'set -a; . /etc/pg-backup/pg-backup.env
  restic snapshots --tag postgres
  restic restore latest --tag postgres --target /var/lib/pg-backup/restore'
```

The dumps are under `/var/lib/pg-backup/restore/var/lib/pg-backup/dumps/`.
Restore roles from `globals.sql` with `psql` on a fresh cluster, then each
database with `pg_restore --create -d postgres <db>.dump`.

To test a backup without touching production, restore one dump into a
scratch database and compare row counts with the live one:

```
createdb restore_check
pg_restore --no-owner -d restore_check civ_bot_production.dump
```
