#!/usr/bin/env bats
# lib/nvidia.sh: the driver plan, applying it (stand-ins only) and the status

load helpers

setup() {
    lyne_setup
    SYS="$BATS_TEST_TMPDIR/sys"
    ETC="$BATS_TEST_TMPDIR/etc"
    export LYNE_SYSFS="$SYS" LYNE_PCI_IDS="$FIXTURES/pci.ids"
    export LYNE_NV_KERNEL="6.12.9-kali-amd64"
    # The apt sources this test owns: a deb line and a deb822 file
    mkdir -p "$ETC/sources.list.d"
    export LYNE_APT_SOURCES_LIST="$ETC/sources.list" LYNE_APT_SOURCES_DIR="$ETC/sources.list.d"
    printf 'deb http://deb.debian.org/debian trixie main\n' >"$LYNE_APT_SOURCES_LIST"
    # nvidia-driver is in non-free: apt has it unless a test says otherwise
    echo nvidia-driver >>"$FAKE_AVAILABLE"
}

laptop() {
    fx_gpu "$SYS" 0000:01:00.0 "10de:${1:-1f9d}" driver=nvidia card=card0
    fx_gpu "$SYS" 0000:00:02.0 8086:3e9b driver="${2-i915}" card=card1 outputs="eDP-1:connected"
}

desktop() { fx_gpu "$SYS" 0000:01:00.0 "10de:$1" driver=nouveau card=card0; }

# in the sources: contrib and non-free, as the packages need
sources_full() { printf 'deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware\n' >"$LYNE_APT_SOURCES_LIST"; }

# nv CODE [ARG]: detect, plan, then CODE
nv() { in_lyne gpus nvidia -- "gpu_detect; nvidia_plan ${2:-}; $1"; }

plan='echo "action=$NV_ACTION family=$NV_FAMILY current=$NV_CURRENT pkg=$NV_DRIVER_PKG"; echo "remove=${NV_REMOVE[*]}"; echo "repo=${NV_REPO[*]}"; echo "hybrid=$GPU_HYBRID"'

@test "no NVIDIA GPU: nothing to do" {
    fx_gpu "$SYS" 0000:00:02.0 8086:3e9b
    run nv "$plan; nvidia_plan_lines"
    assert_line --partial "action=none"
    assert_line "No NVIDIA GPU."
}

@test "Turing laptop, nothing installed: nvidia-driver, the kernel's headers, VA-API and prime" {
    laptop
    run nv "$plan"
    assert_success
    assert_line "action=install family=open current= pkg=nvidia-driver"
    assert_line "remove="
    assert_line "repo=linux-headers-6.12.9-kali-amd64 nvidia-driver nvidia-vaapi-driver libnvidia-egl-wayland1 nvidia-prime"
    assert_line "hybrid=1"
    run nv 'nvidia_plan_lines'
    assert_line "Install: linux-headers-6.12.9-kali-amd64 nvidia-driver nvidia-vaapi-driver libnvidia-egl-wayland1 nvidia-prime"
    # No initramfs drop-in and no modprobe file: Debian's own do it
    assert_equal "$(cd "$ETC" && find . -mindepth 1 -maxdepth 1 | sort)" "$(printf './sources.list\n./sources.list.d')"
}

@test "Maxwell to Volta take the same package: Debian's 550 covers them" {
    desktop 1c03
    run nv "$plan"
    assert_line --partial "action=install family=580xx current= pkg=nvidia-driver"
}

@test "a release without nvidia-driver: the legacy branch, else nouveau" {
    desktop 1c03
    : >"$FAKE_AVAILABLE"
    run nv "$plan; nvidia_plan_lines"
    assert_line --partial "action=unsupported"
    assert_line "GeForce GTX 1060 6GB (pascal): needs the nvidia-driver package (Maxwell to Volta, non-free)."
    # Debian's nvidia-legacy-580xx when the release carries it
    echo nvidia-legacy-580xx-driver >>"$FAKE_AVAILABLE"
    run nv "$plan"
    assert_line --partial "action=install family=580xx current= pkg=nvidia-legacy-580xx-driver"
}

@test "Kepler: a legacy 470xx branch where there is one" {
    desktop 1004
    run nv "$plan; nvidia_plan_lines"
    assert_line --partial "action=unsupported family=470xx"
    assert_line --partial "too old for Wayland"
    echo nvidia-legacy-470xx-driver >>"$FAKE_AVAILABLE"
    run nv "$plan"
    assert_line --partial "action=install family=470xx current= pkg=nvidia-legacy-470xx-driver"
}

@test "integrated GPU: detected, but nothing to write for it (no initramfs drop-in)" {
    laptop 1f9d xe
    run nv 'echo "igpu=$GPU_INTERNAL driver=${GPU_DRIVER[GPU_INTERNAL]}"'
    # Sorted integrated first: the Intel GPU is 0, the NVIDIA one 1
    assert_output "igpu=0 driver=xe"
}

