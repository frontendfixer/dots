# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

"""Exercise recovery in temporary homes and simulate failed system utilities."""
from pathlib import Path
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def run(*cmd, success=True, stdin="", **kwargs):
    result = subprocess.run(cmd, input=stdin, text=True, capture_output=True, **kwargs)
    assert (result.returncode == 0) == success, (cmd, result.stdout, result.stderr)
    return result.stdout


with tempfile.TemporaryDirectory() as work:
    base = Path(work)
    home = base / "temporary user"
    home.mkdir()
    os.environ["HOME"] = str(home)
    os.chdir(ROOT)
    state = home / ".local/state/dots"
    bashrc = home / ".bashrc"
    bashrc.write_text("old\n")
    bashrc.chmod(0o600)
    run("./restore.sh", "--omarchy", "--shell", "--apply")
    before, = state.glob("before-*")
    undo = ("./restore.sh", "--from", before, "--undo")
    alias = home / ".aliases"
    original = alias.read_bytes()
    alias.write_text("new local edits")
    run(*undo, "--apply", success=False)
    assert bashrc.read_text() != "old\n" and alias.read_text() == "new local edits"
    alias.write_bytes(original)
    run(*undo)
    assert alias.exists()
    run(*undo, "--apply")
    assert not alias.exists() and bashrc.read_text() == "old\n"
    assert bashrc.stat().st_mode & 0o777 == 0o600
    link = home / ".local/state/omarchy/current/background"
    target = link.parent / "theme/backgrounds/photo"
    target.parent.mkdir(parents=True)
    target.write_text("image")
    link.symlink_to(target)
    run("./backup.sh", "--omarchy")
    saved, = state.glob("snapshot-*")
    verify = ("./status.sh", "--from", saved, "--verify-only")
    run(*verify)
    second = base / "restored"
    restore = ("./restore.sh", "--from", saved, "--apply")
    run(saved / "recovery/restore.sh", "--from", saved, "--apply",
        env=dict(os.environ, HOME=str(second)), cwd=base)
    run(saved / "recovery/status.sh", "--from", saved, "--verify-only", cwd=base)
    assert (second / link.relative_to(home)).resolve() == second / target.relative_to(home)
    assert "0 of" in run("./status.sh", "--from", saved, env=dict(os.environ, HOME=str(second)))
    bashrc.write_text("keep me")
    (saved / "home/.bashrc").write_text("corrupted")
    run(*verify, success=False)
    run(*restore, success=False)
    assert bashrc.read_text() == "keep me"
    (saved / "home/.bashrc").unlink()
    run(*verify, success=False)
    (saved / "COMPLETE").unlink()
    run(*verify, success=False)

    # Keep all simulated writes inside the fixture. Use no real sudo or mounts.
    for subdir in ("etc", "mnt", "bin", "run/lock", "var/backups"):
        (base / subdir).mkdir(parents=True)
    env = dict(os.environ, PATH=f"{base}/bin:/usr/bin:/bin")

    def stub(name, body):
        path = base / "bin" / name
        path.write_text("#!/bin/sh\n" + body + "\n")
        path.chmod(0o700)

    def fixture(name):
        script = (ROOT / "scripts" / name).read_text()
        for prefix in ("/etc/", "/mnt", "/run/lock/", "/var/backups"):
            script = script.replace(prefix, str(base) + prefix)
        script = script.replace("(( EUID == 0 ))", "true").replace("-b $device", "-n $device")
        return ("bash", "-c", script)

    stub("sudo", 'test "$1" = snapper || exit 1; echo 123')
    run("./backup.sh", "--omarchy", "--root-snapshot", env=env)
    receipt, = state.glob("snapshot-*/snapper-root.txt")
    assert receipt.read_text().strip() == "123"
    run("./status.sh", "--system", "--from", receipt.parent)
    (receipt.parent / "system/etc/hosts").write_text("damaged")
    run("./status.sh", "--verify-only", "--from", receipt.parent, success=False)
    stub("sudo", 'exec "$@"')
    stub("systemctl", "exit 1")
    dns = base / "etc/systemd/resolved.conf.d/90-dots-nextdns.conf"
    dns.parent.mkdir(parents=True)
    for shortcut, expected in (
        ("adguard", "94.140.14.14#dns.adguard-dns.com"),
        ("adguard-family", "94.140.14.15#family.adguard-dns.com"),
        ("adguard-unfiltered", "94.140.14.140#unfiltered.adguard-dns.com"),
        ("https://dns.adguard-dns.com/dns-query", "94.140.14.14#dns.adguard-dns.com"),
        ("adguard:abcdef", "94.140.14.49#abcdef.d.adguard-dns.com"),
        ("tls://Dev12.d.adguard-dns.com", "94.140.14.49#Dev12.d.adguard-dns.com"),
        ("https://d.adguard-dns.com/dns-query/Dev12", "94.140.14.49#Dev12.d.adguard-dns.com"),
        ("abcdef", "45.90.28.0#abcdef.dns.nextdns.io"),
    ):
        output = run(*fixture("dns.sh"), "--", "--dry-run", env=env, stdin=shortcut)
        assert expected in output and "DNSOverTLS=yes" in output and "90-dots-dns.conf" in output
        if shortcut != "abcdef":
            assert "FallbackDNS=\n" in output and "Domains=~." in output
    dns.write_text("old DNS")
    run(*fixture("dns.sh"), env=env, stdin="abcdef\ny\n", success=False)
    assert dns.read_text() == "old DNS"
    assert next(base.glob("var/backups/dots-dns-*/previous")).read_text() == "old DNS"
    stub("systemctl", "exit 0")
    stub("resolvectl", "exit 0")
    block = "[Resolve]\r\nDNS=1.1.1.1#cloudflare-dns.com\r\nDNS=[2606:4700:4700::1111]:853\n"
    block += "FallbackDNS=\nDomains=~.\nDNSOverTLS=yes\n"
    preview = run(*fixture("dns.sh"), "--", "--dry-run", env=env, stdin=block)
    assert "DNS=\nDNS=1.1.1.1" in preview and dns.read_text() == "old DNS"
    for invalid in ("tls://dns.adguard-dns.com.fake", "adguard:", "DNS=999.1.1.1", "DNS=127.0.0.53", block + "ExecStart=bad", "DNS="):
        run(*fixture("dns.sh"), "--", "--apply", env=env, stdin=invalid, success=False)
        assert dns.read_text() == "old DNS"
    run(*fixture("dns.sh"), env=env, stdin=block + "END\ny\n")
    menu = (*fixture("dns.sh"), "--", "--interactive")
    output = run(*menu, env=env, stdin="9\n7\n1\nb\n4\nabcdef\nb\n5\nbad\n5\nabcdef\nn\n")
    assert "94.140.14.14" in output and "abcdef.d.adguard-dns.com" in output
    assert "abcdef.dns.nextdns.io" in output and "No changes made" in output
    assert dns.read_text() in preview
    run(*menu, env=env, stdin="6\nDNS=invalid\nEND\n2\ny\n")
    assert "family.adguard-dns.com" in dns.read_text()
    run(*menu, env=env, stdin="6\n" + block + "END\ny\n")
    installed = dns.read_text()
    assert installed in preview and "Domains=~." in installed
    stub("resolvectl", "exit 1")
    run(*fixture("dns.sh"), "--", "--apply", env=env, stdin="abcdef\n", success=False)
    assert dns.read_text() == installed
    nm = base / "etc/NetworkManager/conf.d/20-omarchy-dns.conf"
    nm.parent.mkdir(parents=True)
    original = "[global-dns-domain-*]\nservers=1.1.1.1\n"
    nm.write_text(original)
    stub("nmcli", "exit 0")
    run(*menu, env=env, stdin="4\nTest123\ny\n", success=False)
    assert nm.read_text() == original and dns.read_text() == installed
    stub("resolvectl", "exit 0")
    run(*menu, env=env, stdin="4\nTest123\ny\n")
    assert "servers=94.140.14.49,2a10:50c0::ded:ff" in nm.read_text()
    assert "Test123" in dns.read_text() and "Test123" not in nm.read_text()
    nm.write_text(original)
    run(*menu, env=env, stdin="4\nTest123\ny\n")
    assert "94.140.14.49" in nm.read_text()
    disk = 'echo \'{"blockdevices":[{"name":"/dev/mock","type":"part","uuid":"abcd-1234","fstype":"ext4","size":"1G","mountpoints":[null]}]}\''
    stub("lsblk", disk)
    stub("mount", "exit 1")
    stub("findmnt", '[ "$1" = --verify ]')
    fstab = base / "etc/fstab"
    fstab.write_text("# original\n")
    run(*fixture("mount-drive.sh"), env=env, stdin="1\ntest\ny\n", success=False)
    assert not (base / "mnt/test").exists()
    assert fstab.read_text() == "# original\n"
    assert next(base.glob("var/backups/dots-fstab-*/fstab")).read_text() == "# original\n"
    stub("lsblk", disk.replace("ext4", "ntfs"))
    stub("systemctl", 'test "$1" = daemon-reload')
    stub("modprobe", "exit 1")
    stub("mount", f'''test "$1" = --fstab && grep -q " ntfs3 " "$2" &&
        grep -qx "# original" "{fstab}"''')
    drivers = base / "filesystems"
    drivers.write_text("nodev tmpfs\n")
    def mount_fixture():
        shell, flag, script = fixture("mount-drive.sh")
        return shell, flag, script.replace("/proc/filesystems", str(drivers)).replace(
            "mount.ntfs-3g", str(base / "bin/mount.ntfs-3g"))
    run(*mount_fixture(), env=env, stdin="1\ntest\ny\n", success=False)
    assert len(list(base.glob("var/backups/dots-fstab-*"))) == 1
    drivers.write_text("\tntfs3\n")
    run(*mount_fixture(), env=env, stdin="1\ntest\ny\n")
    assert " ntfs3 " in fstab.read_text()
print("Recovery, corruption and simulated rollback checks passed")
