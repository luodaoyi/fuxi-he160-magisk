#!/system/bin/sh
set -eu

mod=${0%/*}
umask 077
exec > "$mod/boot.log" 2>&1
trap 'status=$?; echo "Exit status: $status"' EXIT

config=/odm/etc/ueventd.rc
stage=/dev/fuxi-ueventd
version=$(getprop ro.lineage.version)
echo "Boot $(cat /proc/sys/kernel/random/boot_id), $version"
if [ "$version" != 24.0-20261123-NIGHTLY-fuxi ]; then
    echo "Disabled on an untested LineageOS build."
    exit 0
fi

# Install the handler before Android enables the saved Wi-Fi network.
test "$(getprop ro.product.vendor.device)" = fuxi
test "$(getprop ro.cold_boot_done)" = true
test "$(getenforce)" = Enforcing
test "$(readlink /proc/self/ns/mnt)" = "$(readlink /proc/1/ns/mnt)"
echo "f24ff9dacd6df32f8a2cbac59e377113d0b17002351cfb9bd5f7989c5e9a59a4  $config" | sha256sum -c -
echo "97ca8f4e8c96376560d3bc82a897cece75c6430d4623d8f110a8fad2ece62823  $mod/selector" | sha256sum -c -

old_pid=$(pidof ueventd)
mkdir "$stage"
mount -t tmpfs -o mode=0755,nodev,suid,exec tmpfs "$stage"
cp "$mod/selector" "$stage/selector"
cat "$config" > "$stage/ueventd.rc"
printf '%s\n' 'external_firmware_handler /devices/platform/soc/b0000000.qcom,cnss-qca-converged/firmware/kiwi!bdwlan.elf system system /dev/fuxi-ueventd/selector' >> "$stage/ueventd.rc"
chmod 0755 "$stage/selector"
chmod 0644 "$stage/ueventd.rc"
magiskpolicy --live --apply "$mod/ueventd-test.te"
chcon u:object_r:vendor_file:s0 "$stage"
chcon u:object_r:fuxi_wifi_bdf_exec:s0 "$stage/selector"
chcon u:object_r:vendor_configs_file:s0 "$stage/ueventd.rc"
mount -o bind "$stage/ueventd.rc" "$config"

setprop ctl.restart ueventd
for attempt in 1 2 3 4 5 6 7 8 9 10; do
    sleep 1
    pid=$(pidof ueventd || true)
    if [ -n "$pid" ] && [ "$pid" != "$old_pid" ] && [ "$(getprop init.svc.ueventd)" = running ]; then
        break
    fi
done
if [ -z "$pid" ] || [ "$pid" = "$old_pid" ] || [ "$(getprop init.svc.ueventd)" != running ]; then
    echo 'Could not verify the ueventd restart.' >&2
    exit 1
fi
echo "ueventd restarted: $old_pid -> $pid"
