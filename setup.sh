#!/bin/bash
# Sets up a hacking lab on Arch Linux and systems built on it, like Athena OS (BlackArch), on Intel, AMD or ARM64.
# There are two ways to run it:
#
#   bash setup.sh            Asks what you want, then shows the progress. The answers can also be options:
#
#   bash setup.sh --all      Every lab tool, without the AI agents.
#   bash setup.sh --with ai  Pick packs or single tools by name:
#
#     recon        subfinder, httpx, katana, hakoriginfinder, Nmap, subjack
#     web          Burp Suite, nuclei, sqlmap, ffuf, dirsearch, Juice Shop and the rest
#     code         git-dumper, TruffleHog, Semgrep, jadx-style API tools and the like
#     exploit      Metasploit, Sliver, linPEAS, lse, traitor, pspy
#     passwords    hashcat, John the Ripper, SecLists, Assetnote wordlists
#     networks     Wireshark, Impacket, NetExec, BloodHound, Responder, ligolo-ng, FreeRDP
#     cloud        CloudFox, Pacu, AzureHound
#     reversing    Ghidra, pwndbg, pwntools, jadx, Frida, MobSF, Objection
#     contracts    Foundry, Slither, heimdall-rs, DeFiHackLabs
#     ai           Pi, Claude Code and Codex
#     utilities    CyberChef, tmux, fzf, ripgrep, rlwrap, ExifTool
#     all          every lab tool, without AI
#
#   bash setup.sh --with pi,codex
#   bash setup.sh --with all,ai    every lab tool, and Pi, Claude Code and Codex
#   bash setup.sh --extra whatweb,amass
#
#   all is every lab tool. The AI agents are their own pack, ai, so all leaves them out.
#
#   --extra adds packages from the BlackArch repository that the lab doesn't install itself. The interactive
#   screen has a search box and BlackArch's areas (web, recon, exploitation...) for the same list, and the AI add-ons.
#
# The tools come from pacman: the Arch repositories and BlackArch, which Athena OS already has. On plain Arch the
# script adds BlackArch the way its makers say to. Tools that aren't packaged are installed the way their makers say.
#
# Also:
#   bash setup.sh --status        Show what worked and what failed.
#   bash setup.sh --user          Only the parts that don't need sudo.
#
# To update later, run: athena-lab upgrade. It works from any folder, so you don't have to keep this one.
# Logs: ~/.athena-lab/logs and /var/log/athena-lab
# Copyright 2026 Cody Zacharias. SPDX-License-Identifier: Apache-2.0

SELF=$(readlink -f "$0")
SYS=/var/log/athena-lab
PKG_DONE=/run/athena-lab-pkg-done
STATE=$HOME/.athena-lab
REPO=$STATE/repo           # our own copy of this repo, for the athena-lab command
LAB=$STATE/LAB.md          # what was installed
BIN=$HOME/.local/bin
TOOLS=$HOME/tools
LISTS=$HOME/wordlists
CACHE=$STATE/tmp/cache     # what the builds download. It's removed when they're done.
GH=https://github.com
REPO_URL=$GH/edubrunaldi/athenas-hacking-lab
PICKS=${LAB_PICKS-$(cat "$STATE/packs" 2>/dev/null)}                       # the lab tools that were picked
EXTRA=${LAB_EXTRA-$(cat "$STATE/extra" 2>/dev/null)}                       # BlackArch packages added by name

want() { case " $PICKS " in *" $1 "*) return 0 ;; esac; return 1; }
want_any() { local k; for k in "$@"; do want "$k" && return 0; done; return 1; }
want_go() { want_any katana hakoriginfinder interactsh surf jsluice snowpick vespasian hadrian; }
want_py() { want_any git-dumper reset-tolkien schemathesis slither frida hermes-dec gato-x aura-inspector manspider supplyshark ghidra-mcp; }

# The lab's tools, sorted by area. Area | key | Name | What it opens | Description | pacman package
#   The package is empty for the tools whose makers' own download is the right one, or that no repository has.
#   What it opens:  help CMD   a terminal with the tool's help
#                   run CMD    a terminal running the tool
#                   app CMD    a program with its own window
#                   open PATH  a folder, file or web page
#                   none       only a note for the user, like the Burp add-on
catalog() { cat <<'E'
Recon|subfinder|subfinder|help subfinder -h|Finds subdomains from public sources.|subfinder
Recon|httpx|httpx|help httpx -h|Checks which hosts are live and what they run.|httpx
Recon|katana|katana|help katana -h|Crawls a site to map its pages and endpoints.|
Recon|hakoriginfinder|hakoriginfinder|help hakoriginfinder -h|Finds the real server behind a WAF or proxy, from a list of IP addresses.|
Recon|nmap|Nmap|help nmap --help|Finds open ports and what's running on them.|nmap
Recon|subjack|subjack|help subjack -h|Finds subdomains that can be taken over.|subjack
Web|burp|Burp Suite|app burpsuite|Reads, changes and replays web requests. Learn this one first.|burpsuite
Web|dirsearch|dirsearch|help dirsearch -h|Finds hidden files and folders.|dirsearch
Web|ffuf|ffuf|help ffuf -h|Fuzzes parameters, virtual hosts and anything else in a request.|ffuf
Web|recollapse|REcollapse|help recollapse -h|Generates odd characters that slip past input filters and WAFs.|recollapse
Web|nuclei|nuclei|help nuclei -h|Scans for known bugs using community templates.|nuclei
Web|sqlmap|sqlmap|help sqlmap -h|Finds and exploits SQL injection.|sqlmap
Web|malicious-pdf|Malicious PDF|help malicious-pdf -h|Makes test PDFs for upload forms, PDF converters and viewers.|malicious-pdf
Web|interactsh|interactsh|help interactsh-client -h|Catches DNS and HTTP callbacks, for finding blind bugs like SSRF and XXE.|
Web|surf|surf|help surf -h|Filters a list of hosts down to the ones worth targeting through an SSRF.|
Web|ssrfmap|SSRFmap|help ssrfmap -h|Tests and exploits SSRF from a saved Burp request.|ssrfmap
Web|pphack|pphack|help pphack -h|Scans for client-side prototype pollution.|
Web|reset-tolkien|Reset Tolkien|help reset-tolkien -h|Finds password reset tokens that are based on the time.|
Web|phpggc|PHPGGC|help phpggc -h|Builds PHP deserialization payloads for common frameworks.|
Web|ysoserial|ysoserial|help ysoserial|Builds Java deserialization payloads for common libraries.|ysoserial
Web|wpscan|WPScan|help wpscan --help|Finds vulnerable WordPress plugins, themes and versions.|wpscan
Web|firepwn|firepwn|run firepwn|Checks what a Firebase project lets you read, write and delete.|
Web|juice-shop|Juice Shop|run juice-shop|A broken web store you run in your own lab.|
Code and APIs|git-dumper|git-dumper|help git-dumper -h|Downloads the source code from an exposed .git folder.|
Code and APIs|sourcemapper|Sourcemapper|help sourcemapper -h|Rebuilds a site's original JavaScript files from an exposed source map.|sourcemapper
Code and APIs|jsluice|jsluice|help jsluice --help|Pulls links, paths and secrets out of JavaScript files.|
Code and APIs|trufflehog|TruffleHog|help trufflehog --help|Finds leaked keys and passwords in code, and checks if they still work.|trufflehog
Code and APIs|titus|Titus|help titus --help|Finds leaked keys and passwords in files, code and Burp traffic.|
Code and APIs|semgrep|Semgrep|help semgrep scan --help|Searches source code for bugs. Trail of Bits' rules are in ~/tools/semgrep-rules.|semgrep
Code and APIs|supplyshark|supplyshark|help supplyshark -h|Finds unclaimed package names, npm scopes and domains that public code depends on.|
Code and APIs|sj|sj|help sj -h|Takes an exposed Swagger file and checks each endpoint for weak authentication.|
Code and APIs|gato-x|Gato-X|help gato-x -h|Finds GitHub Actions workflows that can be exploited.|
Code and APIs|badsecrets|badsecrets|help badsecrets -h|Checks if cookies and tokens were signed with a known or weak secret.|badsecrets
Code and APIs|vespasian|Vespasian|help vespasian --help|Maps a site's API from its traffic, even when there are no docs for it.|
Code and APIs|hadrian|Hadrian|help hadrian --help|Checks if one user can reach another user's data through an API.|
Code and APIs|schemathesis|Schemathesis|help schemathesis --help|Sends odd inputs to an API to find crashes and skipped validation.|
Code and APIs|clairvoyance|Clairvoyance|help clairvoyance -h|Recovers a GraphQL schema when introspection is turned off.|clairvoyance
Code and APIs|aura-inspector|aura-inspector|help aura-inspector -h|Finds exposed records in Salesforce Experience Cloud sites.|
Code and APIs|snowpick|snowpick|help snowpick -h|Finds data that a ServiceNow site shows to anyone.|
Exploitation|searchsploit|searchsploit|help searchsploit -h|Searches Exploit-DB from your terminal.|exploitdb
Exploitation|metasploit|Metasploit|run msfconsole|Exploits, payloads and listeners.|metasploit
Exploitation|sliver|Sliver|run sliver-server|Controls the machines you've gained access to, from one place.|sliver
Exploitation|peass|linPEAS and winPEAS|open /usr/share/peass|Search Linux and Windows for ways to get root or admin.|peass
Exploitation|lse|lse|open ~/tools/lse|Checks Linux for ways to get root, and shows only the serious ones first.|
Exploitation|traitor|traitor|open ~/tools/traitor|Finds ways to get root on Linux, and can use them for you.|
Exploitation|pspy|pspy|open /usr/share/doc/pspy|Watches Linux processes and scheduled jobs without needing root.|pspy
Passwords and Wordlists|hashcat|hashcat|help hashcat --help|Cracks hashes fast, using your graphics card.|hashcat
Passwords and Wordlists|john|John the Ripper|help john --help|Cracks hashes, and pulls them out of zip files, SSH keys and more.|john
Passwords and Wordlists|seclists|SecLists|open /usr/share/seclists|Wordlists for paths, usernames, passwords and more.|seclists
Passwords and Wordlists|assetnote|Assetnote wordlists|open ~/wordlists/assetnote|Web wordlists for dirsearch and ffuf.|
Passwords and Wordlists|payloadsallthethings|PayloadsAllTheThings|open /usr/share/payloadsallthethings|Payloads and bypasses for every web bug class.|payloadsallthethings
Internal Networks|wireshark|Wireshark|app wireshark|Shows the traffic on your network, packet by packet.|wireshark-qt
Internal Networks|impacket|Impacket|help secretsdump.py -h|Python scripts for working with Windows protocols.|impacket-ba
Internal Networks|netexec|NetExec|help nxc -h|Tests credentials and lists shares across many hosts.|netexec
Internal Networks|bloodhound|BloodHound CE|run bloodhound|Draws the paths from the user you have to Domain Admin.|
Internal Networks|evil-winrm|Evil-WinRM|help evil-winrm -h|Gives you a Windows shell when you have a password or hash.|evil-winrm
Internal Networks|certipy|Certipy|help certipy -h|Finds and abuses weak certificate services (AD CS).|certipy
Internal Networks|responder|Responder|help responder -h|Captures hashes from Windows name lookups on the network.|responder
Internal Networks|adidnsdump|adidnsdump|help adidnsdump -h|Lists the internal DNS records, using any domain account.|adidnsdump
Internal Networks|coercer|Coercer|help coercer --help|Makes a Windows server log in to your machine, so you can relay it.|coercer
Internal Networks|krbrelayx|krbrelayx|help krbrelayx --help|Relays Kerberos logins, and abuses unconstrained delegation.|krbrelayx
Internal Networks|manspider|MANSPIDER|help manspider --help|Searches file shares across a network for passwords and other sensitive data.|
Internal Networks|sccmhunter|SCCMHunter|help sccmhunter --help|Finds and attacks SCCM, which companies use to manage their Windows machines.|sccmhunter
Internal Networks|ligolo-ng|ligolo-ng|help ligolo-ng-proxy -h|Reaches networks behind a machine you've compromised, like a VPN.|ligolo-ng
Internal Networks|freerdp|FreeRDP|help xfreerdp3 -h|Remote desktop into Windows machines.|freerdp
Internal Networks|smbclient|smbclient|help smbclient --help|Browses Windows file shares.|smbclient
Internal Networks|proxychains|ProxyChains|help proxychains4 -h|Sends any tool through a proxy or a machine you've compromised.|proxychains-ng
Internal Networks|socat|socat|help socat -h|Connects and forwards almost anything.|socat
Cloud|cloudfox|CloudFox|help cloudfox --help|Shows what an attacker could reach in an AWS, Azure or Google Cloud account.|
Cloud|pacu|Pacu|help pacu --help|Attacks AWS accounts, with modules for each step.|pacu
Cloud|azurehound|AzureHound|help azurehound --help|Collects Azure and Entra ID data for BloodHound.|azurehound
Reversing and Mobile|ghidra|Ghidra|app ghidra|Turns compiled programs back into readable code.|ghidra
Reversing and Mobile|pwndbg|pwndbg|help gdb -h|Makes GDB far easier to read for exploit work.|pwndbg
Reversing and Mobile|pwntools|pwntools|help pwn --help|Writes exploits in Python. Start a script with: from pwn import *|python-pwntools
Reversing and Mobile|jadx|jadx|app jadx-gui|Turns Android apps back into Java.|jadx
Reversing and Mobile|hermes-dec|hermes-dec|help hbc-decompiler -h|Decompiles React Native apps built with Hermes.|
Reversing and Mobile|blutter|Blutter|help blutter -h|Reverses Flutter apps. Android arm64 only.|
Reversing and Mobile|mobsf|MobSF|run mobsf|Scans Android and iOS apps and reports what it finds.|
Reversing and Mobile|frida|Frida|help frida --help|Changes how an app behaves while it runs.|
Reversing and Mobile|frida-scripts|Frida interception scripts|open ~/tools/frida-interception-and-unpinning|Ready-made Frida scripts that get past certificate pinning.|
Reversing and Mobile|objection|Objection|help objection --help|Explores and tests mobile apps from your terminal, built on Frida.|objection
Smart Contracts|foundry|Foundry|help forge --help|Builds, tests and forks contracts.|
Smart Contracts|slither|Slither|help slither --help|Checks Solidity and Vyper code for known problems.|
Smart Contracts|heimdall|heimdall-rs|help heimdall --help|Decompiles contracts that have no published source.|
Smart Contracts|defihacklabs|DeFiHackLabs|open ~/tools/DeFiHackLabs|Real DeFi hacks, rebuilt in Foundry so you can run and study them.|
AI|pi|Pi (pi-bolt)|help pi-bolt --help|An AI coding agent in your terminal, with your own pi-settings.|
AI|claude-code|Claude Code|help claude --help|Anthropic's AI coding agent in your terminal.|
AI|codex|Codex|help codex --help|OpenAI's AI coding agent in your terminal.|
AI add-ons|promptfoo|promptfoo|help promptfoo --help|Tests chatbots and AI agents for prompt injection and data leaks.|
AI add-ons|burp-mcp|Burp MCP|none|Lets your agent work with your Burp traffic. Added from Burp's BApp Store.|
AI add-ons|ghidra-mcp|Ghidra MCP|help bridge-mcp-ghidra --help|Lets your agent read programs in Ghidra.|
AI add-ons|fourfold|fourfold|open ~/tools/fourfold|Checks code against one rule you set, with Claude Code.|
AI add-ons|cloudflare-audit|Cloudflare|open ~/tools/security-audit-skill|A skill that turns your agent into a code auditor.|
AI add-ons|trailofbits|Trail of Bits|none|Security review skills for Claude Code and Codex, from their own catalog.|
Utilities|cyberchef|CyberChef|open ~/tools/cyberchef/CyberChef.html|Encodes, decodes and converts almost anything, in your browser.|
Utilities|tmux|tmux|run tmux|Many terminals in one window, and they keep running if you disconnect.|tmux
Utilities|fzf|fzf|help fzf --help|Searches your history and files as you type.|fzf
Utilities|ripgrep|ripgrep|help rg --help|Searches huge folders fast.|ripgrep
Utilities|rlwrap|rlwrap|help rlwrap --help|Adds arrow keys and history to a basic shell.|rlwrap
Utilities|exiftool|ExifTool|help exiftool -ver|Reads hidden details in photos and documents.|perl-image-exiftool
E
}

