# TLS certificates for the nginx edge proxy

`docker-compose.prod.yml` mounts this directory read-only at `/etc/nginx/certs`
and nginx expects two files:

- `fullchain.pem` — server certificate (+ intermediate chain)
- `privkey.pem`   — the private key

**Never commit these.** Add `backend/nginx/certs/*.pem` to `.gitignore` (once the
repo is initialized). Only this README is tracked.

## Production
Use a certificate from a trusted CA. With Let's Encrypt / certbot, copy or symlink
the issued `fullchain.pem` + `privkey.pem` here, then reload nginx:

```sh
docker compose -f docker-compose.prod.yml exec nginx nginx -s reload
```

## Local testing (self-signed)

```sh
cd backend
mkdir -p nginx/certs
openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
  -keyout nginx/certs/privkey.pem \
  -out    nginx/certs/fullchain.pem \
  -subj   "/CN=localhost"
```

Browsers warn on a self-signed cert — expected for local testing only.
