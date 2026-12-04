# SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
#
# SPDX-License-Identifier: MIT

ARG \
    BASE_IMAGE

FROM ${BASE_IMAGE}

LABEL \
        org.opencontainers.image.title="CoreDNS" \
        org.opencontainers.image.description="DNS Server" \
        org.opencontainers.image.url="https://hub.docker.com/r/nfrastack/coredns" \
        org.opencontainers.image.documentation="https://github.com/nfrastack/container-coredns/blob/main/README.md" \
        org.opencontainers.image.source="https://github.com/nfrastack/container-coredns.git" \
        org.opencontainers.image.authors="Nfrastack <code@nfrastack.com>" \
        org.opencontainers.image.vendor="Nfrastack <https://www.nfrastack.com>" \
        org.opencontainers.image.licenses="MIT"

COPY CHANGELOG.md /usr/src/container/CHANGELOG.md
COPY LICENSE /usr/src/container/LICENSE
COPY README.md /usr/src/container/README.md

ARG \
    COREDNS_REPO_URL="https://github.com/coredns/coredns" \
    COREDNS_VERSION="v1.15.0" \
    COREDNS_UID="5353" \
    COREDNS_GID="5353" \
    GIT_SHA

ENV \
    IMAGE_NAME="nfrastack/coredns" \
    IMAGE_REPO_URL="https://github.com/nfrastack/container-coredns/"

RUN echo "" && \
    set -a && \
    COREDNS_RUN_DEPS_ALPINE="${COREDNS_EXTRA_RUN_DEPS_ALPINE}" && \
    COREDNS_RUN_DEPS_DEBIAN="${COREDNS_EXTRA_RUN_DEPS_DEBIAN}" && \
    BUILD_ENV=" \
                container/CONTAINER_ENABLE_MESSAGING=FALSE \
                container/CONTAINER_ENABLE_SCHEDULING=TRUE \
                container/CONTAINER_ENABLE_LOGROTATE=TRUE \
                10-coredns/CONTAINER_USER_COREDNS=${COREDNS_UID} \
                10-coredns/CONTAINER_GROUP_COREDNS=${COREDNS_GID} \
            " && \
    nfx build log image && \
    nfx user add --uid "${COREDNS_UID}" --gid "${COREDNS_GID}" --no-home coredns && \
    nfx package update && \
    nfx package upgrade && \
    nfx package install \
                        COREDNS_RUN_DEPS \
                        && \
    nfx package build go buildtime && \
    nfx build repo clone "${COREDNS_REPO_URL}" "${COREDNS_VERSION}" && \
    cd /usr/src/coredns && \
    CGO_ENABLED=0 go build \
                            -tags="grpcnotrace" \
                            -trimpath \
                            -ldflags="-s -w -X github.com/coredns/coredns/coremain.GitCommit=${COREDNS_VERSION}" \
                            -o /usr/local/bin/coredns \
                            . \
                            && \
    nfx build log add CoreDNS "${COREDNS_VERSION}" "${COREDNS_REPO_URL}" && \
    nfx package install libcap && \
    setcap cap_net_bind_service+ep /usr/local/bin/coredns && \
    nfx package remove libcap && \
    nfx file create-folder --owner coredns:coredns /config /data /logs && \
    nfx package cleanup && \
    nfx build sbom snapshot

COPY rootfs /
