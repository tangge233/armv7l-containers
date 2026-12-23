#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${project_dir}/../.." && pwd)"

name="$(jq -r .name "${project_dir}/project.json")"
version="${VERSION:-$(jq -r .version "${project_dir}/project.json")}"
upstream="$(jq -r .upstream "${project_dir}/project.json")"
ref="${REF:-}"
if [ -z "${ref}" ]; then
	if [ -n "${VERSION:-}" ]; then
		ref="${version}"
	else
		ref="$(jq -r '.ref // empty' "${project_dir}/project.json")"
		ref="${ref:-${version}}"
	fi
fi

work_dir="${repo_root}/.work/${name}"
src_dir="${work_dir}/src"
rootfs_dir="${project_dir}/rootfs"

rm -rf "${work_dir}" "${rootfs_dir}"
mkdir -p "${work_dir}"

echo "==> ${name}: fetching ${upstream} @ ${ref}"
git init -q "${src_dir}"
git -C "${src_dir}" remote add origin "${upstream}"
git -C "${src_dir}" fetch -q --depth 1 origin "${ref}"
git -C "${src_dir}" checkout -q --detach FETCH_HEAD

if [ -f "${src_dir}/.gitmodules" ]; then
	git -C "${src_dir}" submodule update --init --recursive --depth 1
fi

shopt -s nullglob
patches=("${project_dir}"/patches/*.patch)
if [ "${#patches[@]}" -gt 0 ]; then
	for patch in "${patches[@]}"; do
		echo "==> ${name}: applying patch ${patch#"${repo_root}/"}"
		git -C "${src_dir}" apply --verbose "${patch}"
	done
else
	echo "==> ${name}: no patches"
fi

echo "==> ${name}: building assets on host"
cd "${src_dir}"
npm ci
npm run assets

echo "==> ${name}: cross-compiling linux/arm/v7 binary"
mkdir -p "${rootfs_dir}/usr/bin"
CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=7 \
	go build -trimpath \
	-ldflags "-s -w -extldflags '-static' -X github.com/TecharoHQ/anubis.Version=${version}" \
	-o "${rootfs_dir}/usr/bin/anubis" ./cmd/anubis

ls -lh "${rootfs_dir}/usr/bin/anubis"
