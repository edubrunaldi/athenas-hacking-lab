# Contributing

Thanks for helping. You can report something that broke, suggest a tool, or send a fix.

## Something broke

[Open a bug report](https://github.com/edubrunaldi/athenas-hacking-lab/issues/new?template=bug.yml). First, run the setup again. It skips what's already up to date and retries what failed, which is often enough:

```bash
athena-lab upgrade
```

If a tool installs fine but has a bug of its own, report it to the people who make that tool.

## Suggest a tool

[Suggest it here](https://github.com/edubrunaldi/athenas-hacking-lab/issues/new?template=tool.yml) before you write any code. The list is picked by hand, so not everything gets in. A good suggestion:

- **Does something the list doesn't.** One great tool for a job beats five that are nearly the same. Niche tools that do one thing well are welcome.
- **Is free to use**, without a trial.
- **Is in the Arch or BlackArch repositories**, on both Intel and ARM64. A tool that no repository has is fine too, if there's a download or a repo for it.
- **Still works today.** Old is fine. Broken isn't.

If you made the tool, that's fine too. Just say so.

## Send a fix

Small fixes can go straight to a pull request. For anything bigger, open an issue first so you don't spend time on something that won't fit.

1. Fork the repo and make your change.
2. Test it on Arch Linux or Athena OS. Take a snapshot first, so you can go back. If your change is about another Arch-based system, test it there as well.

   ```bash
   bash -n setup.sh          # catches typos
   bash setup.sh             # the whole setup
   bash setup.sh --user      # or only the parts that don't need your password, which is faster
   bash setup.sh --status    # what worked and what failed
   ```

3. Open a pull request, and say what you tested and on which CPU.

### Adding or removing a tool

Change all of these together, so they match:

- **`README.md`** - the link and one plain sentence on what it does.
- **`setup.sh`** - the entry in `catalog`, its install (the last column for a pacman package, or its own function in `user_part`), and its step's name in `GROUPS`, which the progress screen uses.
- **`AGENTS.md`** - only if there's something an AI agent needs to know about it.

### How tools get installed

- **From pacman when a package exists.** That's the Arch repositories and [BlackArch](https://blackarch.org). The package name goes in the last column of `catalog`.
- **The way their makers say to, when none does.** Use their download when it's also the latest version and there's one for Intel and ARM64. If the last release is far behind the code, use their repo.
- **Always the newest version.** Don't pin version numbers.
- **Python and npm packages wait two days** after they're published. The helpers in `setup.sh` already do this, so please use them.

### What the setup never does

- Change the desktop, shell, terminal, wallpaper or theme.
- Install an app that isn't for hacking.
- Start servers, containers or vulnerable apps on its own.
