#!/usr/bin/env bash
set -euo pipefail

MODE="apply"
if [ "${1:-}" = "--revert" ]; then
    MODE="revert"
    shift
fi

if [ "$#" -ne 1 ]; then
    echo "Usage:"
    echo "  $0 <path-to-grapheneos-17-source-root>          # clone trees & apply patches"
    echo "  $0 --revert <path-to-grapheneos-17-source-root> # revert patches before 'repo sync'"
    exit 1
fi

GOS_ROOT="$(cd "$1" && pwd)"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

REPOS=(
    "build/make"
    "frameworks/av"
    "frameworks/base"
    "frameworks/native"
    "packages/apps/Settings"
    "packages/modules/Bluetooth"
    "packages/modules/Connectivity"
    "packages/modules/Wifi"
    "system/bpf"
    "system/core"
    "system/memory/libion"
    "system/netd"
    "system/sepolicy"
    "system/zygote"
)

OPTIONAL_REPOS=(
    "vendor/qcom/opensource/healthd-ext"
)

if [ "${MODE}" = "revert" ]; then
    echo "=== Reverting GrapheneOS 17 patches in ${GOS_ROOT} ==="
    FAILED=()
    for repo in "${REPOS[@]}" "${OPTIONAL_REPOS[@]}"; do
        patch_file="${REPO_DIR}/patches/${repo//\//_}.patch"
        target_dir="${GOS_ROOT}/${repo}"
        if [ ! -f "${patch_file}" ] || [ ! -d "${target_dir}" ]; then
            continue
        fi
        if [ -d "${target_dir}/.git" ]; then
            if git -C "${target_dir}" apply --reverse --check "${patch_file}" 2>/dev/null; then
                echo "Reverting ${patch_file##*/} <- ${repo}"
                git -C "${target_dir}" apply --reverse "${patch_file}"
            elif git -C "${target_dir}" apply --check "${patch_file}" 2>/dev/null; then
                echo "  ${repo}: already clean, skipping."
            else
                echo "  WARNING: ${repo} has modified/partial changes; run 'git -C ${target_dir} status' to inspect."
                FAILED+=("${repo}")
            fi
        else
            if patch -d "${target_dir}" -p1 -R --dry-run -s < "${patch_file}" 2>/dev/null; then
                echo "Reverting ${patch_file##*/} <- ${repo}"
                patch -d "${target_dir}" -p1 -R -s < "${patch_file}"
            else
                echo "  ${repo}: already clean or modified, skipping."
            fi
        fi
    done
    for repo in "${OPTIONAL_REPOS[@]}"; do
    patch_file="${REPO_DIR}/patches/${repo//\//_}.patch"
    target_dir="${GOS_ROOT}/${repo}"
    if [ ! -f "${patch_file}" ] || [ ! -d "${target_dir}" ]; then
        continue
    fi
    echo "Applying ${patch_file##*/} -> ${repo}"
    if [ -d "${target_dir}/.git" ]; then
        if git -C "${target_dir}" apply --check "${patch_file}" 2>/dev/null; then
            git -C "${target_dir}" apply "${patch_file}"
        elif git -C "${target_dir}" apply --reverse --check "${patch_file}" 2>/dev/null; then
            echo "  Already applied, skipping."
        else
            echo "  CONFLICT in ${repo}!"
            FAILED+=("${repo}")
        fi
    else
        if patch -d "${target_dir}" -p1 --dry-run -s < "${patch_file}" 2>/dev/null; then
            patch -d "${target_dir}" -p1 -s < "${patch_file}"
        elif patch -d "${target_dir}" -p1 -R --dry-run -s < "${patch_file}" 2>/dev/null; then
            echo "  Already applied, skipping."
        else
            echo "  CONFLICT in ${repo}!"
            FAILED+=("${repo}")
        fi
    fi
done

if [ "${#FAILED[@]}" -gt 0 ]; then
        echo "=== Revert finished with warnings in: ${FAILED[*]} ==="
        exit 1
    fi
    echo "=== All patches reverted cleanly. You can now run 'repo sync'. ==="
    exit 0
fi

echo "=== Cloning device and hardware trees into ${GOS_ROOT} ==="
mkdir -p "${GOS_ROOT}/device/xiaomi" "${GOS_ROOT}/hardware"