by_area() { catalog | awk -F'|' -v a="$1" '$1 == a { print $2 }' | paste -sd' '; }
is_tool_or_pack() {
  case ${1,,} in
    all|recon|web|code|apis|exploitation|exploit|passwords|wordlists|networks|network|internal|cloud|reversing|mobile|contracts|web3|smart|ai|utilities|utils) return 0 ;;
  esac
  catalog | awk -F'|' '{ print $2 }' | grep -qx "${1,,}"
}
pick() {  # pick NAME,NAME...   adds packs or single tools to what's already picked
  local n x
  for n in ${1//,/ }; do
    case ${n,,} in
      all)         x=$(catalog | awk -F'|' '$1 != "AI add-ons" && $1 != "AI" { print $2 }') ;;
      recon)       x=$(by_area Recon) ;;
      web)         x=$(by_area Web) ;;
      code|apis)   x=$(by_area "Code and APIs") ;;
      exploitation|exploit) x=$(by_area Exploitation) ;;
      passwords|wordlists)  x=$(by_area "Passwords and Wordlists") ;;
      networks|network|internal) x=$(by_area "Internal Networks") ;;
      cloud)       x=$(by_area Cloud) ;;
      reversing|mobile) x=$(by_area "Reversing and Mobile") ;;
      contracts|web3|smart) x=$(by_area "Smart Contracts") ;;
      ai)          x="pi claude-code codex" ;;
      utilities|utils) x=$(by_area Utilities) ;;
      *)           x=${n,,} ;;
    esac
    for x in $x; do
      is_tool_or_pack "$x" || { echo "There's no pack or tool called '$n'. Try: bash setup.sh --help"; exit 1; }
      case " $PICKS " in *" $x "*) ;; *) PICKS="${PICKS:+$PICKS }$x" ;; esac
    done
  done
}
add_extra() {  # add_extra PKG,PKG...   BlackArch packages to install too. The lab's own tools are picked as tools.
  local n k
  for n in ${1//,/ }; do
    k=$(catalog | awk -F'|' -v p="$n" '$6 == p { print $2; exit }')
    if [ -n "$k" ]; then case " $PICKS " in *" $k "*) ;; *) PICKS="${PICKS:+$PICKS }$k" ;; esac
    else case " $EXTRA " in *" $n "*) ;; *) EXTRA="${EXTRA:+$EXTRA }$n" ;; esac; fi
  done
}

[ "$(uname -s)" = Linux ] || { echo "Run this on Linux. It can't set up $(uname -s) itself."; exit 1; }
case $(uname -m) in
  x86_64)        GOARCH=amd64 UARCH=x86_64  XARCH=x64 ;;
  aarch64|arm64) GOARCH=arm64 UARCH=aarch64 XARCH=arm64 ;;
  *) echo "This needs a 64-bit Intel, AMD or ARM CPU. This one is $(uname -m)."; exit 1 ;;
esac

# What this runs on. It's for Arch Linux and the systems built on it, like Athena OS.
# Athena OS's os-release has ID=athena and no ID_LIKE, so the name is checked too, and pacman is the last sign.
read_system() {
  local ID= ID_LIKE= NAME=Linux PRETTY_NAME=
  . /etc/os-release
  DISTRO=$ID OS_LIKE=$ID_LIKE OS=${NAME%% GNU/Linux*} OS_FULL=${PRETTY_NAME:-$NAME}
  case " $ID $ID_LIKE " in
    *" arch "*|*" athena "*|*" archlinux "*) BASE=arch ;;
    *) if [ -e /etc/pacman.conf ] && command -v pacman > /dev/null; then BASE=arch; fi ;;
  esac
}
read_system
MEMORY=$(awk '/^(MemTotal|SwapTotal):/ {s += $2} END {print int(s / 1024)}' /proc/meminfo)      # with swap, in MB
LOW=; [ "$MEMORY" -ge 5000 ] || LOW=1      # build one thing at a time

say() { printf '\n== %s\n' "$*"; }

fetch() {  # fetch URL FILE   with curl when there is one, or wget
  if command -v curl > /dev/null; then curl -fsSL --retry 3 --connect-timeout 30 -o "$2" "$1"
  else wget -q --tries=3 --timeout=30 -O "$2" "$1"; fi
}

# Malware in a package is usually found within hours, so Python, Ruby and npm packages have to be public for two days.
# pip reads this by itself.
PIP_UPLOADED_PRIOR_TO=$(date -u -d '2 days ago' +%Y-%m-%dT%H:%M:%SZ); export PIP_UPLOADED_PRIOR_TO

release_page() {  # the newest release of OWNER/REPO, from its web page, in the same shape as the API's answer
  python3 -I - "$1" <<'PY'
import json, re, sys, urllib.request
site, repo = "https://github.com/", sys.argv[1]
def page(u): return urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "athena-lab"}), timeout=30)
tag = page(f"{site}{repo}/releases/latest").geturl().split("/releases/tag/")[1]
assets = []
for m in re.finditer(r'href="/([^"]+/releases/download/[^"]+)"|(sha256:[0-9a-f]{64})', page(f"{site}{repo}/releases/expanded_assets/{tag}").read().decode()):
    if m[1]: assets.append({"name": m[1].split("/")[-1], "browser_download_url": site + m[1]})
    elif assets: assets[-1].setdefault("digest", m[2])
if not assets: sys.exit("No downloads listed for " + repo)
print(json.dumps({"tag_name": urllib.request.unquote(tag), "assets": assets}))
PY
}

latest() {  # latest OWNER/REPO REGEX   prints: tag url sha256
  local cache="$STATE/api/${1//\//_}.json"
  if [ -z "$(find "$cache" -mmin -60 2>/dev/null)" ]; then
    # GitHub's API allows 60 lookups an hour. After that, read the same list from the normal release page.
    wget -q --tries=2 ${GITHUB_TOKEN:+--header="Authorization: Bearer $GITHUB_TOKEN"} \
      -O "$cache.$BASHPID" "https://api.github.com/repos/$1/releases/latest" ||
      release_page "$1" > "$cache.$BASHPID" ||
      { rm -f "$cache.$BASHPID"; echo "GitHub didn't answer for $1." >&2; return 1; }
    touch "$cache.$BASHPID"; mv "$cache.$BASHPID" "$cache"     # wget keeps the server's date, so set today's
  fi
  python3 -I - "$cache" "$2" <<'PY'
import json, re, sys
r = json.load(open(sys.argv[1]))
m = [a for a in r["assets"] if re.search(sys.argv[2], a["name"])]
if not m:
    sys.exit("No download matches %s in %s" % (sys.argv[2], r["tag_name"]))
print(r["tag_name"], m[0]["browser_download_url"], (m[0].get("digest") or "-").replace("sha256:", ""))
PY
}

check_machine() {
  [ -n "$BASE" ] || { echo "This is for Arch Linux and systems built on it, like Athena OS. It doesn't support $OS_FULL (ID=$DISTRO, ID_LIKE=${OS_LIKE:-none})."; exit 1; }
}

check_ready() {   # what has to be right before a first install, with how to fix it
  if [ "$(id -u)" = 0 ]; then
    if [ -n "$SUDO_USER" ] && [ "$SUDO_USER" != root ]; then echo "Run this as your normal user, without sudo. It asks for your password when it needs it."; exit 1; fi
    # Most VPS companies only give you root
    echo "You're logged in as root. The lab belongs in a normal user's own folder, so the tools don't all run as root."
    echo "Already have a user? Log in as them and run this again. If not, this makes one called \"lab\", and asks you for a password:"
    echo
    echo "  pacman -Sy --noconfirm sudo git python curl"
    echo "  useradd -m -G wheel -s /bin/bash lab && passwd lab"
    echo "  echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/wheel"
    [ ! -s "$HOME/.ssh/authorized_keys" ] || echo "  install -d -m 700 -o lab -g lab /home/lab/.ssh && install -m 600 -o lab -g lab ~/.ssh/authorized_keys /home/lab/.ssh/"
    echo "  su - lab"
    echo
    echo "Then download athena-lab again as that user, and run it there."
    [ ! -s "$HOME/.ssh/authorized_keys" ] || echo "The second line lets you log in as lab with the SSH key you use now."
    exit 1
  fi
  if [ ! -d /run/systemd/system ]; then echo "This needs systemd, and it isn't running here."; exit 1; fi
  if [ "$MEMORY" -lt 2700 ] && [ ! -e "$STATE/status" ]; then      # nuclei's build runs out at 2 GB, and then the system picks what to stop
    echo "There's only $MEMORY MB of memory here, and building the tools takes about 3 GB. This adds 3 GB of swap, which is disk space used as extra memory:"
    echo "  sudo fallocate -l 3G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile && echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab"
    echo "Then run this again."; exit 1
  fi
  case $(systemd-detect-virt -c) in lxc*|openvz)
    echo "This is a container, not a full VM. Docker and the sandbox may not work, depending on what its host allows." ;;
  esac
  if ! command -v sudo > /dev/null; then      # a small Arch install can leave it out
    no_sudo; exit 1
  fi
  local free; free=$(df --output=avail -BG "$HOME" | tail -1 | tr -dc 0-9)
  [ "$free" -ge 25 ] || [ -e "$STATE/status" ] || { echo "This needs about 25 GB free. You have $free GB."; exit 1; }
}
no_sudo() {
  echo "This needs sudo, and $USER can't use it yet. As root:"
  echo "  pacman -S --noconfirm sudo && usermod -aG wheel $USER"
  echo "Then log out and back in, and run this again."
}

# ---------------------------------------------------------------------------
# Part 1: needs sudo
# ---------------------------------------------------------------------------

