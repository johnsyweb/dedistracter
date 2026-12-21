# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

FROM debian:trixie@sha256:db311a288aef4e4e0a3c2c1de9a948150774c7a16ac449fc117c899faff8902c AS builder

# Install build dependencies
RUN apt-get update && apt-get install -y \
    devscripts \
    debhelper \
    bash \
    sqlite3 \
    git \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /build

# Copy the source code
COPY . /build/

# Build the package
RUN dpkg-buildpackage -us -uc

# Export stage - this creates the output files available for extraction
FROM scratch AS output
COPY --from=builder /build/../*.deb /
COPY --from=builder /build/../*.dsc /
COPY --from=builder /build/../*.tar.gz /
COPY --from=builder /build/../*.changes /
