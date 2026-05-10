# Linux build environment for Playground+, matching the README's
# v2026.1.0 target: GCC 13.x, glibc 2.39, Linux x86_64 (or arm64 on
# Apple Silicon hosts). Source is bind-mounted at /pgplus at runtime.

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        build-essential \
        libcrypt-dev \
        bash \
        rsync \
        file \
        procps \
        less \
        nano \
        inetutils-telnet \
        gdb \
        strace \
        ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# `first_run` uses `more` to display the license. On Ubuntu's
# util-linux `more`, piped stdin is consumed as page-advance input,
# which swallows our scripted "agree" answer in auto-setup. Shim
# `more` to plain cat so it just dumps content and never reads stdin.
RUN printf '#!/bin/sh\nexec cat "$@"\n' > /usr/local/bin/more \
 && chmod +x /usr/local/bin/more

WORKDIR /pgplus

CMD ["/bin/bash"]