clone_or_update() {
    local url="$1"
    local branch="$2"
    local dest="$3"
    if [ -d "${dest}/.git" ]; then
        echo "Updating ${dest} (${branch})..."
        git -C "${dest}" fetch origin "${branch}"
        git -C "${dest}" checkout -B "${branch}" "origin/${branch}"
    else
        rm -rf "${dest}"
        echo "Cloning ${url} (${branch}) -> ${dest}..."
        git clone --depth=1 -b "${branch}" "${url}" "${dest}"
    fi
}

clone_or_update "https://github.com/Kaan-M/android_device_xiaomi_gemini.git" \
    "grapheneos-17" "${GOS_ROOT}/device/xiaomi/gemini"

clone_or_update "https://github.com/Kaan-M/android_device_xiaomi_msm8996-common.git" \
    "grapheneos-17" "${GOS_ROOT}/device/xiaomi/msm8996-common"

clone_or_update "https://github.com/LineageOS/android_hardware_xiaomi.git" \
    "lineage-23.2" "${GOS_ROOT}/hardware/xiaomi"

# Mi 5 has no eSIM hardware; remove unused LineageOS eSIM/Euicc packages
rm -rf "${GOS_ROOT}/hardware/xiaomi/packages/EsimSwitcher" \
       "${GOS_ROOT}/hardware/xiaomi/packages/Euicc"

echo "=== Applying GrapheneOS 17 patches ==="
FAILED=()
for repo in "${REPOS[@]}"; do
    patch_file="${REPO_DIR}/patches/${repo//\//_}.patch"
    target_dir="${GOS_ROOT}/${repo}"
    if [ ! -f "${patch_file}" ]; then
        echo "WARNING: Missing ${patch_file}, skipping."
        continue
    fi
    if [ ! -d "${target_dir}" ]; then
        echo "ERROR: Target directory ${target_dir} does not exist!"
        FAILED+=("${repo}")
        continue
    fi
    echo "Applying ${patch_file##*/} -> ${repo}"
    if git -C "${target_dir}" apply --check "${patch_file}" 2>/dev/null; then
        git -C "${target_dir}" apply "${patch_file}"
    elif git -C "${target_dir}" apply --reverse --check "${patch_file}" 2>/dev/null; then
        echo "  Already applied, skipping."
    else
        echo "  Direct apply failed (upstream may have moved), trying 3-way merge..."
        if git -C "${target_dir}" apply --3way "${patch_file}"; then
            echo "  Applied cleanly via 3-way merge."
        else
            echo "  CONFLICT in ${repo}!"
            FAILED+=("${repo}")
        fi
    fi
done

for repo in "${OPTIONAL_REPOS[@]}"; do
    patch_file="${REPO_DIR}/patches/${repo//\//_}.patch"
    target_dir="${GOS_ROOT}/${repo}"
    if [ ! -f "${patch_file}" ] || [ ! -d "${target_dir}" ]; then
        continue
    fi
    echo "Applying ${patch_file##*/} -> ${repo}"
    if [ -d "${target_dir}/.git" ]; then
        if git -C "${target_dir}" apply --check "${patch_file}" 2>/dev/null; then
            git -C "${target_dir}" apply "${patch_file}"
        elif git -C "${target_dir}" apply --reverse --check "${patch_file}" 2>/dev/null; then
            echo "  Already applied, skipping."
        else
            echo "  CONFLICT in ${repo}!"
            FAILED+=("${repo}")
        fi
    else
        if patch -d "${target_dir}" -p1 --dry-run -s < "${patch_file}" 2>/dev/null; then
            patch -d "${target_dir}" -p1 -s < "${patch_file}"
        elif patch -d "${target_dir}" -p1 -R --dry-run -s < "${patch_file}" 2>/dev/null; then
            echo "  Already applied, skipping."
        else
            echo "  CONFLICT in ${repo}!"
            FAILED+=("${repo}")
        fi
    fi
done

if [ "${#FAILED[@]}" -gt 0 ]; then
    echo ""
    echo "=== Finished with conflicts in ${#FAILED[@]} repo(s): ==="
    for r in "${FAILED[@]}"; do
        echo "  - ${GOS_ROOT}/${r}"
    done
    echo "Resolve conflicts with 'git status' / 'git diff' in the listed repo(s),"
    echo "or sync GrapheneOS 17 to the tested base (CP2A.260605.016, manifest f750108)."
    exit 1
fi

echo "=== Done! Place proprietary vendor/xiaomi/{gemini,msm8996-common} blobs and build: ==="
echo "  cd ${GOS_ROOT}"
echo "  source build/envsetup.sh"
echo "  lunch gemini-cur-userdebug"
echo "  m otapackage"