@test "everything set up: nothing to change" {
    laptop
    sources_full
    pkgs "linux-headers-6.12.9-kali-amd64" nvidia-driver nvidia-vaapi-driver libnvidia-egl-wayland1 nvidia-prime
    run nv "$plan; nvidia_plan_lines; nvidia_plan_lines_changes || echo no-changes"
    assert_line "action=ok family=open current=nvidia-driver pkg=nvidia-driver"
    assert_line "Nothing to change: nvidia-driver is set up."
    assert_line no-changes
}

@test "apply: contrib and non-free enabled, the missing packages installed, reboot" {
    laptop
    pkgs "linux-headers-6.12.9-kali-amd64"
    run nv 'nvidia_apply'
    assert_success
    assert_output --partial "Reboot to load it"
    # The sed ran on the sources file (the sudo stand-in allows the temp dir)
    grep -q contrib "$LYNE_APT_SOURCES_LIST"
    grep -q non-free "$LYNE_APT_SOURCES_LIST"
    run grep -E '^(apt-get|sudo env DEBIAN_FRONTEND=noninteractive apt-get)' "$STUB_LOG"
    assert_line "apt-get update"
    assert_line "apt-get install -y nvidia-driver nvidia-vaapi-driver libnvidia-egl-wayland1 nvidia-prime"
}

@test "apply: an installed legacy branch is removed first" {
    laptop
    sources_full
    pkgs "linux-headers-6.12.9-kali-amd64" nvidia-legacy-390xx-driver
    # The legacy package counts as the current driver (NV_CURRENT_PKGS misses it)
    run nv "$plan"
    assert_line "action=replace family=open current=nvidia-legacy-390xx-driver pkg=nvidia-driver"
    assert_line "remove=nvidia-legacy-390xx-driver"
    run nv 'nvidia_apply'
    assert_success
    run grep -E 'apt-get (remove|install)' "$STUB_LOG"
    assert_line "apt-get remove -y nvidia-legacy-390xx-driver"
    assert_line "apt-get install -y nvidia-driver nvidia-vaapi-driver libnvidia-egl-wayland1 nvidia-prime"
}

@test "apply: without nvidia-driver in apt nothing is installed" {
    desktop 1c03
    sources_full
    : >"$FAKE_AVAILABLE"
    run nv 'nvidia_apply'
    assert_success
    assert_output --partial "needs the nvidia-driver package"
    refute grep -q 'apt-get install' "$STUB_LOG"
}

@test "status: notes on what's off" {
    laptop
    run nv 'nvidia_status'
    assert_success
    assert_line --partial "Driver     none (nouveau)"
    assert_line "  ! linux-headers-6.12.9-kali-amd64 is missing: DKMS can't build the driver for this kernel"
    assert_line "  ! contrib/non-free aren't enabled in the apt sources: the driver can't install"
    assert_line "  ! The driver isn't installed: lyne nvidia install"
}

@test "status: a set up driver says so, no notes" {
    laptop
    sources_full
    pkgs "linux-headers-6.12.9-kali-amd64" nvidia-driver=595.45.04-1 nvidia-vaapi-driver libnvidia-egl-wayland1 nvidia-prime
    export LYNE_NV_LOADED_VERSION=595.45.04
    run nv 'nvidia_status'
    assert_success
    assert_line "  Driver     nvidia-driver 595.45.04-1, loaded 595.45.04"
    refute_output --partial "!"
}

@test "status: a newer driver installed than the one loaded asks for a reboot" {
    laptop
    sources_full
    pkgs "linux-headers-6.12.9-kali-amd64" nvidia-driver=595.45.04-1 nvidia-vaapi-driver libnvidia-egl-wayland1 nvidia-prime
    export LYNE_NV_LOADED_VERSION=550.163.01
    run nv 'nvidia_status'
    assert_line "  ! Driver 595.45.04 is installed but 550.163.01 is loaded: reboot"
}

@test "status: no NVIDIA GPU at all" {
    fx_gpu "$SYS" 0000:02:00.0 1002:73ff driver=amdgpu card=card0
    run nv 'nvidia_status'
    assert_line "NVIDIA"
    assert_line "  No NVIDIA GPU found."
}

@test "sources: deb822 .sources get the components too" {
    laptop
    export LYNE_APT_SOURCES_LIST="$ETC/empty.list"
    printf 'Types: deb\nURIs: http://deb.debian.org/debian\nSuites: trixie\nComponents: main\n' >"$LYNE_APT_SOURCES_DIR/debian.sources"
    run nv 'nvidia_sources_enable'
    assert_success
    grep -q 'Components: main contrib non-free' "$LYNE_APT_SOURCES_DIR/debian.sources"
}
