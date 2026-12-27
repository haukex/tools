#!/bin/bash
set -euo pipefail
cd -- "$( dirname -- "${BASH_SOURCE[0]}" )"/..

# This script should mirror what the GitHub Action runners do.

perl -wM5.014 -MCPAN::Meta::YAML=Load -0777 -ne \
    'print "$_\0" for @{Load($_)->{jobs}{"perl-tests"}{strategy}{matrix}{perl_ver}}' \
    .github/workflows/tests.yml |
while IFS= read -r -d '' perl_tag; do
    docker run --rm --mount type=bind,src=.,dst=/usr/src/app -w /usr/src/app "perl:$perl_tag" \
        sh -c 't/docker_apt_get.sh p7zip-full && cpanm --notest local::lib && cpanm --installdeps --notest . && make perl-tests'
    echo -e "\e[1;32m*** Done with Perl $perl_tag\e[0m"
done
echo -e "\n=====> \e[1;32mALL GOOD\e[0m <====="
