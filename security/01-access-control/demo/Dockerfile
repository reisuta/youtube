# 動画の実演用イメージ。ホストには一切触れない使い捨てコンテナで Linux のアクセス制御を試す。
# ユーザー名・ホスト名・パスはすべてダミー。実際の環境の情報は入れない。
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends acl attr libcap2-bin iputils-ping tree \
 && rm -rf /var/lib/apt/lists/* \
 && useradd -m -s /bin/bash alice \
 && useradd -m -s /bin/bash bob \
 && useradd -m -s /bin/bash carol \
 && groupadd dev && usermod -aG dev alice && usermod -aG dev bob && usermod -aG dev carol \
 && mkdir -p /srv/project \
 && chown alice:dev /srv/project && chmod 750 /srv/project \
 && printf '%s\n' 'PS1="\u@\h:\w\$ "' 'alias ls="ls --color=auto"' >> /etc/bash.bashrc \
 && for u in alice bob carol; do echo 'PS1="\u@\h:\w\$ "' >> /home/$u/.bashrc; done
COPY scenario.sh /usr/local/bin/scenario.sh
RUN chmod 755 /usr/local/bin/scenario.sh
WORKDIR /srv/project
ENTRYPOINT ["/usr/local/bin/scenario.sh"]
