FROM debian:13-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979 AS base-deb13

# Install through the official repository, retaining APT's normal signature and
# package checksum verification. No local customer archives are build inputs.
RUN test "$(dpkg --print-architecture)" = amd64 \
    && apt-get update -o APT::Update::Error-Mode=any \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates wget \
    && wget --https-only --timeout=30 --tries=2 -O /tmp/sigclear-repos.deb \
         https://sigclear.com/repos/bootstrap/sigclear-repos.deb \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y /tmp/sigclear-repos.deb \
    && sed -i 's#http://sigclear.com/repos/debian#https://sigclear.com/repos/debian#' \
         /etc/apt/sources.list.d/sigclear.sources \
    && apt-get update -o APT::Update::Error-Mode=any \
    && SIGCLEAR_SKIP_IDENTITY_INIT=1 DEBIAN_FRONTEND=noninteractive \
       apt-get install -y --no-install-recommends \
         sigclear-schedule sigclear-license sigclear-develop sigclear-document \
         sigclear-experiment sigclear-soig sigclear-dsp sigclear-io sigclear-optim sigclear-plot \
         git gcc libc6-dev make dpkg-dev fakeroot \
         python3 python3-cryptography libfftw3-dev liblapack-dev zlib1g-dev libssl-dev \
         texlive-latex-extra texlive-font-utils texlive-fonts-recommended biber \
         ghostscript imagemagick poppler-utils tini \
    && rm -rf /tmp/sigclear-repos.deb /var/lib/apt/lists/* \
    && groupadd --gid 1000 workspace \
    && useradd --uid 1000 --gid 1000 --create-home --shell /bin/bash workspace \
    && install -d -o workspace -g workspace -m 0755 /workspace \
    && chmod 0700 /home/workspace \
    && install -d -o workspace -g workspace -m 0700 /home/workspace/.sigclear

ENV SIGCLEAR=/opt/sigclear \
    PATH=/opt/sigclear/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    LD_LIBRARY_PATH=/opt/sigclear/lib64:/opt/sigclear/lib \
    MANPATH=/opt/sigclear/man: \
    HOME=/home/workspace \
    PYTHONDONTWRITEBYTECODE=1 \
    LANG=C.UTF-8
LABEL org.opencontainers.image.title="SIGCLEAR workspace" \
      org.opencontainers.image.description="Linux workspace for Workflow Automation, Document Automation and Development Toolchain"
WORKDIR /workspace
USER 1000:1000
ENTRYPOINT ["/usr/bin/tini", "-g", "--"]
CMD ["sgrun"]
