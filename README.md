![Athenas Hacking Lab, in block letters, next to a CRT monitor with Athena's owl on its screen](assets/banner.png)

[![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=for-the-badge&labelColor=000000&logo=archlinux&logoColor=1793D1)](#requirements) [![Athena OS](https://img.shields.io/badge/Athena_OS-%2B_BlackArch-6C2BD9?style=for-the-badge&labelColor=000000)](#requirements) [![Works on Intel and ARM64](https://img.shields.io/badge/CPU-Intel_%2B_ARM64-0000AA?style=for-the-badge&labelColor=000000)](#requirements) [![Setup: one command](https://img.shields.io/badge/Setup-One_command-AA0000?style=for-the-badge&labelColor=000000)](#with-the-script-recommended) [![Apache 2.0 license](https://img.shields.io/badge/License-Apache_2.0-555555?style=for-the-badge&labelColor=000000)](LICENSE)

# athenas-hacking-lab

Turn an Arch Linux or [Athena OS](https://athenaos.org) machine into a hacking lab for professional work and practice: penetration testing, security consulting, red teaming, bug bounty and Hack The Box.

It is a port of [hacking-lab](https://github.com/haccer/hacking-lab) to Arch Linux. The lab's packages come from `pacman`: the Arch repositories and [BlackArch](https://blackarch.org), which Athena OS already has set up. On plain Arch the script adds BlackArch the way its makers say to. Tools no repository has are installed the way their makers say to.

Only the hacking and AI parts are kept: no wallpaper, theme, desktop menu or pre-installed apps are changed.

## Contents

- [Requirements](#requirements)
- [Install the tools](#install-the-tools)
  - [With the script (recommended)](#with-the-script-recommended)
  - [The three ways to set it up](#the-three-ways-to-set-it-up)
  - [Extra: browsing BlackArch](#extra-browsing-blackarch)
  - [With an AI agent](#with-an-ai-agent)
  - [Update it or change it](#update-it-or-change-it)
  - [Built-in protection](#built-in-protection)
- [What gets installed](#what-gets-installed)
- [AI](#ai)
- [Wordlists and payloads](#wordlists-and-payloads)
- [References](#references)
- [Places to practice](#places-to-practice)
- [Contributing](#contributing)
- [License](#license)

## Requirements

- Arch Linux or Athena OS, on Intel, AMD or ARM64.
- A normal user with sudo. A small install has what the script needs, or it installs it first (`pacman -S --noconfirm git curl`).
- About 25 GB of free disk space. The full lab, with its wordlists and container images, uses most of it.
- Docker is installed when you pick Juice Shop, BloodHound or MobSF.

Nothing here changes your desktop, shell, terminal, wallpaper or installed apps.

## Install the tools

[setup.sh](setup.sh) installs the tools on this list, from `pacman` when a package exists (Arch, or BlackArch), and from their makers' own downloads when it doesn't. It checks that every tool starts.

### With the script (recommended)

Open a terminal on the machine (or in the VM) and run:

```bash
git clone https://github.com/edubrunaldi/athenas-hacking-lab.git
cd athenas-hacking-lab && bash setup.sh
```

It asks how to set it up, then shows the progress. You can close the window and it keeps installing. To skip the questions, put your answers in the command:

```bash
bash setup.sh --all                  # every lab tool, no questions
bash setup.sh --all --with ai        # every lab tool, and Pi, Claude Code and Codex
bash setup.sh --with pi,codex        # only the tools you name
bash setup.sh --with all,ai
bash setup.sh --with web,networks    # whole areas
bash setup.sh --extra whatweb,nikto  # packages from BlackArch that aren't in the lab
```

Packs are the areas: `recon`, `web`, `code`, `exploit`, `passwords`, `networks`, `cloud`, `reversing`, `contracts`, `ai`, `utilities`, and `all`. `all` is every lab tool, and the AI agents are their own pack (`ai`), so `--with all` leaves them out. You can also name single tools: `--with ffuf,nuclei,pi`.

`--extra` takes any package name from the BlackArch repository and installs it with `pacman`. The interactive screen has a search box and BlackArch's areas for the same list.

`--status` shows what worked and what failed, `--user` runs only the part that doesn't need `sudo`, and `--version` prints the version.

### The three ways to set it up

- **Auto** - Everything, or the areas you choose, then pick your AI agents: [Pi](https://github.com/opensec-git/Pi-Bolt), [Claude Code](https://claude.com/product/claude-code) and/or [Codex](https://github.com/openai/codex). The same as the original hacking-lab's simple questions.
- **Advanced** - Pick the tools one by one, area by area. Every area has **All** and **None** buttons at the top to turn the whole area on or off, and you toggle each tool with Space.
- **Extra** - A search box and [BlackArch's own areas](#extra-browsing-blackarch) (web, recon, scanner, exploit, fuzzing, reversing, ...) over the BlackArch repository (5000+ packages), plus the AI add-ons (promptfoo, Ghidra MCP, fourfold, Cloudflare audit, Trail of Bits, Burp MCP). Pick an area with `←` `→`, type to filter inside it, `Space` to mark, `Enter` to finish. Marked packages are installed with `pacman` at the end. Packages that are already one of the lab's tools are marked `lab` and picked as that tool.

  `Extra` has its own entry on the first screen, and both Auto and Advanced offer it at the end.

Keys: `↑` `↓` to move, `Space` to pick, `Enter` to confirm, `a` for all, `Esc` to go back, `q` to quit without installing anything. In the Extra search, letters go into the search box and `←` `→` (or `Tab`) change the area.

### Extra: browsing BlackArch

The Extra screen has BlackArch's areas as a bar at the top, biggest first:

```
all 5017  scanner 674  recon 495  [web 451]  exploit 327  networking 296  cracking 238 ›
Search: bur▏   1 of 451
▌ ○ burpsuite                   lab
```

Pick **web** and you see its 451 packages, type `bur` and only the ones with that in the name stay. The tag on the right is its area, or `lab` when the package is already one of the lab's tools (picking it marks the tool, so you don't get it twice).

The areas are BlackArch's own groups (`blackarch-webapp`, `blackarch-recon`, ...): `all`, `scanner`, `recon`, `web`, `exploit`, `networking`, `cracking`, `windows`, `misc`, `fuzzer`, `automation`, `forensic`, `binary`, `crypto`, `reversing`, `social`, `sniffer`, `wireless`, `defense`, `backdoor`, `fingerprint`, `proxy`, `mobile`, `malware`, `code audit`, `dos`, `spoof`, `disassembler`, `radio`, `bluetooth`, `voip`, `tunnel`, `decompiler`, `honeypot`, `debugger`, `config`, `stego`, `ai`, `hardware`, `database`, `wordlist`, `anti forensic`, `automobile`, `packer`, `drone`, `firmware`, `ids`, `keylogger`, `nfc`, `unpacker`, `gpu` and `threat model`.

### With an AI agent

Already use a coding agent? It can set up the lab for you instead. [AGENTS.md](AGENTS.md) tells it how to run the script and fix anything that breaks.

### Update it or change it

The setup adds an `athena-lab` command to the machine. It works from any folder, so you can delete the one you downloaded.

| Command | What it does |
| --- | --- |
| `athena-lab upgrade` | Gets the newest setup and updates everything. It remembers your choices. |
| `athena-lab add ai` | Adds a pack, a tool or a BlackArch package: `athena-lab add ffuf`, `athena-lab add whatweb`. |
| `athena-lab info` | Lists what's installed and how to use it. |
| `athena-lab status` | Shows the progress, then what worked and what failed. |
| `athena-lab guide` | Instructions for your AI agent, to connect your AI add-ons. |

Logs are in `~/.athena-lab/logs` and `/var/log/athena-lab`. Your choices are in `~/.athena-lab/packs` and `~/.athena-lab/extra`.

### Built-in protection

Hackers get hacked too. The usual way in is a package with malware in it, or an exploit that attacks whoever runs it. Both come with two tools for that.

**[Safe Chain](https://github.com/AikidoSec/safe-chain) checks what you install.** It's made by Aikido, and it's already on. Use pip, npm and similar tools in your terminal like you normally would. It blocks packages with known malware, and holds back anything less than two days old, because most bad packages are caught by then. Turn it off with `safe-chain teardown`, and back on with `safe-chain setup`.

**`sandbox` runs code you don't trust, where it can't see your files or use the internet.** Go into the folder with the code and put `sandbox` in front of the command:

```bash
cd ~/Downloads/some-exploit
sandbox                          # a shell in there. Type exit to leave
sandbox python3 exploit.py       # one command
sandbox --net python3 exploit.py 10.10.10.5   # with the network, to reach a target
```

It uses [bubblewrap](https://github.com/containers/bubblewrap), and it can only change the files in that folder.

## What gets installed

Everything is installed from `pacman` when a package exists. The `From` column shows the pacman package. `its makers` means no repository has the tool, so the script uses its release, repo, PyPI or Go install, and updates it from there.

Areas match the ones in the setup screen. Tools with an empty `From` note that only a note is left for you.

### Recon

| Tool | What it does | From |
| --- | --- | --- |
| subfinder | Finds subdomains from public sources. | pacman: subfinder |
| httpx | Checks which hosts are live and what they run. | pacman: httpx |
| katana | Crawls a site to map its pages and endpoints. | its makers |
| hakoriginfinder | Finds the real server behind a WAF or proxy, from a list of IP addresses. | its makers |
| Nmap | Finds open ports and what's running on them. | pacman: nmap |
| subjack | Finds subdomains that can be taken over. | pacman: subjack |

### Web

| Tool | What it does | From |
| --- | --- | --- |
| Burp Suite | Reads, changes and replays web requests. Learn this one first. | pacman: burpsuite |
| dirsearch | Finds hidden files and folders. | pacman: dirsearch |
| ffuf | Fuzzes parameters, virtual hosts and anything else in a request. | pacman: ffuf |
| REcollapse | Generates odd characters that slip past input filters and WAFs. | pacman: recollapse |
| nuclei | Scans for known bugs using community templates. | pacman: nuclei |
| sqlmap | Finds and exploits SQL injection. | pacman: sqlmap |
| Malicious PDF | Makes test PDFs for upload forms, PDF converters and viewers. | pacman: malicious-pdf |
| interactsh | Catches DNS and HTTP callbacks, for finding blind bugs like SSRF and XXE. | its makers |
| surf | Filters a list of hosts down to the ones worth targeting through an SSRF. | its makers |
| SSRFmap | Tests and exploits SSRF from a saved Burp request. | pacman: ssrfmap |
| pphack | Scans for client-side prototype pollution. | its makers |
| Reset Tolkien | Finds password reset tokens that are based on the time. | its makers |
| PHPGGC | Builds PHP deserialization payloads for common frameworks. | its makers |
| ysoserial | Builds Java deserialization payloads for common libraries. | pacman: ysoserial |
| WPScan | Finds vulnerable WordPress plugins, themes and versions. | pacman: wpscan |
| firepwn | Checks what a Firebase project lets you read, write and delete. | its makers |
| Juice Shop | A broken web store you run in your own lab. | its makers |

### Code and APIs

| Tool | What it does | From |
| --- | --- | --- |
| git-dumper | Downloads the source code from an exposed .git folder. | its makers |
| Sourcemapper | Rebuilds a site's original JavaScript files from an exposed source map. | pacman: sourcemapper |
| jsluice | Pulls links, paths and secrets out of JavaScript files. | its makers |
| TruffleHog | Finds leaked keys and passwords in code, and checks if they still work. | pacman: trufflehog |
| Titus | Finds leaked keys and passwords in files, code and Burp traffic. | its makers |
| Semgrep | Searches source code for bugs. Trail of Bits' rules are in ~/tools/semgrep-rules. | pacman: semgrep |
| supplyshark | Finds unclaimed package names, npm scopes and domains that public code depends on. | its makers |
| sj | Takes an exposed Swagger file and checks each endpoint for weak authentication. | its makers |
| Gato-X | Finds GitHub Actions workflows that can be exploited. | its makers |
| badsecrets | Checks if cookies and tokens were signed with a known or weak secret. | pacman: badsecrets |
| Vespasian | Maps a site's API from its traffic, even when there are no docs for it. | its makers |
| Hadrian | Checks if one user can reach another user's data through an API. | its makers |
| Schemathesis | Sends odd inputs to an API to find crashes and skipped validation. | its makers |
| Clairvoyance | Recovers a GraphQL schema when introspection is turned off. | pacman: clairvoyance |
| aura-inspector | Finds exposed records in Salesforce Experience Cloud sites. | its makers |
| snowpick | Finds data that a ServiceNow site shows to anyone. | its makers |

### Exploitation

| Tool | What it does | From |
| --- | --- | --- |
| searchsploit | Searches Exploit-DB from your terminal. | pacman: exploitdb |
| Metasploit | Exploits, payloads and listeners. | pacman: metasploit |
| Sliver | Controls the machines you've gained access to, from one place. | pacman: sliver |
| linPEAS and winPEAS | Search Linux and Windows for ways to get root or admin. | pacman: peass |
| lse | Checks Linux for ways to get root, and shows only the serious ones first. | its makers |
| traitor | Finds ways to get root on Linux, and can use them for you. | its makers |
| pspy | Watches Linux processes and scheduled jobs without needing root. | pacman: pspy |

### Passwords and Wordlists

| Tool | What it does | From |
| --- | --- | --- |
| hashcat | Cracks hashes fast, using your graphics card. | pacman: hashcat |
| John the Ripper | Cracks hashes, and pulls them out of zip files, SSH keys and more. | pacman: john |
| SecLists | Wordlists for paths, usernames, passwords and more. | pacman: seclists |
| Assetnote wordlists | Web wordlists for dirsearch and ffuf. | its makers |
| PayloadsAllTheThings | Payloads and bypasses for every web bug class. | pacman: payloadsallthethings |

### Internal Networks

| Tool | What it does | From |
| --- | --- | --- |
| Wireshark | Shows the traffic on your network, packet by packet. | pacman: wireshark-qt |
| Impacket | Python scripts for working with Windows protocols. | pacman: impacket-ba |
| NetExec | Tests credentials and lists shares across many hosts. | pacman: netexec |
| BloodHound CE | Draws the paths from the user you have to Domain Admin. | its makers |
| Evil-WinRM | Gives you a Windows shell when you have a password or hash. | pacman: evil-winrm |
| Certipy | Finds and abuses weak certificate services (AD CS). | pacman: certipy |
| Responder | Captures hashes from Windows name lookups on the network. | pacman: responder |
| adidnsdump | Lists the internal DNS records, using any domain account. | pacman: adidnsdump |
| Coercer | Makes a Windows server log in to your machine, so you can relay it. | pacman: coercer |
| krbrelayx | Relays Kerberos logins, and abuses unconstrained delegation. | pacman: krbrelayx |
| MANSPIDER | Searches file shares across a network for passwords and other sensitive data. | its makers |
| SCCMHunter | Finds and attacks SCCM, which companies use to manage their Windows machines. | pacman: sccmhunter |
| ligolo-ng | Reaches networks behind a machine you've compromised, like a VPN. | pacman: ligolo-ng |
| FreeRDP | Remote desktop into Windows machines. | pacman: freerdp |
| smbclient | Browses Windows file shares. | pacman: smbclient |
| ProxyChains | Sends any tool through a proxy or a machine you've compromised. | pacman: proxychains-ng |
| socat | Connects and forwards almost anything. | pacman: socat |

### Cloud

| Tool | What it does | From |
| --- | --- | --- |
| CloudFox | Shows what an attacker could reach in an AWS, Azure or Google Cloud account. | its makers |
| Pacu | Attacks AWS accounts, with modules for each step. | pacman: pacu |
| AzureHound | Collects Azure and Entra ID data for BloodHound. | pacman: azurehound |

### Reversing and Mobile

| Tool | What it does | From |
| --- | --- | --- |
| Ghidra | Turns compiled programs back into readable code. | pacman: ghidra |
| pwndbg | Makes GDB far easier to read for exploit work. | pacman: pwndbg |
| pwntools | Writes exploits in Python. Start a script with: from pwn import * | pacman: python-pwntools |
| jadx | Turns Android apps back into Java. | pacman: jadx |
| hermes-dec | Decompiles React Native apps built with Hermes. | its makers |
| Blutter | Reverses Flutter apps. Android arm64 only. | its makers |
| MobSF | Scans Android and iOS apps and reports what it finds. | its makers |
| Frida | Changes how an app behaves while it runs. | its makers |
| Frida interception scripts | Ready-made Frida scripts that get past certificate pinning. | its makers |
| Objection | Explores and tests mobile apps from your terminal, built on Frida. | pacman: objection |

### Smart Contracts

| Tool | What it does | From |
| --- | --- | --- |
| Foundry | Builds, tests and forks contracts. | pacman: foundry |
| Slither | Checks Solidity and Vyper code for known problems. | its makers |
| heimdall-rs | Decompiles contracts that have no published source. | its makers |
| DeFiHackLabs | Real DeFi hacks, rebuilt in Foundry so you can run and study them. | its makers |

### AI

| Tool | What it does | From |
| --- | --- | --- |
| Pi (pi-bolt) | An AI coding agent in your terminal, with your own pi-settings. | its makers |
| Claude Code | Anthropic's AI coding agent in your terminal. | its makers |
| Codex | OpenAI's AI coding agent in your terminal. | its makers |

### AI add-ons

| Tool | What it does | From |
| --- | --- | --- |
| promptfoo | Tests chatbots and AI agents for prompt injection and data leaks. | its makers |
| Burp MCP | Lets your agent work with your Burp traffic. Added from Burp's BApp Store. | its makers |
| Ghidra MCP | Lets your agent read programs in Ghidra. | its makers |
| fourfold | Checks code against one rule you set, with Claude Code. | its makers |
| Cloudflare | A skill that turns your agent into a code auditor. | its makers |
| Trail of Bits | Security review skills for Claude Code and Codex, from their own catalog. | its makers |

### Utilities

| Tool | What it does | From |
| --- | --- | --- |
| CyberChef | Encodes, decodes and converts almost anything, in your browser. | its makers |
| tmux | Many terminals in one window, and they keep running if you disconnect. | pacman: tmux |
| fzf | Searches your history and files as you type. | pacman: fzf |
| ripgrep | Searches huge folders fast. | pacman: ripgrep |
| rlwrap | Adds arrow keys and history to a basic shell. | pacman: rlwrap |
| ExifTool | Reads hidden details in photos and documents. | pacman: perl-image-exiftool |

### Always installed

- **`sandbox`** and **Safe Chain**: see [Built-in protection](#built-in-protection).
- **`athena-lab`**: the update command.

## AI

The setup asks which AI agents you want (Auto) or you pick them in Advanced, or name them: `athena-lab add pi`, `athena-lab add claude-code codex`.

- **[Pi (pi-bolt)](https://github.com/opensec-git/Pi-Bolt) with [pi-settings](https://github.com/edubrunaldi/pi-settings)** - A coding agent that runs in your terminal, set up with edubrunaldi's own extensions, skills and prompt templates. Type `pi-bolt` and sign in to a model provider.
- **[Claude Code](https://claude.com/product/claude-code)** - Anthropic's coding agent. Type `claude` and sign in with your Anthropic account.
- **[Codex](https://github.com/openai/codex)** - OpenAI's coding agent. Type `codex` and sign in with your OpenAI account.

Add-ons, picked from the **Extra** screen or with `--with` / `athena-lab add`:

- [promptfoo](https://github.com/promptfoo/promptfoo) - Tests chatbots and AI agents for prompt injection, jailbreaks and data leaks.
- [Burp MCP Server](https://github.com/PortSwigger/mcp-server) - The official Burp extension that lets your AI agent read your Burp traffic and send requests. Add it from Burp's BApp Store.
- [Ghidra MCP](https://github.com/bethington/ghidra-mcp) - Lets your AI agent read a program in Ghidra and explain what it does.
- [fourfold](https://github.com/defuse/fourfold) - Audits a codebase with Claude Code against one rule you set, then tries to disprove every bug it finds.
- [Cloudflare security-audit-skill](https://github.com/cloudflare/security-audit-skill) - Turns your coding agent into a code auditor, and has a second agent check every finding.
- [Trail of Bits skills](https://github.com/trailofbits/skills) - Security review and audit skills for Claude Code and Codex, from their own catalog.

Picked an add-on that plugs into your agent? Start your agent (`claude`, `codex` or `pi-bolt`) and paste this:

```text
Run "athena-lab guide", then finish my AI add-ons.
```

Your agent connects the ones you picked and walks you through any clicks in Burp or Ghidra.

## Wordlists and payloads

- **[SecLists](https://github.com/danielmiessler/SecLists)** - Wordlists for paths, usernames, passwords and more. In `/usr/share/seclists`.
- **[Assetnote wordlists](https://github.com/assetnote/wordlists)** - Web wordlists for dirsearch and ffuf. In `~/wordlists/assetnote`.
- **[PayloadsAllTheThings](https://github.com/swisskyrepo/PayloadsAllTheThings)** - Payloads and bypasses for every web bug class. In `/usr/share/payloadsallthethings`.
- **[linPEAS and winPEAS](https://github.com/peass-ng/PEASS-ng)** - In `/usr/share/peass`.

## References

- [HackTricks](https://github.com/HackTricks-wiki/hacktricks) - Techniques for almost any service you'll run into.
- [InternalAllTheThings](https://github.com/swisskyrepo/InternalAllTheThings) - Active Directory and internal network cheat sheets.
- [GTFOBins](https://gtfobins.org) - Linux programs you can use to escalate privileges.
- [LOLBAS](https://lolbas-project.github.io) - The same idea, for Windows.
- [can-i-take-over-xyz](https://github.com/EdOverflow/can-i-take-over-xyz) - Which services are open to subdomain takeover.
- [bounty-targets-data](https://github.com/arkadiyt/bounty-targets-data) - Bug bounty scopes from the big platforms, updated hourly.

## Places to practice

**Web**

- [PortSwigger Web Security Academy](https://portswigger.net/web-security) - Free lessons and labs from the makers of Burp.
- [OWASP Juice Shop](https://github.com/juice-shop/juice-shop) - A broken web store you run in your own lab (`juice-shop`).

**Machines**

- [Hack The Box](https://www.hackthebox.com) - Machines to break into, from easy to very hard.
- [TryHackMe](https://tryhackme.com) - Guided rooms, good for starting out.
- [OverTheWire: Bandit](https://overthewire.org/wargames/bandit/) - Learn the Linux command line by playing a game.

**Active Directory**

- [GOAD](https://github.com/Orange-Cyberdefense/GOAD) - A vulnerable Active Directory network you build yourself.

**Cloud**

- [CloudGoat](https://github.com/RhinoSecurityLabs/cloudgoat) - Sets up vulnerable AWS scenarios in your own account.
- [CloudFoxable](https://github.com/BishopFox/cloudfoxable) - AWS challenges to go with CloudFox, in your own account.

**Smart contracts**

- [Ethernaut](https://ethernaut.openzeppelin.com) - Hack one contract per level.
- [Damn Vulnerable DeFi](https://www.damnvulnerabledefi.xyz) - Harder challenges based on DeFi.

## Contributing

Found something broken, or know a tool that belongs here? [CONTRIBUTING.md](CONTRIBUTING.md) shows you how to report it, suggest it or send a fix.

## License

[Apache 2.0](LICENSE). You can use this, change it and share it, for work too. If you share it, keep the [NOTICE](NOTICE) file with it and say what you changed.

The license doesn't cover the logos and icons of other projects and sites. Those belong to their owners. The tools have their own licenses.
