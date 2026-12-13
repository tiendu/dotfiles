# sshe — SSH with familiar Bash and Vim settings

`sshe` is an optional interactive SSH wrapper, not a provisioning tool.
The normal `ssh` command is unchanged. Install the tracked `.local/bin/sshe`
into a directory on your local PATH, or check out these dotfiles as usual.

```sh
sshe dev
sshe -i ~/.ssh/ec2.pem ubuntu@server
sshe -p 2222 -J bastion ubuntu@private-server
sshe -o IdentitiesOnly=yes -i ~/.ssh/ec2.pem ubuntu@server
```

Use connection options before the destination; options with values take a
separate argument (e.g. `-p 2222`). `-i`, `-p`, `-J`, `-F`, `-o`, `-l`,
`-b`, `-c`, `-4`, `-6`, `-A`, `-a`, `-C`, `-v` and `-q` are accepted.
Use `-A` explicitly if you want agent forwarding (off by default). Only enable
it for trusted hosts. Use normal SSH for remote commands, port forwarding,
custom multiplexing, or other SSH options. SSH config host aliases and
connection settings are honored for establishing the private connection.

Requires Bash and OpenSSH SSH/SCP on the local workstation, a remote Unix
login shell capable of running POSIX shell commands, Bash, a writable `/tmp`,
and SCP/SFTP support on the server. Vim, Neovim and optional CLI utilities
are used only if installed. Traditional vi uses its own defaults; Vim-tiny
may lack some Vim features. The SSH host must support a PTY for interactive use.

The script copies only `~/.bashrc` and `~/.vimrc` (or those in
`SSHE_CONFIG_ROOT`), appending session overrides. It starts Bash without the
remote login profile, retains the real remote HOME and working directory,
uses a session-specific history and Vim state directory, and keeps the SSH
private key local. It does not start tmux, ship Zsh, install software, or
replace remote dotfiles. The normal remote tools and Git settings still apply.
Only transfer trusted config files; inspect them for secrets and side effects.
This is not a sandbox: commands and existing runtime plugins can still write
files on the server. The wrapper handles terminal capability fallback when
`infocmp` is available, but does not change the remote locale.

A private SSH control socket is used for setup, transfer, interactive access
and cleanup. On normal exit the temporary directory and connection are removed.
If connectivity is lost, cleanup may fail: remove the reported `/tmp/sshe.*`
directory on that server after confirming the session is no longer active.
