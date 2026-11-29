#!/system/bin/sh
set -eu

mod=${0%/*}
umask 077
exec > "$mod/boot.log" 2>&1
trap 'status=$?; echo "Exit status: $status"' EXIT

config=/odm/etc/ueventd.rc
stage=/dev/fuxi-ueventd
event=/devices/platform/soc/b0000000.qcom,cnss-qca-converged/firmware/kiwi!bdwlan.elf
echo "Boot $(cat /proc/sys/kernel/random/boot_id), $(getprop ro.lineage.version)"

# Install the handler before Android enables the saved Wi-Fi network.
test "$(getprop ro.product.vendor.device)" = fuxi
test "$(getprop ro.cold_boot_done)" = true
test "$(getenforce)" = Enforcing
test "$(readlink /proc/self/ns/mnt)" = "$(readlink /proc/1/ns/mnt)"

handler=$(awk -v event="$event" '$1 == "external_firmware_handler" && $2 == event { print }' \
    "$config" /vendor/etc/ueventd.rc)
if [ -n "$handler" ]; then
    echo 'A board-data handler is already configured.'
    exit 0
fi
echo "97ca8f4e8c96376560d3bc82a897cece75c6430d4623d8f110a8fad2ece62823  $mod/selector" | sha256sum -c -

old_pid=$(pidof ueventd)
mkdir "$stage"
mount -t tmpfs -o mode=0755,nodev,suid,exec tmpfs "$stage"
cp "$mod/selector" "$stage/selector"
cat "$config" > "$stage/ueventd.rc"
printf '\nexternal_firmware_handler %s system system %s/selector\n' "$event" "$stage" >> "$stage/ueventd.rc"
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
