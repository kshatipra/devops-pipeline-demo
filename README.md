# DevOps pipeline demo

How a change gets from a commit to a running program without anyone copying files by hand, and what happens when the new version is broken.

The program itself is tiny on purpose: a web service that converts Celsius to Fahrenheit. The interesting files are `deploy.sh`, the `Dockerfile` and `.github/workflows/pipeline.yml`.

## What happens on every push

1. **test**: checks the code style with ruff and runs the unit tests
2. **deploy-check**: deploys two good versions and a broken one inside GitHub Actions, and checks that the broken one never goes live
3. **publish**: on the main branch only, uploads the Docker image to GitHub's registry

Each step runs only if the one before it passed.

## Deploy it yourself

You need Docker.

```
docker build --build-arg VERSION=1 --tag temperature-app:1 .
./deploy.sh 1
curl "http://localhost:8080/fahrenheit?celsius=20"
```

Change something, build it as version 2 and run `./deploy.sh 2`. To go back, run `./deploy.sh 1`.

`deploy.sh` first starts the new version on port 8081, next to the old one, and asks `/health` whether the right version answers. Only then does it switch port 8080 over. If the new version crashes, you see its error message and the old version just keeps running.

To see all of that in one go: `./tests/test_deploy.sh`

## Limits

- There is no real server behind this. `deploy.sh` runs on your own computer and inside GitHub Actions.
- The service is gone for a second or two during the switch. Avoiding that needs a load balancer in front of two copies.
