FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends openssh-server git ca-certificates && rm -rf /var/lib/apt/lists/*
RUN useradd -m -s /bin/bash git && echo "git:$(head -c 24 /dev/urandom | base64)" | chpasswd && mkdir -p /run/sshd /home/git/.ssh /srv/org && \
    git init -q --bare /srv/org/repo.git && git -C /srv/org/repo.git symbolic-ref HEAD refs/heads/main && \
    git clone -q /srv/org/repo.git /tmp/w && cd /tmp/w && git -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m init && git push -q origin HEAD:main && \
    ln -s /srv/org /home/git/org && chown -R git:git /srv/org /home/git
CMD ["sh", "-c", "cp /key/id.pub /home/git/.ssh/authorized_keys && chown git:git /home/git/.ssh/authorized_keys && exec /usr/sbin/sshd -D -e"]
