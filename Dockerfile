# 基础镜像：bookworm + Python>=3.10（py-tgcalls 2.x 依赖的 ntgcalls>=2.0.7 仅提供 cp310+ wheel，3.9 会 pip 失败）
#   --build-arg BASE_IMAGE=python:3.11-bookworm
# 默认 USE_CN_APT=1（走清华，避免 deb.debian.org / Fastly 502）；海外直连可用 --build-arg USE_CN_APT=0
ARG BASE_IMAGE=public.ecr.aws/docker/library/python:3.11-bookworm
FROM ${BASE_IMAGE}

# 合规：固定到目标分支/提交（优先 GIT_COMMIT）；留空则保持构建上下文快照
ARG GIT_REF=
ARG GIT_COMMIT=
# 强制安装 Mongo（1=是）；默认 0，且仅在文档中出现 motor/Mongo 说明时再装
ARG INSTALL_MONGODB=0
# 1=将 /etc/apt 下所有含官方域名的源改为清华（*.sources / *.list / sources.list）
ARG USE_CN_APT=1

ENV DEBIAN_FRONTEND=noninteractive

# 系统依赖 + Node（Debian 自带 nodejs/npm）；镜像替换脚本供后续 RUN 复用
RUN set -eux; \
    install -d /usr/local/lib/docker-apt; \
    printf '%s\n' \
        '#!/bin/sh' \
        'set -e' \
        'if [ -d /etc/apt/sources.list.d ]; then' \
        '  find /etc/apt/sources.list.d -maxdepth 1 -type f \( -name "*.sources" -o -name "*.list" \) | while IFS= read -r f; do' \
        '    grep -qE "deb\\.debian\\.org|security\\.debian\\.org" "$f" 2>/dev/null || continue' \
        '    sed -i -E -e "s|https?://deb\\.debian\\.org/debian|https://mirrors.tuna.tsinghua.edu.cn/debian|g" -e "s|https?://security\\.debian\\.org/debian-security|https://mirrors.tuna.tsinghua.edu.cn/debian-security|g" "$f"' \
        '  done' \
        'fi' \
        'if [ -f /etc/apt/sources.list ] && grep -qE "deb\\.debian\\.org|security\\.debian\\.org" /etc/apt/sources.list; then' \
        '  sed -i -E -e "s|https?://deb\\.debian\\.org/debian|https://mirrors.tuna.tsinghua.edu.cn/debian|g" -e "s|https?://security\\.debian\\.org/debian-security|https://mirrors.tuna.tsinghua.edu.cn/debian-security|g" /etc/apt/sources.list' \
        'fi' \
        > /usr/local/lib/docker-apt/mirror.sh; \
    chmod +x /usr/local/lib/docker-apt/mirror.sh; \
    printf '%s\n' \
        'Acquire::Retries "5";' \
        'Acquire::http::Timeout "120";' \
        > /etc/apt/apt.conf.d/99docker-apt; \
    if [ "${USE_CN_APT}" = "1" ]; then sh /usr/local/lib/docker-apt/mirror.sh; fi; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        ffmpeg \
        git \
        nodejs \
        npm \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY . /app

# Git：含 .git 时 checkout 到指定场景；否则在 /app 内 init 并提交「初始场景」基线
RUN set -eux; \
    git config --global user.email "agent@docker.local"; \
    git config --global user.name "Agent Docker"; \
    git config --global init.defaultBranch main; \
    if [ -d .git ]; then \
        git fetch --all --tags 2>/dev/null || true; \
        if [ -n "${GIT_COMMIT}" ]; then \
            git checkout -f "${GIT_COMMIT}"; \
        elif [ -n "${GIT_REF}" ]; then \
            git checkout -f "${GIT_REF}" 2>/dev/null || true; \
        fi; \
        git clean -fdx; \
    else \
        git init; \
        git add -A; \
        if git diff --cached --quiet; then \
            git commit --allow-empty -m "initial-scene-baseline"; \
        else \
            git commit -m "initial-scene-baseline"; \
        fi; \
    fi

# 无凭据文件时写入占位 local.env（mock Telegram 等外部配置）；运行时可挂载覆盖
RUN set -eux; \
    if [ ! -f local.env ] && [ ! -f .env ]; then \
        printf '%s\n' \
            'SESSION_NAME=' \
            'BOT_TOKEN=0000000000:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA' \
            'BOT_NAME=Baseline' \
            'BOT_USERNAME=baseline_bot' \
            'SUDO_USERS=0' \
            'API_ID=12345' \
            'API_HASH=0123456789abcdef0123456789abcdef' \
            > local.env; \
    fi

# 仅在 INSTALL_MONGODB=1，或在 docs 与 README 中检测到 motor/Mongo 使用说明时安装 mongodb-org
RUN set -eux; \
    need=0; \
    if [ "${INSTALL_MONGODB}" = "1" ]; then need=1; fi; \
    doc_pat='(from[[:space:]]+motor|import[[:space:]]+motor|pip[[:space:]]+install[[:space:]].*motor|使用[[:space:]]*motor|[Mm]ongo[[:space:]]*[Dd][Bb]|mongodb(\+srv)?://|MONGODB_URI|AsyncIOMotorClient)'; \
    if [ "$need" = "0" ] && [ -d docs ]; then \
        if grep -RIlEq "$doc_pat" docs --include='*.md' --include='*.rst' --include='*.txt' 2>/dev/null; then need=1; fi; \
    fi; \
    if [ "$need" = "0" ] && [ -f README.md ]; then \
        if grep -qE "$doc_pat" README.md; then need=1; fi; \
    fi; \
    if [ "$need" = "1" ]; then \
        if [ "${USE_CN_APT}" = "1" ]; then sh /usr/local/lib/docker-apt/mirror.sh; fi; \
        apt-get update; \
        apt-get install -y --no-install-recommends gnupg; \
        . /etc/os-release; \
        codename="${VERSION_CODENAME}"; \
        case "$codename" in bookworm|bullseye|buster) ;; *) codename=bookworm ;; esac; \
        curl -fsSL https://www.mongodb.org/static/pgp/server-7.0.asc | gpg -o /usr/share/keyrings/mongodb-server-7.0.gpg --dearmor; \
        echo "deb [ signed-by=/usr/share/keyrings/mongodb-server-7.0.gpg ] https://repo.mongodb.org/apt/debian ${codename}/mongodb-org/7.0 main" > /etc/apt/sources.list.d/mongodb-org-7.0.list; \
        apt-get update; \
        apt-get install -y --no-install-recommends mongodb-org; \
        mkdir -p /data/db; \
        rm -rf /var/lib/apt/lists/*; \
        : > /app/.docker-mongodb-installed; \
    fi

RUN printf '%s\n' \
    '#!/bin/sh' \
    'set -e' \
    'if [ "${START_MONGODB:-1}" = "1" ] && [ -f /app/.docker-mongodb-installed ]; then' \
    '  export MONGODB_URI="${MONGODB_URI:-mongodb://127.0.0.1:27017/maha}"' \
    '  mkdir -p /data/db' \
    '  mongod --dbpath /data/db --bind_ip 127.0.0.1 --fork --logpath /data/db/mongod.log' \
    'fi' \
    'exec "$@"' \
    > /app/docker-entrypoint.sh \
    && chmod +x /app/docker-entrypoint.sh

RUN pip3 install --no-cache-dir --upgrade pip \
    && pip3 install --no-cache-dir -U -r requirements.txt

ENTRYPOINT ["/app/docker-entrypoint.sh"]
CMD ["python3", "main.py"]
