FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      zsh \
      curl \
      procps \
      findutils \
      coreutils \
      ca-certificates \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY . .

# Windows checkouts may lose the executable bit, so set it here as well.
RUN find /app -type f -name '*.zsh' -exec chmod +x {} +

CMD ["zsh", "/app/tests/run_tests.zsh"]