pkg_install() {   # pkg_install PKG...   installs them with pacman. If one is missing, the rest still go in.
  local p failed=()
  if ! pacman -S --needed --noconfirm --noprogressbar "$@"; then
    for p in "$@"; do
      pacman -S --needed --noconfirm --noprogressbar "$p" || { pacman -Q "$p" &>/dev/null || failed+=("$p"); }
    done
  fi
  [ ${#failed[@]} = 0 ] || { echo "Couldn't install: ${failed[*]}"; return 1; }
}

wanted_pkgs() {  # the pacman packages of the tools that were picked
  local area key name action desc pkg
  while IFS='|' read -r area key name action desc pkg; do
    [ -z "$pkg" ] && continue
    want "$key" || continue
    echo "$pkg"
  done < <(catalog)
}

ensure_blackarch() {   # Athena OS has the repository already. On plain Arch this adds it the way BlackArch says to.
  pacman -Sl blackarch 2>/dev/null | grep -q '^blackarch ' && return 0
  if ! grep -q '^\[blackarch\]' /etc/pacman.conf 2>/dev/null; then      # Athena OS has the section already, so it isn't touched
    say "Adding the BlackArch repository"
    local t; t=$(mktemp)
    curl -fsSL https://blackarch.org/strap.sh -o "$t" && bash "$t"
    rm -f "$t"
    pacman -Syy --noconfirm --noprogressbar > /dev/null 2>&1 || true
  fi
  # The one mirror strap.sh turns on can be slow or down, so blackarch.org's own copy goes first when nothing syncs
  if ! pacman -Sl blackarch 2>/dev/null | grep -q '^blackarch '; then
    pacman -Syy --noconfirm --noprogressbar > /dev/null 2>&1 || true
  fi
  if ! pacman -Sl blackarch 2>/dev/null | grep -q '^blackarch '; then
    local m=/etc/pacman.d/blackarch-mirrorlist
    if [ -e "$m" ] && ! grep -q '^Server = https://blackarch.org/' "$m"; then
      sed -i '1i Server = https://blackarch.org/blackarch/$repo/os/$arch' "$m"
    fi
    pacman -Syy --noconfirm --noprogressbar > /dev/null 2>&1 || true
  fi
}

system_part() {
  [ "$(id -u)" = 0 ] || { echo "Run: sudo bash setup.sh --system"; exit 1; }
  mkdir -p $SYS/running; : > $SYS/status; chmod 755 $SYS $SYS/running; rm -f $PKG_DONE $SYS/running/*
  exec > >(tee -a $SYS/system.log) 2>&1
  local failed=()

  : > $SYS/running/system-packages
  ensure_blackarch
  say "System packages"
  # An older install can have a keyring that no longer verifies new packages, so it's updated first
  pacman -Sy --noconfirm --noprogressbar > /dev/null 2>&1 || true
  pacman -S --noconfirm --noprogressbar archlinux-keyring > /dev/null 2>&1 || true
  pacman -Syu --noconfirm --noprogressbar || true

  local pkgs="base-devel git curl wget jq unzip zip 7zip xz python python-pip python-pipx python-setuptools
    openssl zlib gmp libpcap bzip2 libffi krb5 readline libyaml icu capstone pkgconf cmake ninja
    tmux socat bubblewrap glibc"
  # Java: only when nothing here provides it. jre-openjdk and jdk-openjdk are in conflict, so the check comes first.
  want_any burp ghidra jadx ysoserial && { pacman -T 'java-runtime>=17' &>/dev/null || pkgs="$pkgs jre-openjdk"; }
  want ysoserial && { pacman -T 'java-runtime=8' &>/dev/null || pkgs="$pkgs jre8-openjdk"; }
  want pwndbg && pkgs="$pkgs gdb"
  want pphack && pkgs="$pkgs chromium"
  want phpggc && pkgs="$pkgs php"
  want hashcat && pkgs="$pkgs pocl"
  want_any juice-shop bloodhound mobsf && pkgs="$pkgs docker docker-compose docker-buildx"
  pkgs="$pkgs $(wanted_pkgs | sort -u) $EXTRA"
  # The Arch impacket package has no scripts, so BlackArch's impacket-ba goes in instead. It provides impacket.
  if want impacket && pacman -Q impacket &>/dev/null && ! pacman -Q impacket-ba &>/dev/null; then
    say "Replacing impacket with BlackArch's impacket-ba"
    pacman -R --noconfirm impacket || pacman -Rdd --noconfirm impacket || true
  fi
  if pkg_install $pkgs; then echo "OK system-packages" >> $SYS/status
  else echo "FAILED system-packages" >> $SYS/status; fi
  # Wireshark's package lets the "wireshark" group capture traffic without root
  if want wireshark && [ -n "$SUDO_USER" ] && [ "$SUDO_USER" != root ] && getent group wireshark > /dev/null; then
    usermod -aG wireshark "$SUDO_USER"; fi
  touch $PKG_DONE; rm -f $SYS/running/system-packages

  if want_any juice-shop bloodhound mobsf; then
    say "Docker"
    : > $SYS/running/docker
    systemctl enable docker.socket > /dev/null 2>&1
    systemctl disable docker.service containerd.service > /dev/null 2>&1
    systemctl start docker.socket > /dev/null 2>&1
    want juice-shop && { docker pull -q bkimminich/juice-shop:latest || failed+=(juice-shop); }
    want mobsf && { docker pull -q opensecurity/mobile-security-framework-mobsf:latest || failed+=(mobsf); }
    if want bloodhound; then
      install -d /opt/bloodhound
      curl -fsSL "https://raw.githubusercontent.com/SpecterOps/BloodHound/main/examples/docker-compose/docker-compose.yml" \
        -o /opt/bloodhound/docker-compose.yml &&
        docker compose -f /opt/bloodhound/docker-compose.yml pull -q || failed+=(bloodhound)
    fi
    if [ ${#failed[@]} = 0 ]; then echo "OK docker" >> $SYS/status
    else echo "FAILED docker: ${failed[*]}" >> $SYS/status; fi
    rm -f $SYS/running/docker
  fi

  cat > /usr/local/bin/athena-lab <<'E'
#!/bin/bash
# Update or change your hacking lab, from any folder. setup.sh makes this file.
setup=$HOME/.athena-lab/repo/setup.sh
[ -e "$setup" ] || { echo "There's no athena lab set up for $(id -un)."; exit 1; }
exec bash "$setup" --lab "$@"
E
  chmod 755 /usr/local/bin/athena-lab
  install -m 755 "$SELF" /usr/local/sbin/athena-lab-setup
  say "The part that needs your password is done"
}

# ---------------------------------------------------------------------------
# Part 2: no sudo
# ---------------------------------------------------------------------------

run() {  # run NAME COMMAND...   logs it and records whether it worked
  local n=$1 t=$SECONDS rc; shift; : > "$STATE/running/$n"
  ( set -e; "$@" ) > "$STATE/logs/$n.log" 2>&1 < /dev/null; rc=$?
  if [ $rc = 0 ]; then echo "OK $n $((SECONDS-t))s"; else echo "FAILED $n $((SECONDS-t))s"; fi >> "$STATE/status"; rm -f "$STATE/running/$n"
}
bg() {   # same, in the background, with at most $POOL at once
  while [ "$(jobs -rp | wc -l)" -ge "${POOL:-6}" ]; do wait -n; done
  run "$@" &
}

release() {  # release NAME OWNER/REPO REGEX INSTALLER [ARGS]
  local name=$1 info tag url sha dir
  if ! info=$(latest "$2" "$3"); then
    [ -s "$STATE/versions/$name" ] || return 1
    echo "Couldn't look for a newer version, so $(cat "$STATE/versions/$name") stays."; return 0
  fi
  read -r tag url sha <<< "$info"
  if [ "$(cat "$STATE/versions/$name" 2>/dev/null)" = "$tag" ]; then echo "Already on $tag"; return 0; fi
  dir=$(mktemp -d "$STATE/tmp/$name.XXXX")
  wget -nv --tries=3 -O "$dir/${url##*/}" "$url"
  if [ "$sha" = - ]; then echo "No published checksum"; else echo "$sha  $dir/${url##*/}" | sha256sum -c --quiet; fi
  shift 3; local how=$1; shift
  "$how" "$dir/${url##*/}" "$@"
  rm -rf "$dir"; echo "$tag" > "$STATE/versions/$name"
}

unpack() {
  mkdir -p "$2"
  case $1 in *.zip) unzip -q "$1" -d "$2" ;; *) tar -xf "$1" -C "$2" ;; esac
}
raw()  { install -D -m 755 "$1" "$2"; }           # a single file: raw FILE DEST
bins() {                                          # commands in an archive: bins FILE NAME[:NEWNAME]...
  local x="$1.d" b f; unpack "$1" "$x"; shift
  for b in "$@"; do
    f=$(find "$x" -type f -name "${b%%:*}" | head -1); [ -n "$f" ]
    install -m 755 "$f" "$BIN/${b##*:}"
  done
}
tree() {                                          # a whole folder: tree FILE FOLDER
  local x="$1.d"; unpack "$1" "$x"
  while [ "$(ls -A "$x" | wc -l)" = 1 ] && [ -d "$x/$(ls -A "$x")" ]; do x="$x/$(ls -A "$x")"; done
  rm -rf "${TOOLS:?}/$2"; mv "$x" "$TOOLS/$2"
}
clone() {                                         # clone URL FOLDER   the newest code
  if [ ! -d "$2/.git" ]; then rm -rf "$2"; git init -q "$2"; git -C "$2" remote add origin "$1"; fi
  git -C "$2" fetch -q --depth 1 origin HEAD; git -C "$2" checkout -q --detach FETCH_HEAD
}
launcher() { rm -f "$BIN/$1"; printf '#!/bin/sh\n%s\n' "$2" > "$BIN/$1"; chmod +x "$BIN/$1"; }

