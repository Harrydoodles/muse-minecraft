#!/usr/bin/env bash
# muse-minecraft installer — Codespaces / Ubuntu
# Installs Java 8 + 21, Xvfb, xdotool, ffmpeg, PolyMC 8.1,
# and creates a Minecraft 1.8.9 low-graphics instance (offline: musethebot).
set -euo pipefail

cd "$(dirname "$0")"
POLYMC_VERSION="8.1"
POLYMC_URL="https://github.com/PolyMC/PolyMC/releases/download/${POLYMC_VERSION}/PolyMC-Linux-x86_64-${POLYMC_VERSION}.AppImage"
POLYMC_DIR="$PWD/polymc"
POLYMC_APPIMAGE="$POLYMC_DIR/PolyMC-Linux-x86_64-${POLYMC_VERSION}.AppImage"
POLYMC_DATA="${POLYMC_DATA:-$HOME/.local/share/PolyMC}"
INSTANCE_DIR="$POLYMC_DATA/instances/1.8.9"
USERNAME="${MC_USERNAME:-musethebot}"

SUDO=""
if [ "$(id -u)" -ne 0 ]; then SUDO="sudo"; fi

echo "==> Installing system packages (Java 8/21, Xvfb, xdotool, ffmpeg...)"
export DEBIAN_FRONTEND=noninteractive
$SUDO apt-get update -y
# Java 8 is needed for Minecraft 1.8.9; Java 21 for newer versions/tooling.
# Some Ubuntu releases name it differently, so try a few, don't fail the lot.
$SUDO apt-get install -y --no-install-recommends \
  xvfb xdotool wmctrl ffmpeg curl wget unzip ca-certificates \
  libfuse2t64 libgl1-mesa-dri mesa-utils python3 || \
$SUDO apt-get install -y --no-install-recommends \
  xvfb xdotool wmctrl ffmpeg curl wget unzip ca-certificates \
  libfuse2 libgl1-mesa-dri mesa-utils python3
$SUDO apt-get install -y --no-install-recommends openjdk-21-jre-headless || true
if ! $SUDO apt-get install -y --no-install-recommends openjdk-8-jre-headless; then
  echo "==> openjdk-8 not in apt, downloading Temurin JRE 8 instead"
  mkdir -p "$HOME/.local/jre8"
  curl -fsSL "https://api.adoptium.net/v3/binary/latest/8/ga/linux/x64/jre/hotspot/normal/eclipse" \
    -o /tmp/jre8.tar.gz
  tar -xzf /tmp/jre8.tar.gz -C "$HOME/.local/jre8" --strip-components=1
fi

# Find a Java 8 binary
JAVA8=""
for c in /usr/lib/jvm/java-8-openjdk-*/bin/java "$HOME/.local/jre8/bin/java"; do
  if [ -x "$c" ]; then JAVA8="$c"; break; fi
done
echo "==> Java 8: ${JAVA8:-not found (PolyMC will prompt)}"
java -version 2>&1 | head -1 || true
[ -n "$JAVA8" ] && "$JAVA8" -version 2>&1 | head -1 || true

echo "==> Downloading PolyMC ${POLYMC_VERSION} AppImage (official GitHub release)"
mkdir -p "$POLYMC_DIR"
if [ ! -f "$POLYMC_APPIMAGE" ]; then
  curl -fL "$POLYMC_URL" -o "$POLYMC_APPIMAGE"
fi
chmod +x "$POLYMC_APPIMAGE"

echo "==> Creating PolyMC instance: Minecraft 1.8.9 (low graphics)"
mkdir -p "$INSTANCE_DIR/.minecraft"

cat > "$INSTANCE_DIR/mmc-pack.json" << 'JSON'
{
    "components": [
        {
            "cachedName": "LWJGL 2",
            "cachedVersion": "2.9.4-nightly-20150209",
            "cachedVolatile": true,
            "dependencyOnly": true,
            "uid": "org.lwjgl",
            "version": "2.9.4-nightly-20150209"
        },
        {
            "cachedName": "Minecraft",
            "cachedRequires": [
                { "suggests": "2.9.4-nightly-20150209", "uid": "org.lwjgl" }
            ],
            "cachedVersion": "1.8.9",
            "important": true,
            "uid": "net.minecraft",
            "version": "1.8.9"
        }
    ],
    "formatVersion": 1
}
JSON

cat > "$INSTANCE_DIR/instance.cfg" << CFG
InstanceType=OneSix
JavaArchitecture=64
JavaPath=${JAVA8}
OverrideJavaLocation=true
OverrideMemory=true
MaxMemAlloc=1024
MinMemAlloc=512
PermGen=128
OverrideWindow=true
MinecraftWinWidth=1280
MinecraftWinHeight=720
iconKey=default
name=1.8.9
notes=Low graphics: render distance 4, Fast, clouds off, minimal particles
CFG

# Low-graphics options for 1.8.9 (software rendering friendly)
cat > "$INSTANCE_DIR/.minecraft/options.txt" << 'OPTS'
version:1343
invertYMouse:false
mouseSensitivity:0.5
fov:0.0
gamma:1.0
renderDistance:4
guiScale:0
particles:2
bobView:true
maxFps:60
fboEnable:true
difficulty:1
fancyGraphics:false
ao:0
clouds:false
resourcePacks:[]
lang:en_US
chatVisibility:0
snooperEnabled:false
fullscreen:false
enableVsync:false
useVbo:true
pauseOnLostFocus:false
mipmapLevels:0
entityShadows:false
OPTS

echo "==> Creating offline account: ${USERNAME} (no password, no Microsoft login)"
mkdir -p "$POLYMC_DATA"
if [ ! -f "$POLYMC_DATA/accounts.json" ]; then
  USERNAME="$USERNAME" python3 - << 'PY'
import hashlib, json, os, pathlib, time, uuid
name = os.environ["USERNAME"]
# Offline-mode UUID, same algorithm Minecraft uses: MD5("OfflinePlayer:<name>") as v3
h = bytearray(hashlib.md5(f"OfflinePlayer:{name}".encode()).digest())
h[6] = (h[6] & 0x0f) | 0x30
h[8] = (h[8] & 0x3f) | 0x80
uid = str(uuid.UUID(bytes=bytes(h)))
data = {
    "accounts": [{
        "active": True,
        "entitlement": {"canPlayMinecraft": True, "ownsMinecraft": True},
        "profile": {"capes": [], "id": uid.replace("-", ""), "name": name,
                    "skin": {"id": "", "url": "", "variant": ""}},
        "type": "Offline",
        "ygg": {"extra": {"clientToken": str(uuid.uuid4()), "userName": name},
                "iat": int(time.time()), "token": "0"},
    }],
    "formatVersion": 3,
}
path = pathlib.Path.home() / ".local/share/PolyMC/accounts.json"
path.parent.mkdir(parents=True, exist_ok=True)
path.write_text(json.dumps(data, indent=2))
print(f"offline account {name} ({uid})")
PY
else
  echo "    accounts.json already exists, leaving it alone"
fi

# Minimal PolyMC config so first launch doesn't block on setup wizards
if [ ! -f "$POLYMC_DATA/polymc.cfg" ]; then
  cat > "$POLYMC_DATA/polymc.cfg" << CFG
[General]
ApplicationTheme=system
IconTheme=pe_colored
Language=en_GB
MaxMemAlloc=1024
MinMemAlloc=512
JavaPath=${JAVA8}
CFG
fi

echo
echo "✅ Installed. Now play + record with:"
echo "   bash play.sh"
