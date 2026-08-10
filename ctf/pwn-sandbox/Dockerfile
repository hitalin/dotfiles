# CTF pwn 開発/検証用サンドボックス。
# target の Ubuntu/glibc に合わせるため UBUNTU_TAG をビルド引数で切替可能。
#   docker build --build-arg UBUNTU_TAG=22.04 -t ctf-pwn:22.04 .
#   docker build --build-arg UBUNTU_TAG=24.04 -t ctf-pwn:24.04 .
ARG UBUNTU_TAG=24.04
FROM ubuntu:${UBUNTU_TAG}

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      gdb gdbserver python3 python3-pip python3-venv \
      build-essential gcc-multilib patchelf file strace ltrace \
      ltrace libc6-dbg curl ca-certificates git ruby \
    && rm -rf /var/lib/apt/lists/*

# pwntools と one_gadget（libc の magic gadget 探索）
RUN pip3 install --no-cache-dir --break-system-packages pwntools ropgadget \
    && gem install --no-document one_gadget

# pwndbg（コンテナ内 gdb 用）
RUN git clone --depth 1 https://github.com/pwndbg/pwndbg /opt/pwndbg \
    && cd /opt/pwndbg && ./setup.sh || true \
    && echo "source /opt/pwndbg/gdbinit.py" > /root/.gdbinit

WORKDIR /ctf
CMD ["/bin/bash"]