pip_setup() {   # a pip that can leave out new uploads, because the system's can't. It has to be two days old as well.
  local url sha; mkdir -p "$STATE/pip"
  read -r url sha < <(wget -qO- https://pypi.org/pypi/pip/json | python3 -I -c '
import json, sys
ok = [f for fs in json.load(sys.stdin)["releases"].values() for f in fs
      if f["packagetype"] == "bdist_wheel" and not f["yanked"] and f["upload_time_iso_8601"] < sys.argv[1]]
f = max(ok, key=lambda f: f["upload_time_iso_8601"]); print(f["url"], f["digests"]["sha256"])' "$PIP_UPLOADED_PRIOR_TO")
  rm -f "$STATE"/pip/*.whl; wget -nv -P "$STATE/pip" "$url"; echo "$sha  $STATE/pip/${url##*/}" | sha256sum -c --quiet
  if pipx upgrade-shared --help > /dev/null 2>&1; then PIP_NO_INDEX=1 PIP_FIND_LINKS="$STATE/pip" pipx upgrade-shared
  else      # an older pipx can't do that, so put it where pipx keeps its own
    local shared=$HOME/.local/share/pipx/shared
    [ -x "$shared/bin/python" ] || python3 -m venv "$shared"
    "$shared/bin/python" -m pip install -q --no-index "$STATE"/pip/pip-*.whl
  fi
}
pip_tool() {                                      # pip_tool NAME   from PyPI
  if [ -d "$HOME/.local/share/pipx/venvs/$1" ]; then pipx upgrade "$1"; else pipx install "$1"; fi
}
pip_repo() {                                      # pip_repo NAME OWNER/REPO   from its repo
  local d=$STATE/tmp/src-$1 v; v=$(git ls-remote "$GH/$2" HEAD | cut -f1); [ -n "$v" ]
  if [ "$(cat "$STATE/versions/$1" 2>/dev/null)" = "$v" ]; then return 0; fi
  clone "$GH/$2" "$d"; pipx install --force "$d"; rm -rf "$d"; echo "$v" > "$STATE/versions/$1"
}
venv() { [ -x "$1/bin/python" ] || python3 -m venv "$1"; "$1/bin/python" -m pip install -q --no-index "$STATE"/pip/pip-*.whl; }
venv_tool() {                                     # venv_tool COMMAND REPO SCRIPT PACKAGES...
  local d=$TOOLS/${2##*/} cmd=$1 script=$3; clone "$GH/$2" "$d"; shift 3
  venv "$d/.venv"
  if [ $# -gt 0 ]; then "$d/.venv/bin/pip" install -q -U "$@"
  elif [ -f "$d/requirements.txt" ]; then "$d/.venv/bin/pip" install -q -U -r "$d/requirements.txt"; fi
  [ -f "$d/$script" ]
  launcher "$cmd" "exec '$d/.venv/bin/python' '$d/$script' \"\$@\""
}

go_() {
  local v sha; read -r v sha < <(wget -qO- 'https://go.dev/dl/?mode=json' |
    jq -r --arg a $GOARCH '.[0] | .version as $v | .files[] | select(.os=="linux" and .arch==$a and .kind=="archive") | $v+" "+.sha256')
  [ "$(cat "$STATE/versions/go" 2>/dev/null)" != "$v" ] || return 0
  wget -nv -O "$STATE/tmp/go.tgz" "https://dl.google.com/go/$v.linux-$GOARCH.tar.gz"; echo "$sha  $STATE/tmp/go.tgz" | sha256sum -c --quiet
  rm -rf "$HOME/.local/go"; tar -C "$HOME/.local" -xzf "$STATE/tmp/go.tgz"; rm -f "$STATE/tmp/go.tgz"
  ln -sf "$HOME/.local/go/bin/go" "$HOME/.local/go/bin/gofmt" "$BIN/"; echo "$v" > "$STATE/versions/go"
}
go_tool() {   # go_tool PATH@VERSION [NAME]   with "go install". Go checks the code and everything it needs.
  local p=${1%@*} b n mod have; b=$p; [[ $b != */v[0-9] ]] || b=${b%/*}; b=${b##*/}; n=${2:-$b}
  if [ -x "$BIN/$n" ]; then            # already the newest one, built with this Go? Then there's nothing to do.
    read -r mod have < <(go version -m "$BIN/$n" | awk '$1 == "mod" { print $2, $3 }')
    if [ "$(go version "$BIN/$n" | cut -d' ' -f2)" = "$(go env GOVERSION)" ] &&
       [ "$(go list -m -f '{{.Version}}' "$mod@${1#*@}")" = "$have" ]; then echo "Already on $have"; return 0; fi
  fi
  GOBIN=$CACHE/bin go install "github.com/$1"; mv "$CACHE/bin/$b" "$BIN/$n"
  [ "$(du -sm "$CACHE" | cut -f1)" -lt 4000 ] || rm -rf "${GOMODCACHE:?}" "${GOCACHE:?}"     # the downloads add up to 10 GB
}
rust_tool() {                                     # rust_tool OWNER/REPO PACKAGE   from its repo
  local v f=$STATE/tmp/rustup-init; v=$(git ls-remote "$GH/$1" HEAD | cut -f1); [ -n "$v" ]
  if [ "$(cat "$STATE/versions/$2" 2>/dev/null)" = "$v" ]; then return 0; fi
  export CARGO_HOME=$CACHE/cargo RUSTUP_HOME=$CACHE/rustup CARGO_BUILD_JOBS=$([ -n "$LOW" ] && echo 1 || echo 3) CARGO_PROFILE_RELEASE_LTO=off CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
  local u; u=https://static.rust-lang.org/rustup/dist/$UARCH-unknown-linux-gnu/rustup-init; wget -nv -O "$f" "$u"
  [ "$(wget -qO- "$u.sha256" | cut -d' ' -f1)" = "$(sha256sum "$f" | cut -d' ' -f1)" ]; chmod +x "$f"
  "$f" -y -q --profile minimal --no-modify-path
  "$CARGO_HOME/bin/cargo" install -q --locked --root "$CACHE/out" --git "$GH/$1" "$2"
  install -m 755 "$CACHE"/out/bin/* "$BIN/"; echo "$v" > "$STATE/versions/$2"
}
foundry() {   # Foundry's own installer, which puts forge, cast, anvil and chisel in ~/.foundry/bin
  mkdir -p "$HOME/.foundry/bin"
  wget -nv -O "$HOME/.foundry/bin/foundryup" https://raw.githubusercontent.com/foundry-rs/foundry/HEAD/foundryup/foundryup
  chmod +x "$HOME/.foundry/bin/foundryup"; "$HOME/.foundry/bin/foundryup"
  local b; for b in forge cast anvil chisel foundryup; do ln -sf "$HOME/.foundry/bin/$b" "$BIN/$b"; done
}
node_() {   # for promptfoo: the system's Node can be too old, so this gets the official one, in a folder of its own
  local d=$HOME/.local/node sha file t; t=$(mktemp -d "$STATE/tmp/node.XXXX")
  read -r sha file < <(wget -qO- https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt | grep "linux-$XARCH\.tar\.xz$"); [ -n "$file" ]
  if [ "$(cat "$STATE/versions/node" 2>/dev/null)" != "$file" ]; then
    wget -nv --tries=3 -O "$t/$file" "https://nodejs.org/dist/latest-v24.x/$file"; (cd "$t"; echo "$sha  $file" | sha256sum -c --quiet)
    mkdir "$t/node"; tar -xf "$t/$file" -C "$t/node" --strip-components=1; rm -rf "$d"; mv "$t/node" "$d"; echo "$file" > "$STATE/versions/node"
  fi
  rm -rf "$t"
  # The commands are only added if there's no other Node here
  local b other; for b in node npm npx; do other=$(command -v $b || true); case $other in ""|"$BIN/$b") ln -sf "$d/bin/$b" "$BIN/$b" ;; esac; done
}
promptfoo() {   # with npm, like its makers say to. It brings a lot of packages, so they stay in its own folder.
  local d=$TOOLS/promptfoo; export PATH="$HOME/.local/node/bin:$PATH"; mkdir -p "$d"
  npm install -g --prefix "$d" --before="$PIP_UPLOADED_PRIOR_TO" --no-audit --no-fund promptfoo
  launcher promptfoo "PATH='$HOME/.local/node/bin':\$PATH exec '$d/bin/promptfoo' \"\$@\""
}
wheel() { pipx install --force "$1"; }             # a Python package from its makers' own download
cyberchef_() { tree "$1" cyberchef; ln -sf "$(cd "$TOOLS/cyberchef" && ls CyberChef_v*.html | head -1)" "$TOOLS/cyberchef/CyberChef.html"; }
ghidra_mcp() {   # two halves: an extension the user adds inside Ghidra, and the command their agent talks to
  release ghidra-mcp bethington/ghidra-mcp "^GhidraMCP-[0-9.]+\.zip$" raw "$TOOLS/ghidra-mcp/GhidraMCP.zip"
  release ghidra-mcp-bridge bethington/ghidra-mcp "^ghidra_mcp_bridge-.*\.whl$" wheel
}
fourfold() {   # audits are written inside this folder, so an update never throws the user's own work away
  if [ -d "$TOOLS/fourfold/.git" ]; then git -C "$TOOLS/fourfold" pull -q --ff-only; else git clone -q $GH/defuse/fourfold "$TOOLS/fourfold"; fi
}
pi_bolt() {   # its makers' own installer, then the user's pi-settings package. PIBOLT_YES keeps it from asking.
  local t; t=$(mktemp -d "$STATE/tmp/pi.XXXX")
  curl -fsSL -o "$t/install.sh" https://pi-bolt.opensec.in/install.sh
  PIBOLT_YES=1 PIBOLT_EXTENSIONS=no PIBOLT_PASEO=no sh "$t/install.sh"
  rm -rf "$t"
  # If pi-settings is already set up here, in any form, leave that declaration alone and only update it
  "$BIN/pi-bolt" list 2>/dev/null | grep -qi 'pi-settings' || "$BIN/pi-bolt" install git:github.com/edubrunaldi/pi-settings
  "$BIN/pi-bolt" update --extensions
}
claude_code() {   # Claude Code's own installer, which puts the command in ~/.local/bin
  if command -v claude > /dev/null && claude --version > /dev/null 2>&1; then echo "Already here"; return 0; fi
  curl -fsSL https://claude.ai/install.sh | bash
  [ -x "$BIN/claude" ] || command -v claude > /dev/null
}
hadrian() {   # its release leaves out the templates it tests with, so this builds it next to them
  local d=$TOOLS/hadrian v; clone $GH/praetorian-inc/hadrian "$d"; v=$(git -C "$d" rev-parse HEAD)
  if [ "$(cat "$STATE/versions/hadrian" 2>/dev/null)" != "$v" ]; then (cd "$d" && GOBIN=$d/.bin go install ./cmd/hadrian); fi
  launcher hadrian "case \"\$1 \$2\" in 'test rest'|'test graphql'|'test grpc') export HADRIAN_TEMPLATES=\"\${HADRIAN_TEMPLATES:-$d/templates/\$2}\" ;; esac
exec '$d/.bin/hadrian' \"\$@\""
  echo "$v" > "$STATE/versions/hadrian"
}
titus() {   # and its Burp extension, which looks for the command in ~/.titus
  release titus praetorian-inc/titus "^titus-linux-$GOARCH$" raw "$BIN/titus"
  release titus-burp praetorian-inc/titus '^titus-burp-v?[0-9.]+\.jar$' raw "$TOOLS/titus/titus-burp.jar"
  chmod 644 "$TOOLS/titus/titus-burp.jar"; mkdir -p "$HOME/.titus"; ln -sf "$BIN/titus" "$HOME/.titus/titus"
}
phpggc()    { clone $GH/ambionics/phpggc "$TOOLS/phpggc"; ln -sf "$TOOLS/phpggc/phpggc" "$BIN/"; }
blutter()   { clone $GH/worawit/blutter "$TOOLS/blutter"; launcher blutter "exec python3 '$TOOLS/blutter/blutter.py' \"\$@\""; }
semgrep_rules() {   # without its GitHub settings, because Semgrep reads those as broken rules
  local d=$TOOLS/semgrep-rules; clone $GH/trailofbits/semgrep-rules "$d"
  git -C "$d" sparse-checkout set --no-cone '/*' '!/.github/'
}
lse() {   # its repo keeps the checks for known bugs apart, and its last release is from 2023, so put them in with its own script
  local d; d=$(mktemp -d "$STATE/tmp/lse.XXXX"); clone $GH/diego-treitos/linux-smart-enumeration "$d/lse"; cd "$d/lse"
  bash tools/package_cvs_into_lse.sh; [ "$(wc -c < lse_cve.sh)" -gt "$(wc -c < lse.sh)" ]; bash -n lse_cve.sh
  install -D -m 755 lse_cve.sh "$TOOLS/lse/lse.sh"; cd "$TOOLS"; rm -rf "$d"
}
defihacklabs() { clone $GH/SunWeb3Sec/DeFiHackLabs "$TOOLS/DeFiHackLabs"; cd "$TOOLS/DeFiHackLabs"; git submodule update -q --init --recursive --depth 1; }
assetnote() {   # the full set is about 15 GB of monthly copies, so take the manual lists and the newest month
  local u=https://wordlists-cdn.assetnote.io/data d=$LISTS/assetnote month
  mkdir -p "$d/manual" "$d/automated"
  month=$(wget -qO- $u/automated/ | grep -oE '20[0-9]{2}_[0-9]{2}_[0-9]{2}' | sort -u | tail -1); [ -n "$month" ]
  { wget -qO- $u/manual/    | grep -oE 'href="[^"/]+"'                  | cut -d'"' -f2 | sed 's/^/manual /'
    wget -qO- $u/automated/ | grep -oE "href=\"[^\"/]*${month}[^\"/]*\"" | cut -d'"' -f2 | sed 's/^/automated /'
  } | xargs -P 6 -L 1 bash -c 'get() { wget -nv -c -P "'"$d"'/$0" "'"$u"'/$0/$1"; }; get "$@" || { sleep 5; get "$@"; } || { sleep 15; get "$@"; }'
}
nuclei_templates() { nuclei -update-templates; }
firepwn() {   # a web page that has to be built first. Node is only here for that, and goes away again.
  local d=$TOOLS/firepwn t v sha file
  v=$(git ls-remote $GH/0xbigshaq/firepwn-tool HEAD | cut -f1); [ -n "$v" ]
  if [ -e "$d/index.html" ] && [ "$(cat "$STATE/versions/firepwn" 2>/dev/null)" = "$v" ]; then return 0; fi
  t=$(mktemp -d "$STATE/tmp/firepwn.XXXX"); cd "$t"
  read -r sha file < <(wget -qO- https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt | grep "linux-$XARCH\.tar\.xz$")
  wget -nv --tries=3 "https://nodejs.org/dist/latest-v24.x/$file"; echo "$sha  $file" | sha256sum -c --quiet
  mkdir node; tar -xf "$file" -C node --strip-components=1
  git clone -q --depth 1 $GH/0xbigshaq/firepwn-tool src; cd src
  sed -i "s/^const nextConfig = {/&\n  output: 'export',/" next.config.mjs       # plain files, so it runs without Node
  export HOME=$t PATH=$t/node/bin:$PATH NEXT_TELEMETRY_DISABLED=1
  npm install --before="$PIP_UPLOADED_PRIOR_TO" --ignore-scripts --legacy-peer-deps --no-audit --no-fund     # not "npm ci": its lock file leaves out ARM64
  npx --no-install next build
  [ -e out/index.html ]; rm -rf "${d:?}"; mv out "$d"; cd "$TOOLS"; rm -rf "$t"
  launcher firepwn "echo 'Open http://localhost:3001. Press Ctrl+C to stop it.'; exec python3 -I -m http.server 3001 --bind 127.0.0.1 -d '$d' > /dev/null 2>&1"
  echo "$v" > "$STATE/versions/firepwn"
}
safe_chain() {   # it keeps its own files next to its program, so it goes in the folder its makers use
  release safe-chain AikidoSec/safe-chain "^safe-chain-linux-$XARCH$" raw "$HOME/.safe-chain/bin/safe-chain"
  ln -sf "$HOME/.safe-chain/bin/safe-chain" "$BIN/safe-chain"
}
safe_chain_on() {   # checks pip and npm packages before they install. Only turned on once, so it stays off if it's turned off.
  [ ! -e "$STATE/safe-chain-on" ] || return 0
  "$BIN/safe-chain" setup; grep -q 'init-posix.sh' "$HOME/.bashrc"; touch "$STATE/safe-chain-on"
}
sandbox_command() { cat > "$BIN/sandbox.new" <<'E'
#!/bin/bash
# sandbox   runs code you don't trust, where it can only see the folder you're in
net=
case $1 in
  -h|--help) cat <<'H'
Runs code you don't trust. It only sees the folder you're in, and it has no internet.

  cd ~/Downloads/some-exploit
  sandbox                                      opens a shell in there. Type exit to leave.
  sandbox python3 exploit.py                   runs one command
  sandbox --net python3 exploit.py 10.10.10.5  lets it use the network, to reach a target

It can change the files in that folder, and can't see the rest of your files, your keys or
your other programs. With --net it can reach anything your machine can.
H
    exit 0 ;;
  --net) net=1; shift ;;
  -*) echo "sandbox doesn't know $1. Try: sandbox --help" >&2; exit 2 ;;
esac
command -v bwrap > /dev/null || { echo "sandbox needs bubblewrap: sudo pacman -S bubblewrap" >&2; exit 127; }
here=$(pwd -P); home=$(cd ~ && pwd -P)
case $here:$home/ in /:*|"$here:$here"/*) echo "Go into the folder with the code first. In $here it would see all your files." >&2; exit 2 ;; esac
case $here/ in
  "$home"/.*|/etc/*|/usr/*|/var/*|/run/*|/proc/*|/sys/*|/dev/*|/boot/*|/root/*)
    echo "Move the code to a folder of its own first, like ~/Downloads/some-exploit." >&2; exit 2 ;;
esac
a=(--ro-bind /usr /usr --ro-bind /etc /etc --proc /proc --dev /dev --tmpfs /tmp --tmpfs /run --tmpfs /var/tmp --tmpfs "$home")
for d in /bin /sbin /lib /lib64; do
  if [ -L $d ]; then a+=(--symlink "$(readlink $d)" $d); elif [ -d $d ]; then a+=(--ro-bind $d $d); fi
done
a+=(--bind "$here" "$here" --chdir "$here" --unshare-all --hostname sandbox --die-with-parent --clearenv
    --setenv HOME "$home" --setenv USER "$USER" --setenv PATH /usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
    --setenv TERM "${TERM:-xterm}" --setenv LANG "${LANG:-C.UTF-8}" --setenv PS1 '(sandbox) \w \$ ')
if [ -n "$net" ]; then
  a+=(--share-net); dns=$(readlink -f /etc/resolv.conf)
  case $dns in /run/*) a+=(--ro-bind "$dns" "$dns") ;; esac
fi
# Where a program could type into your terminal after it ends, give it a session of its own
[ "$(cat /proc/sys/dev/tty/legacy_tiocsti 2>/dev/null)" = 0 ] || a+=(--new-session)
if [ $# = 0 ]; then
  echo "You're in the sandbox, with ${net:+the network and }only this folder. Type exit to leave."; set -- bash --norc --noprofile
fi
exec bwrap "${a[@]}" "$@"
E
  chmod +x "$BIN/sandbox.new"; mv "$BIN/sandbox.new" "$BIN/sandbox"
}
pwndbg_setup() {   # the package is loaded from ~/.gdbinit
  local f=$HOME/.gdbinit
  grep -qs '/usr/share/pwndbg/gdbinit.py' "$f" && return 0
  [ -e /usr/share/pwndbg/gdbinit.py ] || return 1
  { [ ! -e "$f" ] || cat "$f"; echo 'source /usr/share/pwndbg/gdbinit.py'; } > "$f.new" && mv "$f.new" "$f"
}
shell_path() {
  local rc line='case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) PATH="$HOME/.local/bin:$PATH" ;; esac'
  for rc in "$HOME/.bashrc" "$HOME/.profile"; do
    [ ! -e "$rc" ] || grep -q '# athena-lab' "$rc" || printf '\n# athena-lab\n%s\n' "$line" >> "$rc"
  done
  # Some tools install commands somewhere the shell doesn't look
  want exiftool && [ -x /usr/bin/vendor_perl/exiftool ] && ln -sf /usr/bin/vendor_perl/exiftool "$BIN/exiftool"
  # Some of its payloads can't be built on a newer Java, so this one tool uses Java 8
  want ysoserial && launcher ysoserial 'for j in /usr/lib/jvm/java-8-openjdk/jre/bin/java /usr/lib/jvm/java-8-openjdk/bin/java; do [ -x "$j" ] && exec "$j" -jar /usr/share/ysoserial/ysoserial-all.jar "$@"; done
echo "ysoserial needs Java 8, and it is not installed. To try again: athena-lab upgrade" >&2; exit 127'
  want juice-shop && launcher juice-shop "echo 'Open http://127.0.0.1:3000 once it has started. Press Ctrl+C to stop it.'; exec sudo docker run -it --rm --init --name juice-shop -p 127.0.0.1:3000:3000 bkimminich/juice-shop:latest"
  want bloodhound && launcher bloodhound "c='sudo docker compose -f /opt/bloodhound/docker-compose.yml'
if [ \"\$1\" = stop ]; then exec \$c stop; fi
\$c up -d && echo 'Open http://127.0.0.1:8080. To stop it: bloodhound stop' && echo \"The first password is in: \$c logs bloodhound\""
  want mobsf && launcher mobsf "echo 'Open http://127.0.0.1:8000 once it has started. Press Ctrl+C to stop it.'; exec sudo docker run -it --rm -p 127.0.0.1:8000:8000 opensecurity/mobile-security-framework-mobsf:latest"
  return 0
}

wait_pkgs() { [ -z "$LAB_WAIT_PKG" ] || until [ -e $PKG_DONE ]; do sleep 2; done; }
user_part() {
  [ "$(id -u)" != 0 ] || { echo "Run this part without sudo."; exit 1; }
  mkdir -p "$STATE"/{api,logs,running,tmp,versions} "$BIN" "$TOOLS" "$LISTS" "$HOME/go/bin"
  exec 9> "$STATE/lock"; flock -n 9 || { echo "The setup is already running."; exit 1; }
  rm -rf "$STATE"/tmp/* "$STATE"/running/*; : > "$STATE/status"; echo "START $(date '+%F %T')" >> "$STATE/status"
  export PATH="$BIN:$HOME/.local/go/bin:$HOME/go/bin:$PATH"
  # A small Arch install has what the first downloads need only after the packages go in
  local t; for t in wget curl python3 unzip xz jq git tar; do command -v $t > /dev/null || { wait_pkgs; break; }; done
  run own-copy own_copy
  run shell-path shell_path
  run sandbox sandbox_command
  want pwndbg && run pwndbg pwndbg_setup

  # Their makers' own downloads. The ones that don't need a package from pacman start right away.
  ( POOL=8
    bg safe-chain   safe_chain
    want_go           && bg go go_
    want titus        && bg titus titus
    want foundry      && bg foundry foundry
    want cyberchef    && bg cyberchef release cyberchef gchq/CyberChef "\.zip$" cyberchef_
    want pphack       && bg pphack release pphack edoardottt/pphack "^pphack_[0-9.]+_linux_$GOARCH\.zip$" bins pphack
    want sj           && bg sj release sj BishopFox/sj "^sj_Linux_$UARCH\.tar\.gz$" bins sj
    want cloudfox     && bg cloudfox release cloudfox BishopFox/cloudfox "^cloudfox-linux-$GOARCH\.zip$" bins cloudfox
    want traitor      && { bg traitor-amd64 release traitor-amd64 liamg/traitor "^traitor-amd64$" raw "$TOOLS/traitor/traitor-amd64"
                           bg traitor-386   release traitor-386   liamg/traitor "^traitor-386$"   raw "$TOOLS/traitor/traitor-386"; }
    want claude-code  && bg claude-code claude_code
    want codex        && bg codex release codex openai/codex "^codex-$UARCH-unknown-linux-musl\.tar\.gz$" bins "codex-$UARCH-unknown-linux-musl:codex"
    want pi           && bg pi pi_bolt
    want fourfold     && bg fourfold fourfold
    want cloudflare-audit && bg cloudflare-audit clone $GH/cloudflare/security-audit-skill "$TOOLS/security-audit-skill"
    if want promptfoo; then ( run node node_; run promptfoo promptfoo ) & fi
    wait ) &
  local downloads=$!

  # Python tools, each in its own space
  ( wait_pkgs; export POOL=4
    if want_py; then
    run pip pip_setup
    want git-dumper    && run git-dumper pip_tool git-dumper    # one at a time, so pipx can set itself up
    want reset-tolkien && bg reset-tolkien pip_tool reset-tolkien
    want schemathesis  && bg schemathesis pip_tool schemathesis
    want slither       && bg slither-analyzer pip_tool slither-analyzer
    want frida         && bg frida-tools pip_tool frida-tools
    want hermes-dec    && bg hermes-dec pip_tool hermes-dec
    # Their makers say to use the repo, or the version on PyPI is months behind it
    want gato-x        && bg gato-x pip_repo gato-x AdnaneKhan/gato-x
    want aura-inspector && bg aura-inspector pip_repo aura-inspector google/aura-inspector
    want manspider     && bg manspider pip_repo manspider blacklanternsecurity/MANSPIDER
    if want ghidra-mcp; then run ghidra-mcp ghidra_mcp; fi
    fi
    wait ) &

  # Tools that run from their own folder
  ( POOL=4; if want_py; then until grep -qE '^(OK|FAILED) pip ' "$STATE/status"; do sleep 1; done; fi
    want supplyshark   && bg supplyshark venv_tool supplyshark haccer/supplyshark supplyshark.py
    want phpggc        && bg phpggc phpggc
    want blutter       && bg blutter blutter
    want semgrep       && bg semgrep-rules semgrep_rules
    want lse           && bg lse lse
    want frida-scripts && bg frida-scripts clone $GH/httptoolkit/frida-interception-and-unpinning "$TOOLS/frida-interception-and-unpinning"
    wait ) &

  # Tools that are built here. Two lanes, one at a time in each, so a small machine doesn't run out of memory.
  wait_for() { until grep -qE "^(OK|FAILED) $1 " "$STATE/status"; do sleep 1; done; }
  mkdir -p "$CACHE/tmp"
  ( export TMPDIR=$CACHE/tmp
    want heimdall && run heimdall rust_tool Jon-Becker/heimdall-rs heimdall-cli
    want firepwn  && run firepwn firepwn ) &
  local others=$!
  [ -z "$LOW" ] || wait $others
  ( export TMPDIR=$CACHE/tmp; if want_go; then wait_for go
    export GOGC=50 GOFLAGS="-p=$([ -n "$LOW" ] && echo 1 || echo 3) -modcacherw" GOMODCACHE=$CACHE/gomod GOCACHE=$CACHE/go
    want jsluice        && run jsluice go_tool BishopFox/jsluice/cmd/jsluice@latest
    want snowpick       && run snowpick go_tool BishopFox/snowpick@latest
    want vespasian      && run vespasian go_tool praetorian-inc/vespasian/cmd/vespasian@HEAD
    want katana         && run katana go_tool projectdiscovery/katana/cmd/katana@HEAD
    want interactsh     && run interactsh go_tool projectdiscovery/interactsh/cmd/interactsh-client@HEAD
    want hakoriginfinder && run hakoriginfinder go_tool hakluke/hakoriginfinder@latest
    want surf           && run surf go_tool assetnote/surf/cmd/surf@latest
    want hadrian        && run hadrian hadrian; fi ) &
  local gotools=$!

  wait $downloads

  # The biggest downloads, while the tools are being built
  ( POOL=3
    want assetnote    && bg assetnote assetnote
    want defihacklabs && bg defihacklabs defihacklabs
    if want nuclei; then wait_pkgs; bg nuclei-templates nuclei_templates; fi
    wait ) &
  wait $others $gotools; rm -rf "$CACHE"
  wait

  run safe-chain-on safe_chain_on
  check_tools
  write_report
  echo "ALL-DONE $(date '+%F %T')" >> "$STATE/status"
}

# ---------------------------------------------------------------------------
# The athena-lab command
# ---------------------------------------------------------------------------

whole() { [ -e "$1/setup.sh" ] && [ -e "$1/README.md" ]; }
get_repo() {     # puts the newest version of this repo in $REPO. If anything goes wrong, the one that's there stays.
  local t; mkdir -p "$STATE"; t=$(mktemp -d "$STATE/new.XXXX")
  if fetch "$REPO_URL/archive/refs/heads/main.tar.gz" "$t/repo.tar.gz" && mkdir "$t/repo" &&
     tar -xzf "$t/repo.tar.gz" -C "$t/repo" --strip-components=1 && whole "$t/repo" && bash -n "$t/repo/setup.sh"
  then rm -rf "$REPO"; mv "$t/repo" "$REPO"; rm -rf "$t"; else rm -rf "$t"; return 1; fi
}
own_copy() {     # keeps a copy of this repo, so the athena-lab command works without the folder it came in
  local from=${SELF%/*} f; [ "$from" != "$REPO" ] || return 0
  if whole "$from"; then
    rm -rf "$REPO"; mkdir -p "$REPO"
    for f in setup.sh README.md AGENTS.md LICENSE NOTICE licenses; do [ ! -e "$from/$f" ] || cp -R "$from/$f" "$REPO/"; done
  else get_repo || { mkdir -p "$REPO"; cp "$SELF" "$REPO/setup.sh"; }; fi      # only the script is here, so the rest gets downloaded
}

lab() {          # the athena-lab command
  local cmd=${1:-help}; [ $# = 0 ] || shift
  [ "$(id -u)" != 0 ] || { echo "Run it without sudo. It asks for your password when it needs it."; exit 1; }
  cd ~ || exit 1
  case $cmd in
    upgrade|update|add)
      if [ $cmd = add ]; then
        [ $# != 0 ] || { echo "Say what to add, like: athena-lab add ai"; echo "Packs: recon, web, code, exploit, passwords, networks, cloud, reversing, contracts, ai, utilities, all."; echo "You can also name one tool, like pi, claude-code or ffuf, or a BlackArch package."; exit 1; }
        local a args=()
        for a in "$@"; do
          if is_tool_or_pack "$a"; then args+=(--with "$a"); else args+=(--extra "$a"); fi
        done
        set -- "${args[@]}"
      else set --; fi
      if [ -e "$STATE/lock" ] && ! flock -n "$STATE/lock" true; then echo "It's already running."; follow; return; fi
      echo "Getting the newest setup."
      get_repo 2>/dev/null || { echo "It didn't download properly, so nothing changed. Check your internet connection and try again."; exit 1; }
      exec bash "$REPO/setup.sh" "$@" ;;
    status) exec bash "$SELF" --status ;;
    info)   cat "$LAB" 2>/dev/null || { echo "The setup hasn't finished yet. See how far it is with: athena-lab status"; exit 1; } ;;
    guide)  # for the user's AI agent: what to do, what each add-on is, and what was picked
      echo "Help the user with their AI add-ons. LAB.md and the AI section of README.md are included below."; echo
      sed -n '/^## Adding AI add-ons/,/^## Changing/{/^## Changing/!p;}' "$REPO/AGENTS.md"
      echo "# From README.md"; echo; sed -n '/^## AI$/,/^## Wordlists/{/^## Wordlists/!p;}' "$REPO/README.md"
      echo "# LAB.md"; echo; cat "$LAB" 2>/dev/null || echo "The setup hasn't finished yet." ;;
    help|-h|--help) lab_help ;;
    *) echo "There's no '$cmd'."; echo; lab_help; exit 1 ;;
  esac
}
lab_help() {
  cat <<'E'
athena-lab upgrade        Update everything, with the choices you already made
athena-lab add ai         Add a pack, a tool or a BlackArch package
athena-lab info           What's installed, and how to use it
athena-lab status         What worked and what failed
athena-lab guide          Instructions for your AI agent, to connect your AI add-ons
E
}

# ---------------------------------------------------------------------------
# Results
# ---------------------------------------------------------------------------

check_tools() {  # opens every command line tool's help, to be sure it really starts
  local cat key name action rest dir; dir=$(mktemp -d); : > "$STATE/logs/check.log"
  export PATH="$BIN:$HOME/go/bin:$PATH"
  while IFS='|' read -r cat key name action rest; do
    want "$key" || continue
    case $action in
      "help "*) action=${action#help } ;;
      "run msfconsole") action="msfconsole --version" ;;
      "run sliver-server") action="sliver-server --help" ;;
      "run tmux") action="tmux -V" ;;
      "app wireshark") action="wireshark --version" ;;
      "app jadx-gui") action="jadx --version" ;;
      *) continue ;;
    esac
    while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait -n; done
    ( cd "$dir"; out=$(eval "timeout 90 $action" < /dev/null 2>&1); rc=$?
      if [ $rc = 124 ] || [ $rc = 126 ] || [ $rc = 127 ] || [ -z "$out" ] ||
         grep -qE 'Traceback \(most|ModuleNotFoundError|cannot open shared object|Exec format error' <<< "$out"; then
        echo "FAILED check: $name doesn't start" >> "$STATE/status"
        printf '== %s (exit %s)\n%s\n' "$name" $rc "$(tail -5 <<< "$out")" >> "$STATE/logs/check.log"
      else echo "OK check: $name" >> "$STATE/status"; fi ) &
  done < <(catalog)
  wait; rm -rf "$dir"
  if [ -n "$LAB_WAIT_PKG" ] || [ -e /usr/local/bin/athena-lab ]; then      # only the part with sudo adds it
    if /usr/local/bin/athena-lab help 2>&1 | grep -q 'athena-lab upgrade'
    then echo "OK check: athena-lab" >> "$STATE/status"; else echo "FAILED check: athena-lab doesn't start" >> "$STATE/status"; fi
  fi
  # that the sandbox really hides the home folder and the internet
  dir=$TOOLS/.sandbox-check; mkdir -p "$dir"
  out=$(cd "$dir" && "$BIN/sandbox" bash -c 'ls -A ~; tail -n +3 /proc/net/dev | grep -v lo:; echo done' 2>&1); rmdir "$dir"
  if [ "$out" = $'tools\ndone' ]; then echo "OK check: sandbox hides your files" >> "$STATE/status"
  else echo "FAILED check: sandbox doesn't hide your files" >> "$STATE/status"; printf '== sandbox\n%s\n' "$out" >> "$STATE/logs/check.log"; fi
}

show_status() {
  local all; all=$(cat "$STATE/status" $SYS/status 2>/dev/null)
  echo "Worked: $(grep -c '^OK ' <<< "$all")   Failed: $(grep -c '^FAILED ' <<< "$all")"
  grep '^FAILED ' <<< "$all"
  if grep -q '^ALL-DONE' <<< "$all"; then echo "Finished."; else echo "Still running."; fi
}
ai_report() {   # what's left to do for the AI tools, since only the user can sign in to their agent
  local n t=; for n in promptfoo burp-mcp ghidra-mcp fourfold cloudflare-audit trailofbits; do ! want $n || t="$t $n"; done
  want pi || want claude-code || want codex || [ -n "$t" ] || return 0
  echo; echo "## AI"; echo
  if want pi; then
    echo "- Pi is installed with your pi-settings. Type \`pi-bolt\` in a terminal and sign in to a model provider; its extensions and skills are already there."
  fi
  if want claude-code; then
    echo "- Claude Code: type \`claude\` in a terminal and sign in with your Anthropic account."
  fi
  if want codex; then
    echo "- Codex: type \`codex\` in a terminal and sign in with your OpenAI account."
  fi
  [ -n "$t" ] || return 0
  echo "- To finish the add-ons below, paste this into your agent: \`Run \"athena-lab guide\", then finish my AI add-ons.\`"
  echo; echo "Add-ons picked:"; echo
  for n in $t; do case $n in
    promptfoo)        echo "- promptfoo: \`promptfoo --help\` in a terminal." ;;
    burp-mcp)         echo "- Burp MCP Server: add it from Burp's BApp Store. Nothing is downloaded yet." ;;
    ghidra-mcp)       echo "- Ghidra MCP: the extension is \`~/tools/ghidra-mcp/GhidraMCP.zip\`, and the agent's command is \`~/.local/bin/bridge-mcp-ghidra\`." ;;
    fourfold)         echo "- fourfold: open \`~/tools/fourfold\` in Claude Code. It only works there." ;;
    cloudflare-audit) echo "- Cloudflare security-audit-skill: downloaded to \`~/tools/security-audit-skill\`." ;;
    trailofbits)      echo "- Trail of Bits skills: your agent adds these from their own catalog." ;;
  esac; done
}
write_report() {   # "athena-lab info" shows it
  local old
  { echo "# My athena lab"; echo; echo "Last set up or updated: $(date '+%F %H:%M')"; echo
    echo "- Commands: \`~/.local/bin\` and \`~/go/bin\`. Tools: \`~/tools\`. Wordlists: \`~/wordlists\`."
    echo "- Update everything: \`athena-lab upgrade\`. Add something: \`athena-lab add\` and its name."
    echo "- The lab's packages come from pacman."
    want seclists && echo "- SecLists: \`/usr/share/seclists\`. PayloadsAllTheThings: \`/usr/share/payloadsallthethings\`. linPEAS and winPEAS: \`/usr/share/peass\`."
    [ -z "$EXTRA" ] || echo "- Extra BlackArch packages: ${EXTRA// /, }."
    want_any juice-shop bloodhound mobsf && echo "- Nothing runs until you start it: \`juice-shop\`, \`bloodhound\` or \`mobsf\`. Stop BloodHound with \`bloodhound stop\`, and the others with Ctrl+C."
    echo "- Wireshark can see your network once you've logged out and back in."
    echo "- Running an exploit you downloaded? Go into its folder and put \`sandbox\` in front of the command. See \`sandbox --help\`."
    [ ! -e "$STATE/safe-chain-on" ] || echo "- Safe Chain checks what you install with pip and npm for malware. Turn it off with \`safe-chain teardown\`, and back on with \`safe-chain setup\`."
    ai_report
    echo; echo "## Didn't install"; echo
    grep -h '^FAILED ' "$STATE/status" $SYS/status 2>/dev/null | sed 's/^FAILED /- /' | grep . || echo "Nothing. Everything worked."
    echo; echo "Logs: \`~/.athena-lab/logs\` and \`/var/log/athena-lab\`"
    echo; echo "## Versions"; echo
    for f in "$STATE"/versions/*; do echo "- ${f##*/}: $(cut -c1-40 "$f")"; done
    pipx list --short 2>/dev/null | sed 's/^/- /'
  } > "$LAB"
  for old in "$HOME/LAB.md" "$HOME/athena-lab/LAB.md" "${SELF%/*}/LAB.md"; do
    [ "$(head -1 "$old" 2>/dev/null)" != "# My athena lab" ] || rm "$old"
  done
}

screen_code() { cat <<'LAB_SCREEN'
# The setup's screen: the questions, then live progress. It only reads the files the setup writes, so it can't slow
# the install down or break it, and closing it changes nothing. "ask" prints the answers, "watch" shows the progress.
import io, math, os, re, select, shutil, signal, subprocess, sys, tarfile, termios, time, tty, urllib.request

STATE, SYS = os.environ["STATE"], os.environ["SYS"]
PICKS, EXTRA = os.environ.get("PICKS", "").split(), os.environ.get("EXTRA", "").split()
CATALOG = os.environ.get("CATALOG", "")
TRUE = os.environ.get("COLORTERM") in ("truecolor", "24bit") or "VTE_VERSION" in os.environ
STOPS = [(38, 139, 255), (124, 84, 255), (226, 70, 200), (255, 122, 70)]    # blue, violet, pink, orange
WHITE, SOFT, FAINT, TRACK, GOOD, BAD = (240, 240, 245), (178, 178, 192), (134, 134, 152), (70, 70, 86), (64, 206, 160), (255, 92, 92)
LOGO = ["█   █ ▄▀▀▀▄ ▄▀▀▀▀ █ ▄▀  █ █▄  █ ▄▀▀▀▀    █    ▄▀▀▀▄ █▀▀▀▄", "█▀▀▀█ █▀▀▀█ █     █▀▄   █ █ ▀▄█ █  ▀█    █    █▀▀▀█ █▀▀▀▄", "▀   ▀ ▀   ▀  ▀▀▀▀ ▀  ▀  ▀ ▀   ▀  ▀▀▀▀    ▀▀▀▀ ▀   ▀ ▀▀▀▀ "]
SPIN = "⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏"

# Every step, by what it's for. A number is about how many seconds it takes, when that's a lot, so the bar moves evenly.
# Only the steps the lab installs itself show here; the rest are the pacman packages, in "system-packages".
GROUPS = [
    ("System", "system-packages:180 safe-chain:20 safe-chain-on own-copy shell-path sandbox pip:6 go:8"),
    ("Recon", "katana:25 interactsh:15 hakoriginfinder surf:20"),
    ("Web", "pphack:6 firepwn:17 phpggc"),
    ("Code and secrets", "titus:3 git-dumper:8 gato-x:10 supplyshark:8 jsluice:12 semgrep-rules aura-inspector manspider reset-tolkien:15 schemathesis:9 sj snowpick vespasian:18 hadrian:8"),
    ("Office networks", "traitor-amd64 traitor-386"),
    ("Cloud", "cloudfox:6"),
    ("Computers", "lse defihacklabs:3"),
    ("Apps and phones", "pwndbg frida-tools:5 frida-scripts:5 hermes-dec blutter"),
    ("Crypto", "foundry:20 slither-analyzer:11 heimdall:110"),
    ("AI", "pi:14 claude-code:20 codex:20 node:6 promptfoo:45 ghidra-mcp:8 fourfold cloudflare-audit"),
    ("Lists", "assetnote:17 nuclei-templates:9 cyberchef"),
]
ALWAYS = {"system-packages", "safe-chain", "safe-chain-on", "own-copy", "shell-path", "sandbox"}
REQ = {"traitor-amd64": "traitor", "traitor-386": "traitor", "semgrep-rules": "semgrep", "node": "promptfoo", "slither-analyzer": "slither", "nuclei-templates": "nuclei", "frida-tools": "frida"}
GO = {"katana", "hakoriginfinder", "interactsh", "surf", "jsluice", "snowpick", "vespasian", "hadrian"}
PY = {"git-dumper", "reset-tolkien", "schemathesis", "slither", "frida", "hermes-dec", "gato-x", "aura-inspector", "manspider", "supplyshark", "ghidra-mcp"}
STEPS, TITLE = {}, {}
for title, names in GROUPS:
    for n in names.split():
        n, _, w = n.partition(":")
        if n not in ALWAYS:
            if n == "go" and not set(PICKS) & GO: continue
            if n == "pip" and not set(PICKS) & PY: continue
            if n not in ("go", "pip") and REQ.get(n, n) not in PICKS: continue
        STEPS[n], TITLE[n] = int(w or 2), title


def sgr(c, bold=False):
    if TRUE: k = "38;2;%d;%d;%d" % c
    else: k = "38;5;%d" % (16 + 36 * round(c[0] / 51) + 6 * round(c[1] / 51) + round(c[2] / 51))
    return f"\033[0;{'1;' if bold else ''}{k}m"
def blend(t, light=1.0):
    t = min(max(t, 0), 1) * (len(STOPS) - 1); i = min(int(t), len(STOPS) - 2); f = t - i
    return tuple(int((a + (b - a) * f) * light) for a, b in zip(STOPS[i], STOPS[i + 1]))
def paint(text_, start=0.0, end=1.0, bold=False):
    return "".join(sgr(blend(start + (end - start) * i / max(len(text_) - 1, 1)), bold) + ch for i, ch in enumerate(text_)) + "\033[0m"
def text(s, c=WHITE, bold=False): return sgr(c, bold) + s + "\033[0m"
def width(s): return len(re.sub(r"\033\[[0-9;]*m", "", s))
def pad(s, n): return s + " " * max(0, n - width(s))
def clock(s): return "%d:%02d" % divmod(int(max(s, 0)), 60)
def bar(part, w, start=0.0, end=1.0):
    full = part * w; out = ""
    for i in range(w): out += sgr(blend(start + (end - start) * i / max(w - 1, 1)) if i < full else TRACK) + ("━" if i + 0.5 < full or i >= full else "╸")
    return out + "\033[0m"

def wave(w, h, t, lit):
    """The lab's wallpaper in dots. Everything left of `lit` (0 to 1) is in color."""
    cells = [[0] * w for _ in range(h)]; dots = ((1, 8), (2, 16), (4, 32), (64, 128)); H = h * 4
    for line in range(7):
        depth = line / 6; top = H * (0.30 + 0.62 * depth); size = H * (0.13 + 0.14 * depth)
        for x in range(w * 2):
            y = int(top + size * (math.sin(x * 0.045 + line * 0.55 + t * 1.1) + 0.5 * math.sin(x * 0.021 - t * 0.7 + line)))
            if 0 <= y < H: cells[y // 4][x // 2] |= dots[y % 4][x % 2]
    rows = []
    for r, row in enumerate(cells):
        out, last = "", None
        for x, bits in enumerate(row):
            p = x / max(w - 1, 1)
            c = blend(p, 0.72 + 0.28 * r / max(h - 1, 1)) if p <= lit else (52, 52, 66)
            if bits and c != last: out += sgr(c); last = c
            out += chr(0x2800 + bits) if bits else " "
        rows.append(out + "\033[0m")
    return rows


class Screen:
    def __enter__(self):
        self.fd = os.open("/dev/tty", os.O_RDWR); self.old = termios.tcgetattr(self.fd); tty.setcbreak(self.fd)
        self.out = os.fdopen(os.dup(self.fd), "w", encoding="utf-8"); self.put("\033[?1049h\033[?25l\033[2J")
        signal.signal(signal.SIGTERM, lambda *_: sys.exit(1)); signal.signal(signal.SIGHUP, lambda *_: sys.exit(1))
        return self
    def __exit__(self, *_):
        self.put("\033[0m\033[?25h\033[?1049l"); termios.tcsetattr(self.fd, termios.TCSADRAIN, self.old)
    def put(self, s): self.out.write(s); self.out.flush()
    def size(self): s = os.get_terminal_size(self.fd); return s.columns, s.lines
    def draw(self, rows):
        w, h = self.size(); rows = rows[:h]
        self.put("\033[?2026h\033[H" + "\r\n".join(r + "\033[0m\033[K" for r in rows) + "\033[J\033[?2026l")
    def key(self, wait):
        if not select.select([self.fd], [], [], wait)[0]: return ""
        k = os.read(self.fd, 16).decode(errors="ignore")
        return {"\033[A": "up", "\033OA": "up", "\033[B": "down", "\033OB": "down", "\033[C": "right", "\033OC": "right",
                "\033[D": "left", "\033OD": "left", "\t": "tab", "\r": "enter", "\n": "enter", " ": "space",
                "\033": "esc", "\x7f": "backspace", "\b": "backspace"}.get(k, k)

def frame(w): return min(w - 4, 120)
def top(w, t, lit, right=("", ""), h=4):
    W = frame(w); L = "  "; rows = [""]
    for i, l in enumerate(LOGO):
        r = right[i] if i < len(right) and width(l) + width(right[i]) < W else ""; rows.append(L + pad(paint(l), W - width(r)) + r)
    return rows + [L + r for r in wave(W, h, t, lit)]


# --- the questions -----------------------------------------------------------------------------------------------
def read_catalog():
    rows = []
    try: lines = open(CATALOG).read().splitlines()
    except OSError: lines = []
    for line in lines:
        if not line or line.startswith("area|"): continue
        p = line.split("|")
        if len(p) < 6: continue
        rows.append({"area": p[0], "key": p[1], "name": p[2], "action": p[3], "desc": p[4], "pkg": p[5]})
    return rows

CAT = read_catalog()
AREAS, ADDONS, AGENTS = [], [], []
for r in CAT:
    if r["area"] == "AI": AGENTS.append(r)
    elif r["area"] == "AI add-ons": ADDONS.append(r)
    elif r["area"] not in AREAS: AREAS.append(r["area"])
def keys_of(area): return [r["key"] for r in CAT if r["area"] == area]

LAB_BY_PKG = {r["pkg"]: r["key"] for r in CAT if r["pkg"]}    # a BlackArch package that is already one of the lab's tools

_blackarch = None
def blackarch_index():
    """{package: [groups]} for the BlackArch repository, from pacman or from its own database."""
    global _blackarch
    if _blackarch is not None: return _blackarch
    idx = {}
    try:
        out = subprocess.run(["pacman", "-Sgg"], capture_output=True, text=True, timeout=60)
        if out.returncode == 0:
            for line in out.stdout.splitlines():
                p = line.split()
                if len(p) >= 2 and (p[0] == "blackarch" or p[0].startswith("blackarch-")):
                    idx.setdefault(p[1], []).append(p[0])
    except (OSError, subprocess.SubprocessError): pass
    if not idx:      # the repository isn't set up yet, so read its package list from BlackArch's download page
        try:
            data = urllib.request.urlopen("https://blackarch.org/blackarch/blackarch/os/x86_64/blackarch.db", timeout=60).read()
            with tarfile.open(fileobj=io.BytesIO(data)) as t:
                for m in t.getmembers():
                    if not m.isfile(): continue
                    parts_ = m.name.strip("/").split("/")
                    if parts_[-1] != "desc": continue
                    lines = t.extractfile(m).read().decode(errors="replace").splitlines()
                    name = lines[lines.index("%NAME%") + 1].strip() if "%NAME%" in lines else parts_[0].rsplit("-", 2)[0]
                    groups_ = []
                    if "%GROUPS%" in lines:
                        i = lines.index("%GROUPS%") + 1
                        while i < len(lines) and lines[i].strip(): groups_.append(lines[i].strip()); i += 1
                    idx[name] = groups_
        except Exception: pass
    _blackarch = idx
    return _blackarch

CHIP = {"webapp": "web", "exploitation": "exploit", "cracker": "cracking", "defensive": "defense",
        "code-audit": "code audit", "anti-forensic": "anti forensic", "threat-model": "threat model"}
_cats = None
def blackarch_cats():
    """[(name, packages)]: ("all", everything) first, then BlackArch's groups, biggest first."""
    global _cats
    if _cats is not None: return _cats
    idx = blackarch_index()
    by = {}
    for pkg, groups_ in idx.items():
        for g in groups_:
            if g.startswith("blackarch-") and g[10:] != "reocn": by.setdefault(g[10:], set()).add(pkg)
    out = sorted(by.items(), key=lambda kv: (-len(kv[1]), kv[0]))
    _cats = [("all", set(idx))] + out
    return _cats

def chip_bar(cats, cat_i, W):
    labels = [("all" if n == "all" else CHIP.get(n, n)) + f" {len(s)}" for n, s in cats]
    room = max(12, W - 8)
    start = 0
    while start < cat_i and len("  ".join(labels[start:cat_i + 1])) > room: start += 1
    end = cat_i + 1
    while end < len(labels) and len("  ".join(labels[start:end + 1])) <= room: end += 1
    parts = [(sgr(blend(0.35), True) + "[" + labels[i] + "]" + "\033[0m" if i == cat_i else text(labels[i], SOFT)) for i in range(start, end)]
    return (" ‹ " if start else "   ") + "  ".join(parts) + (" ›" if end < len(labels) else "")

def draw_choices(w, W, h, t, q, items, at, note):
    body = []
    for i, (name, about) in enumerate(items):
        me = i == at; edge = sgr(blend(i / max(len(items) - 1, 1) * 0.8)) + ("▌ " if me else "  ")
        body += ["  " + edge + text(name, WHITE if me else SOFT, me), "  " + edge + text(about[:W - 4], SOFT if me else FAINT), ""]
    return top(w, t, min(1, t / 0.9), h=min(8, max(2, h - 20))) + ["", "  " + text(q, WHITE, True), ""] + body + ["", "  " + text(note[:W], FAINT)]

def draw_checks(w, W, h, t, q, items, state_of, at, note):
    """items: (key, name, about). state_of(key): True when picked."""
    on = sum(1 for it in items if state_of(it[0]))
    room = max(3, h - 16); show = min(len(items), room)
    first = min(max(0, at - show + 1), max(0, len(items) - show))
    body = ["  " + pad(text(q, WHITE, True), W - 12) + text("%10s" % (f"{on} picked" if on else ""), SOFT), ""]
    for i, (key, name, about) in list(enumerate(items))[first:first + show]:
        me = i == at; c = blend(i / max(len(items) - 1, 1) * 0.8)
        body.append("  " + sgr(c) + ("▌ " if me else "  ") + (sgr(c) + "● " if state_of(key) else text("○ ", FAINT)) + pad(text(name, WHITE if me or state_of(key) else SOFT, me), 18) + text(about[:W - 24], SOFT if me else FAINT))
    return top(w, t, min(1, t / 0.9), h=min(8, max(2, h - 20))) + [""] + body + ["", "  " + text(note[:W], FAINT)]

def draw_adv_areas(w, W, h, t, q, rows_, at, note):
    body = ["  " + pad(text(q, WHITE, True), W - 12), ""]
    room = max(3, h - 15); show = min(len(rows_), room)
    first = min(max(0, at - show + 1), max(0, len(rows_) - show))
    for i, (area, on, total) in list(enumerate(rows_))[first:first + show]:
        me = i == at; c = blend(i / max(len(rows_) - 1, 1) * 0.8)
        mark = text("● ", GOOD) if on == total and total else (text("◐ ", GOOD) if on else text("○ ", FAINT))
        body.append("  " + sgr(c) + ("▌ " if me else "  ") + mark + pad(text(area, WHITE if me else SOFT, me), 24) + text(f"{on:>2}/{total:<2}", SOFT if on else FAINT))
    return top(w, t, min(1, t / 0.9), h=min(8, max(2, h - 20))) + [""] + body + ["", "  " + text(note[:W], FAINT)]

def draw_adv_list(w, W, h, t, q, items, picked, at, note):
    """at 0 is the All button, 1 the None button, 2.. are the tools"""
    all_on = all(r["key"] in picked for r in items)
    btn_all = (text(" All ", WHITE, True) if at == 0 else text(" All ", SOFT))
    btn_none = (text(" None ", WHITE, True) if at == 1 else text(" None ", SOFT))
    head = "  " + (sgr(blend(0.2), True) + "▌" + "\033[0m " if at == 0 else "  ") + btn_all + "   " + (sgr(blend(0.2), True) + "▌" + "\033[0m " if at == 1 else "  ") + btn_none
    head += text("      " + ("all on" if all_on else f"{sum(r['key'] in picked for r in items)} of {len(items)}"), SOFT)
    body = [head, "", "  " + pad(text(q, WHITE, True), W - 12), ""]
    room = max(3, h - 16); show = min(len(items), room)
    first = min(max(0, max(at - 2, 0) - show + 1), max(0, len(items) - show))
    for i, r in list(enumerate(items))[first:first + show]:
        me = i + 2 == at; c = blend(i / max(len(items) - 1, 1) * 0.8); on = r["key"] in picked
        body.append("  " + sgr(c) + ("▌ " if me else "  ") + (sgr(c) + "● " if on else text("○ ", FAINT)) + pad(text(r["name"], WHITE if me or on else SOFT, me), 22) + text(r["desc"][:W - 30], SOFT if me else FAINT))
    rows = top(w, t, min(1, t / 0.9), h=min(8, max(2, h - 20))) + [""] + body + ["", "  " + text(note[:W], FAINT)]
    return rows

def draw_extra(w, W, h, t, query, cats, cat_i, results, picked, extra, at, note, total):
    on = f"{len(picked)} picked, {len(extra)} extra" if picked or extra else ""
    box = "  " + text("Search: ", SOFT) + text(query or "", WHITE, True) + text("▏", FAINT) + text("   %s of %d" % (len(results), total), FAINT)
    body = ["  " + pad(text("Extra packages from BlackArch, and the AI add-ons", WHITE, True), W - 24) + text("%20s" % on, SOFT),
            "", "  " + chip_bar(cats, cat_i, W), "", box, ""]
    room = max(3, h - 18); show = min(len(results), room)
    first = min(max(0, at - show + 1), max(0, len(results) - show))
    for i, (kind, key, name, about) in list(enumerate(results))[first:first + show]:
        me = i == at; c = blend(i / max(len(results) - 1, 1) * 0.8)
        is_on = key in picked if kind == "addon" else (LAB_BY_PKG[key] in picked if key in LAB_BY_PKG else key in extra)
        col = GOOD if about == "lab" else (SOFT if me else FAINT)
        body.append("  " + sgr(c) + ("▌ " if me else "  ") + (sgr(c) + "● " if is_on else text("○ ", FAINT)) + pad(text(name, WHITE if me or is_on else SOFT, me), 28) + text(about[:W - 34], col))
    if not results:
        body.append("  " + text("Nothing matches. Delete some letters, or try another area." if query else "No packages here.", FAINT))
    return top(w, t, min(1, t / 0.9), h=min(8, max(2, h - 20))) + [""] + body + ["", "  " + text(note[:W], FAINT)]


def ask():
    picked = {k for k in PICKS if k}
    extra = {k for k in EXTRA if k}
    page, at, came = "mode", 0, "mode"
    query, adv_area, adv_at, cat_i, cats = "", AREAS[0] if AREAS else "", 0, 0, None
    t0 = time.time()
    def area_on(a): return all(k in picked for k in keys_of(a))
    def area_some(a): return any(k in picked for k in keys_of(a))
    with Screen() as s:
        while True:
            w, h = s.size(); t = time.time() - t0; W = frame(w)
            results = []
            # ------------------------------------------------ pages
            if page == "mode":
                items = [("Auto", "Everything, or the areas you choose. Then pick your AI agents."),
                         ("Advanced", "Pick each tool, area by area. All and None buttons at the top of every area."),
                         ("Extra", "Add packages from the BlackArch repository that the lab doesn't install itself.")]
                rows = draw_choices(w, W, h, t, "How should I set it up?", items, at, "↑ ↓ to move   Enter to pick   q to quit")
            elif page == "auto_areas":
                items = [("All areas", "Every tool the lab installs: Recon to Smart Contracts."),
                         ("Choose areas", "Pick the areas you want, and get everything in them.")]
                rows = draw_choices(w, W, h, t, "How much of the lab?", items, at, "↑ ↓ to move   Enter to pick   Esc to go back")
            elif page == "areas":
                items = [(a, a, f"{len(keys_of(a))} tools") for a in AREAS]
                rows = draw_checks(w, W, h, t, "Pick the areas", items, lambda a: area_some(a), at, "Space to pick an area   a for all   Enter when you're done   Esc to go back")
            elif page == "auto_ai":
                items = [(r["key"], r["name"], r["desc"]) for r in AGENTS]
                rows = draw_checks(w, W, h, t, "Which AI agents?", items, lambda k: k in picked, at, "Space to pick   Enter when you're done   Esc to go back")
            elif page == "adv_areas":
                rows_ = [(a, sum(k in picked for k in keys_of(a)), len(keys_of(a))) for a in AREAS] + [("✔ Done", 0, 0)]
                rows = draw_adv_areas(w, W, h, t, "Choose an area to pick its tools", rows_, at, "↑ ↓ to move   Space toggles a whole area   Enter opens it   Esc to go back")
            elif page == "adv_list":
                items = [r for r in CAT if r["area"] == adv_area]
                rows = draw_adv_list(w, W, h, t, adv_area, items, picked, at, "↑ ↓ to move   Space to pick   Enter on All/None applies   Esc goes back")
            elif page == "extra_offer":
                items = [("No", "Just the lab's tools."), ("Yes, search packages", "Browse BlackArch's areas, its package list and the AI add-ons.")]
                rows = draw_choices(w, W, h, t, "Add extra packages?", items, at, "↑ ↓ to move   Enter to pick   Esc to go back")
            elif page == "extra":
                if cats is None: cats = blackarch_cats()
                pool = cats[cat_i][1]; q = query.lower(); idx_ = blackarch_index()
                results = []
                if cat_i == 0:      # the AI add-ons are not in BlackArch's groups
                    results = [("addon", r["key"], r["name"], r["desc"]) for r in ADDONS if q in (r["name"] + " " + r["desc"]).lower()]
                for p in sorted(pool):
                    if q not in p.lower(): continue
                    if p in LAB_BY_PKG: about = "lab"
                    else:
                        g = [CHIP.get(x[10:], x[10:]) for x in idx_.get(p, []) if x.startswith("blackarch-")]
                        about = ", ".join(g) or "BlackArch"
                    results.append(("pkg", p, p, about))
                rows = draw_extra(w, W, h, t, query, cats, cat_i, results, picked, extra, at, "Type to search   ← → change the area   Space to pick   Enter when you're done   Esc to go back", len(pool))
            s.draw(rows); k = s.key(0.07)

            if page == "extra":      # the search box takes the letters
                if k in ("left", "right", "tab"):
                    cat_i = (cat_i + (-1 if k == "left" else 1)) % len(cats); at = 0
                elif k in ("up", "down"):
                    at = max(0, min(len(results) - 1, at + (1 if k == "down" else -1))) if results else 0
                elif k == "space":
                    if results:
                        kind, key = results[at][0], results[at][1]
                        if kind == "addon": picked ^= {key}
                        elif key in LAB_BY_PKG: picked ^= {LAB_BY_PKG[key]}
                        else: extra ^= {key}
                elif k == "enter":
                    return picked, extra
                elif k == "esc":
                    page, at, query = came or "mode", 0, ""
                elif k == "backspace":
                    query = query[:-1]; at = 0
                elif k and len(k) <= 4 and k not in ("up", "down", "left", "right", "tab") and all(32 <= ord(ch) < 127 for ch in k):
                    query += k; at = 0
                continue

            n = len(rows_) if page == "adv_areas" else (len(results) if page == "extra" else len(items))
            if page == "adv_list": n = len(items) + 2
            if k in ("up", "k"): at = (at - 1) % max(n, 1)
            elif k in ("down", "j", "tab"): at = (at + 1) % max(n, 1)
            elif k == "q": return None
            elif k == "esc":
                if page == "areas": page, at = "auto_areas", 0
                elif page == "auto_ai": page, at = "areas", 0
                elif page == "adv_list": page, at = "adv_areas", max(0, AREAS.index(adv_area))
                elif page == "adv_areas": page, at = "mode", 0
                elif page == "extra_offer": page, at = came or "mode", 0
                elif page == "auto_areas": page, at = "mode", 0
            elif k == "space":
                if page == "areas":
                    keys_ = keys_of(AREAS[at])
                    if all(x in picked for x in keys_): picked -= set(keys_)
                    else: picked |= set(keys_)
                elif page == "auto_ai":
                    picked ^= {AGENTS[at]["key"]}
                elif page == "adv_areas" and at < len(AREAS):
                    keys_ = keys_of(AREAS[at])
                    if all(x in picked for x in keys_): picked -= set(keys_)
                    else: picked |= set(keys_)
                elif page == "adv_list" and at >= 2:
                    picked ^= {items[at - 2]["key"]}
            elif k == "a":
                if page == "areas":
                    allk = {k_ for a in AREAS for k_ in keys_of(a)}
                    picked = (picked - allk) if all(x in picked for x in allk) else (picked | allk)
                elif page == "auto_ai":
                    allk = {r["key"] for r in AGENTS}
                    picked = (picked - allk) if allk <= picked else (picked | allk)
            elif k == "left" and page == "adv_list": at = 0 if at != 0 else 1
            elif k == "right" and page == "adv_list": at = 1 if at != 1 else 0
            elif k == "enter":
                if page == "mode":
                    if at == 0: page, at = "auto_areas", 0
                    elif at == 1: page, at = "adv_areas", 0
                    else: page, at, query, came, cat_i = "extra", 0, "", "mode", 0
                elif page == "auto_areas":
                    if at == 0: picked = {r["key"] for r in CAT if r["area"] not in ("AI", "AI add-ons")}; page, at = "auto_ai", 0
                    else: page, at = "areas", 0
                elif page == "areas": page, at = "auto_ai", 0
                elif page == "auto_ai": page, at, came = "extra_offer", 0, "auto_ai"
                elif page == "adv_areas":
                    if at >= len(AREAS): page, at, came = "extra_offer", 0, "adv_areas"
                    else:
                        adv_area = AREAS[at]; page, at = "adv_list", 0
                elif page == "adv_list":
                    if at == 0: picked |= {r["key"] for r in items}
                    elif at == 1: picked -= {r["key"] for r in items}
                    else: page, at = "adv_areas", max(0, AREAS.index(adv_area))
                elif page == "extra_offer":
                    if at == 0: return picked, extra
                    page, at, query, came, cat_i = "extra", 0, "", "extra_offer", 0


# --- live progress -----------------------------------------------------------------------------------------------
def read(p):
    try: return open(p, errors="replace").read()
    except OSError: return ""
def busy():
    now, out = time.time(), []
    for d in (STATE, SYS):
        try: out += [(e.stat().st_mtime, e.name, d) for e in os.scandir(d + "/running")]
        except OSError: pass
    return sorted(out)

class Work:
    def look(self):
        self.lines = [l for l in (read(SYS + "/status") + read(STATE + "/status")).splitlines() if l]
        self.done, self.bad, self.checks = {}, [], 0
        for l in self.lines:
            a = l.split(None, 1)
            if a[0] in ("OK", "FAILED") and len(a) > 1:
                if a[1].startswith("check: "): self.checks += 1; name = a[1]
                else: name = a[1].split()[0].rstrip(":"); self.done[name] = a[0] == "OK"
                if a[0] == "FAILED": self.bad.append(re.sub(r" \d+s$", "", a[1]))
        self.busy = busy(); self.over = any(l.startswith("ALL-DONE") for l in self.lines)
        m = re.search(r"^START (.+)$", "\n".join(self.lines), re.M)
        self.start = time.mktime(time.strptime(m[1], "%Y-%m-%d %H:%M:%S")) if m else time.time()
        self.part = {}
        for at, n, _ in self.busy:
            if n not in STEPS: continue
            self.part[n] = 0.92 * (1 - math.exp(-(time.time() - at) / STEPS[n]))
        total = sum(STEPS.values()); got = sum(w * (1 if n in self.done else self.part.get(n, 0)) for n, w in STEPS.items())
        self.share = 1 if self.over else 0.99 * got / total
        return self
    def group(self, title):
        names = [n for n in STEPS if TITLE[n] == title]; got = [n for n in names if n in self.done]
        w = sum(STEPS[n] for n in names); p = sum(STEPS[n] * (1 if n in self.done else self.part.get(n, 0)) for n in names)
        return p / w if w else 1, len(got), len(names), any(not self.done[n] for n in got)

def log_tail(work, n, w):
    for _, name, d in reversed(work.busy):
        l = [re.sub(r"\033\[[0-9;?]*[A-Za-z]|[\x00-\x08\x0b-\x1f]", "", x) for x in read(f"{d}/{'logs/' if d == STATE else ''}{name}.log")[-6000:].splitlines()]
        l = [x for x in l if x.strip()]
        if l: return [text(name, SOFT, True)] + [text(x[:w], FAINT) for x in l[-(n - 1):]]
    return [text("Nothing to show yet.", FAINT)]

def watch():
    shown, log, t0, work, seen = 0.0, False, time.time(), Work().look(), 0
    with Screen() as s:
        while True:
            now = time.time(); w, h = s.size(); W = frame(w)
            if now - seen > 0.4: work.look(); seen = now
            shown += (work.share - shown) * 0.18
            if work.over and work.share - shown < 0.002: break
            names = [g for g, _ in GROUPS if any(TITLE[n] == g for n in STEPS)]; half = (len(names) + 1) // 2
            done = sum(n in work.done for n in STEPS); pct = "%d%%" % (shown * 100)
            fail = text(f"{len(work.bad)} failed  ", BAD) if work.bad else ""
            tall = max(0, min(9, h - 23))
            rows = top(w, now - t0, shown, (paint(pct, shown, shown, True), text(clock(now - work.start), SOFT), fail + text(f"{done} of {len(STEPS)}", SOFT)), tall)
            rows += ["  " + bar(shown, W), ""]
            room = h - len(rows) - half - 3
            two = W >= 70; col = (W - 4) // 2 if two else W
            def line(g):
                p, a, b, bad = work.group(g); i = names.index(g) / max(len(names) - 1, 1); full = a == b
                mark = text("✗ " if bad else "✓ ", BAD if bad else GOOD) if full else "  "
                return mark + pad(text(g, WHITE if 0 < p < 1 else SOFT), 18) + bar(p, max(col - 27, 6), i * 0.7, i * 0.7 + 0.3) + text(f" {a:>2}/{b:<2}", SOFT if a else FAINT)
            if two:
                for i in range(half): rows.append("  " + pad(line(names[i]), col + 4) + (line(names[i + half]) if i + half < len(names) else ""))
            else: rows += ["  " + line(g) for g in names]; room -= len(names) - half
            rows.append("")
            if room > 0:
                live = []
                for at, n, _ in work.busy[-room * 2:] if not log else []:
                    what = n.replace("peass-", "")
                    age = int(now - at); live.append(paint(SPIN[int(now * 11 + len(live)) % 10], 0.3, 1) + " " + text(what[:col - 12], WHITE) + text(f"  {clock(age)}" if age > 2 else "", FAINT))
                if log: rows += ["  " + x for x in log_tail(work, room, W)]
                elif two: rows += ["  " + pad(live[i], col + 4) + (live[i + 1] if i + 1 < len(live) else "") for i in range(0, len(live), 2)]
                else: rows += ["  " + x for x in live[:room]]
                if not live and not log: rows.append("  " + text("Making sure every tool starts" if work.checks else "Starting up", SOFT) + text(f"  {work.checks} checked" if work.checks else "", FAINT))
            rows = rows[:h - 2]; rows += [""] * (h - 2 - len(rows))
            rows += ["", "  " + text("l", SOFT) + text(" hide the log   " if log else " show the log   ", FAINT) + text("q", SOFT) + text(" close this screen, and it keeps installing" if W > 62 else " close, and it keeps going", FAINT)]
            s.draw(rows); k = s.key(0.09)
            if k == "l": log = not log
            if k in ("q", "esc"): return False
    return True

def finish():
    work = Work().look(); w = shutil.get_terminal_size().columns; end = next((l[9:] for l in work.lines if l.startswith("ALL-DONE")), None)
    took = time.mktime(time.strptime(end, "%Y-%m-%d %H:%M:%S")) - work.start if end else 0
    print("\n".join(top(w, 1.5, 1, ("", "", ""), 3)))
    good = sum(work.done.values()); print("\n  " + paint("Your lab is ready.", 0, 0.7, True) + text(f"  {good} steps in {clock(took)}, and {work.checks} tools checked." if took else "", SOFT))
    for b in work.bad: print("  " + text("✗ ", BAD) + text(b, WHITE))
    if work.bad: print("  " + text("Run athena-lab upgrade to try again. The logs are in ~/.athena-lab/logs.", SOFT))
    print("\n  " + text("Open a new terminal, and the tools are ready to use.", WHITE))
    more = {"promptfoo", "burp-mcp", "ghidra-mcp", "fourfold", "cloudflare-audit", "trailofbits"} & set(PICKS)
    if "claude-code" in PICKS: print("  " + text("Type claude in a terminal to start Claude Code, and sign in.", WHITE))
    if "codex" in PICKS: print("  " + text("Type codex in a terminal to start Codex, and sign in.", WHITE))
    if "pi" in PICKS: print("  " + text("Type pi-bolt in a terminal to start Pi, and sign in to a model provider.", WHITE))
    if more: print("  " + text("To finish your AI add-ons, paste this into your agent:", WHITE) + "\n    " + text('Run "athena-lab guide", then finish my AI add-ons.', SOFT))
    print("  " + text("To update everything later: ", WHITE) + text("athena-lab upgrade", SOFT))
    print("  " + text("What's installed: ", WHITE) + text("athena-lab info", SOFT))
    print()

if __name__ == "__main__":
    try:
        if sys.argv[1] == "ask":
            a = ask()
            if not a: sys.exit(3)
            print(" ".join(sorted(a[0]))); print(" ".join(sorted(a[1])))
        elif watch(): finish()
        else: print("\n  " + paint("It keeps installing.", 0, 0.7, True) + text("  To see this screen again: athena-lab status\n", SOFT))
    except KeyboardInterrupt: sys.exit(3 if sys.argv[1] == "ask" else 0)
LAB_SCREEN
}
can_draw() {   # is there a person at a terminal that's big enough? Agents and small windows get plain text.
  [ -t 0 ] && [ -t 1 ] && [ -z "$LAB_PLAIN" ] && [ "${TERM:-dumb}" != dumb ] && command -v python3 > /dev/null || return 1
  local h w; read -r h w < <(stty size); [ "${w:-0}" -ge 60 ] && [ "${h:-0}" -ge 20 ]
}
screen() { STATE=$STATE SYS=$SYS PICKS=$PICKS EXTRA=$EXTRA CATALOG=${CATALOG:-$STATE/catalog.tsv} python3 -I -X utf8 <(screen_code) "$1"; }
follow() {     # shows the progress until it's done
  if can_draw && screen watch; then return; fi
  while read -r line; do
    echo "$line"; case $line in ALL-DONE*) break ;; esac
  done < <(exec tail -n +1 -f "$STATE/status")
  kill $! 2>/dev/null
  show_status
  echo "Open a new terminal, and the tools are ready to use."
}

everything() {
  check_machine; check_ready
  local answers
  if [ -e "$STATE/lock" ] && ! flock -n "$STATE/lock" true; then echo "It's already running."; follow; return; fi
  if [ -z "$CHOSEN" ] && [ ! -e "$STATE/packs" ]; then
    if can_draw; then
      mkdir -p "$STATE"; catalog > "$STATE/catalog.tsv"
      answers=$(screen ask) || { echo "Nothing was installed."; exit 1; }
      { read -r PICKS; read -r EXTRA; } <<< "$answers"
    else
      pick all
      echo "No screen here, so every tool is installed. Use --with to pick a few."
    fi
  fi
  local chosen; chosen=$(sed 's/ /, /g' <<< "$PICKS")
  echo "Installing: ${chosen:-nothing}$([ -z "$EXTRA" ] || echo " + extra: ${EXTRA// /, }")"
  [ -z "$LOW" ] || echo "There isn't much memory here, so it builds one thing at a time. That takes longer."
  if sudo -n true 2>/dev/null; then echo "It runs by itself from here."
  else echo "Type your password once, and the rest runs by itself. You can even close this window."; fi
  sudo -n true 2>/dev/null || sudo -v || { id -nG | grep -qwE 'sudo|wheel' || no_sudo; exit 1; }
  mkdir -p "$STATE"; echo "$PICKS" > "$STATE/packs"; echo "$EXTRA" > "$STATE/extra"; : > "$STATE/status"
  # Both parts run on their own, so closing the window doesn't stop them
  sudo systemctl reset-failed athena-lab-system 2>/dev/null
  sudo systemd-run -q --unit=athena-lab-system --collect --setenv=SUDO_USER="$USER" --setenv=LAB_PICKS="$PICKS" --setenv=LAB_EXTRA="$EXTRA" \
    /bin/bash "$SELF" --system || exit 1
  LAB_WAIT_PKG=1 setsid nohup bash "$SELF" --user > "$STATE/setup.log" 2>&1 < /dev/null &
  follow
}

CHOSEN=
while :; do
  case ${1:-} in
    --all)     pick all; CHOSEN=1; shift ;;
    --with)    [ -n "${2:-}" ] || { echo "Say which packs, like: --with ai"; exit 1; }; pick "$2"; CHOSEN=1; shift 2 ;;
    --with=*)  pick "${1#*=}"; CHOSEN=1; shift ;;
    --extra)   [ -n "${2:-}" ] || { echo "Say which packages, like: --extra nmap,seclists"; exit 1; }; add_extra "$2"; CHOSEN=1; shift 2 ;;
    --extra=*) add_extra "${1#*=}"; CHOSEN=1; shift ;;
    *) break ;;
  esac
done
case ${1:-} in
  "")       everything ;;
  --system) check_machine; system_part ;;
  --user)   check_machine; user_part ;;
  --lab)    shift; lab "$@" ;;
  --status) if can_draw && [ -e "$STATE/lock" ] && ! flock -n "$STATE/lock" true; then screen watch; else show_status; fi ;;
  --version) echo "athena-lab 1.0" ;;
  *)        sed -n '2,/^# Logs:/p' "$SELF"; exit 1 ;;
esac
