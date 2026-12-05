# 動画の実演用イメージ。使い捨てコンテナの中で自分の CA を作り、HTTPS を張り、失効まで試す。
# 鍵・証明書はすべてコンテナ内で生成する使い捨て。ドメインは予約済みの example.com、ホスト名は demo。
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends openssl nginx curl ca-certificates tree \
 && rm -rf /var/lib/apt/lists/* \
 && printf '%s\n' 'PS1="\u@\h:\w\$ "' >> /etc/bash.bashrc
COPY ca.cnf /ca/ca.cnf
COPY nginx-ssl.conf /etc/nginx/sites-available/default
COPY scenario.sh /usr/local/bin/scenario.sh
RUN chmod 755 /usr/local/bin/scenario.sh && mkdir -p /ca/newcerts /srv/www && echo 'hello from https' > /srv/www/index.html
WORKDIR /ca
ENTRYPOINT ["/usr/local/bin/scenario.sh"]
