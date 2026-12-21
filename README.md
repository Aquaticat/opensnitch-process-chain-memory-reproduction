# OpenSnitch process cache memory reproduction

This is the regression test for the report
**OpenSnitch's process cache grows quadratically with process depth**.
It exercises the Go exec event handler in an isolated test process.
It needs no privileges, running firewall or loaded eBPF programs.

## Run in a disposable Linux VM

The test creates bounded chains of waiting shells.
Run it inside a disposable VM or on a hosted CI runner.
A host firewall can observe container process starts too.

From this checkout with Podman, run the following for the tested master revision.

```sh
# README.md
podman build --tag localhost/opensnitch-cache-test-20261220 .
podman run --rm --network none --cpus 2 --memory 4g --pids-limit 1000 --blkio-weight 10 \
  localhost/opensnitch-cache-test-20261220
```

For v1.8.0, add `--build-arg REVISION=b404c4c6316760fa7bc415509d3f8d747f7dc9cc` to the build before the final dot.
The build checks the downloaded source against `sources.sha256`, generates the Go protocol files and compiles the test.
The workflow runs both pinned revisions.

## Read the result

`TestProcessTreeCopyGrowth` checks that the leaf still reaches every parent and counts retained tree entries
and distinct parent objects at depths 100, 200 and 400.
When depth doubles, a count growing by more than a factor of three fails the test.
This separates roughly fourfold growth from roughly twofold growth in these samples.
The threshold is a regression check, not a proof for all possible inputs.

On both revisions, look for `distinct Parent Process pointers grew superlinearly`.
The master revision also reports `tree entries grew superlinearly`.
Only a failure at those assertions demonstrates the regression.
Heap and time measurements are diagnostics and vary between runners.

The test and instructions were prepared with AI assistance.
