# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

FROM debian:bookworm@sha256:b67460dbc208490b4a9bc304fbf64bdbba683ac535343686e2fe5639eeffd9e6 AS builder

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
