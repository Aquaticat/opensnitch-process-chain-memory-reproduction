# Keep the generator and compiler identical across the two source revisions.
FROM docker.io/library/golang:1.27@sha256:5f1b98fa02fe396ebce2a0227a0e08309e11792915b9dd2e1f71053d7e7e6666
RUN apt-get update && apt-get install --yes --no-install-recommends libnetfilter-queue-dev protobuf-compiler
RUN go install google.golang.org/protobuf/cmd/protoc-gen-go@v1.34.1 && \
    go install google.golang.org/grpc/cmd/protoc-gen-go-grpc@v1.3.0
WORKDIR /src
ARG REVISION=a1353848ba1b660320e90cefea782c3fba272c00
COPY sources.sha256 .
RUN curl --fail --silent --show-error --location --retry 3 \
      "https://codeload.github.com/evilsocket/opensnitch/tar.gz/${REVISION}" -o "${REVISION}.tar.gz" && \
    grep -F "  ${REVISION}.tar.gz" sources.sha256 > selected.sha256 && \
    sha256sum --check selected.sha256 && \
    tar --extract --file "${REVISION}.tar.gz" --strip-components=1
WORKDIR /src/proto
RUN protoc -I. ui.proto --go_out=../daemon/ui/protocol/ --go-grpc_out=../daemon/ui/protocol/ \
    --go_opt=paths=source_relative --go-grpc_opt=paths=source_relative
WORKDIR /src/daemon
COPY events_tree_growth_test.go procmon/ebpf/
RUN go test -c -o /test-cache ./procmon/ebpf && go mod verify
USER 65534:65534
ENTRYPOINT ["/test-cache", "-test.v", "-test.run=^TestProcessTreeCopyGrowth$"]
