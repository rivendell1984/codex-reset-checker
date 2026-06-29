# Codex Credits Checker

A lightweight shell script to check your OpenAI Codex rate limit reset credits from your local auth file.

Built for macOS and Linux. It intentionally uses `curl` and `jq` instead of Python or Node.js to keep the runtime small and predictable.

This is an unofficial tool. It uses an internal ChatGPT backend endpoint and may stop working at any time.

## Supported Platforms

- macOS
- Linux

Windows is not a target platform for this script. Use WSL if you want to run it on Windows.

## Prerequisites

- `curl` (pre-installed on macOS and most Linux distros)
- [`jq`](https://jqlang.github.io/jq/) for reliable JSON parsing

Install `jq` with your system package manager:

```bash
# macOS
brew install jq

# Debian / Ubuntu
sudo apt install jq

# Fedora
sudo dnf install jq

# Arch Linux
sudo pacman -S jq
```

## Security

- Reads `~/.codex/auth.json` by default.
- Uses only `tokens.access_token` from that file.
- Sends the token only to `https://chatgpt.com`.
- Does not print, save, or log the token.
- Makes no external HTTP requests other than the ChatGPT backend endpoint used for the credits check.

Do not paste your `auth.json`, access token, or raw response into public issues.

## Usage

Make the script executable first:

```bash
chmod +x codex_credits.sh
```

Run the script:

```bash
./codex_credits.sh
```

### Options

Use a custom auth file path:

```bash
./codex_credits.sh --auth-path /path/to/auth.json
```

Set a custom request timeout (in seconds):

```bash
./codex_credits.sh --timeout 10
```

### Example Output

```text
available_count: 1

credit #1
 status: available
 title: Codex credits
 granted_at: 2026-06-29 09:00:00 CST
 expires_at: 2026-07-06 09:00:00 CST
```

## Disclaimer

This project is not affiliated with, endorsed by, or supported by OpenAI. Use it at your own risk.
