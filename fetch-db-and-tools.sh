#!/usr/bin/env bash
set -o errexit
set -o nounset
set -o pipefail

# Install EPEL repo
rpm -ivh https://dl.fedoraproject.org/pub/epel/epel-release-latest-9.noarch.rpm

# Install ClamAV ONLY
microdnf install -y clamav clamav-update

# Setup DB Directory
# In the pipeline, the source is mounted at /var/workdir/source
DB_DIR=/var/workdir/source/clamav-db
mkdir -p "$DB_DIR"
chmod 777 "$DB_DIR"

# Run Freshclam 
echo "DatabaseDirectory $DB_DIR" > /tmp/freshclam.conf
echo "DatabaseMirror database.clamav.net" >> /tmp/freshclam.conf
freshclam --config-file=/tmp/freshclam.conf

# Download GPG Key
curl -L -o /var/workdir/source/RPM-GPG-KEY-EPEL-9 https://dl.fedoraproject.org/pub/epel/RPM-GPG-KEY-EPEL-9

# Download OpenShift Client for all supported build architectures.
# Filenames use Docker TARGETARCH conventions so the Dockerfile can select
# the correct tarball via ARG TARGETARCH at build time.
declare -A OC_ARCH_MAP=(
    [amd64]="x86_64"
    [arm64]="aarch64"
    [ppc64le]="ppc64le"
    [s390x]="s390x"
)
for DOCKER_ARCH in "${!OC_ARCH_MAP[@]}"; do
    OC_ARCH="${OC_ARCH_MAP[$DOCKER_ARCH]}"
    curl -L -o "/var/workdir/source/openshift-client-linux-${DOCKER_ARCH}.tar.gz" \
        "https://mirror.openshift.com/pub/openshift-v4/${OC_ARCH}/clients/ocp/stable/openshift-client-linux.tar.gz"
done

# Download ORAS CLI for all supported build architectures.
ORAS_VERSION="1.3.2"
declare -A ORAS_CHECKSUMS=(
    [amd64]="9229ccc6d17bb282039ad4a69abb16dcb887a5bce567c075d731d9b3c7ad8eaf"
    [arm64]="8db4a223bd6034deff198e791ea7cb3af0840df25b7e9f370e2f1f3fd20d389b"
    [ppc64le]="e9904853815a265091a2a7cee76b934a099e04b5c11a7ebc53d93009b3d15cb2"
    [s390x]="98aad2e81f9ccd1d68a148623a3eac3a301383d21fb7ab33b49835fc96157e9e"
)
for DOCKER_ARCH in "${!ORAS_CHECKSUMS[@]}"; do
    outfile="/var/workdir/source/oras-${DOCKER_ARCH}.tar.gz"
    curl -L -o "$outfile" \
        "https://github.com/oras-project/oras/releases/download/v${ORAS_VERSION}/oras_${ORAS_VERSION}_linux_${DOCKER_ARCH}.tar.gz"
    echo "${ORAS_CHECKSUMS[$DOCKER_ARCH]}  $outfile" | sha256sum --check
done
