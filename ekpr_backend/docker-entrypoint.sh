#!/bin/sh
# Migrasi dulu supaya skema siap, lalu API mengambil alih proses ini (exec)
# sehingga sinyal stop dari Docker diterima langsung oleh server.
set -e
/app/migrate
exec /app/api
