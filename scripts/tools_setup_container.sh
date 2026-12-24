#!/bin/zsh
set -e

#
# INSTALLING TOOLS + Apple Container ON A MAC MINI SERVER.
#

# Homebrew
if ! command -v brew >/dev/null 2>&1; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Persist Homebrew in zsh
if ! grep -Fq 'brew shellenv' "$HOME/.zprofile" 2>/dev/null; then
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.zprofile"
fi

eval "$(/opt/homebrew/bin/brew shellenv)"

# Packages
brew install wget git python container cloudflared

# Git defaults
git config --global init.defaultBranch main

# Follow next steps here: https://wolfpaulus.com/apple-container/
mkdir -p ~/Library/LaunchAgents
# Create the ~/Library/LaunchAgents/com.apple.container.autostart.plist
# LaunchCtl to Major Tom
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.apple.container.autostart.plist

#
# Run the next steps in the ScreenSharing App/Session:
#
# 4. Login to GHCR
security unlock-keychain ~/Library/Keychains/login.keychain-db
container registry login ghcr.io --username wolfpaulus
# 5 Prepare for, fetch, and run the container image
mkdir -p ~/containers/retireetax
container run \
  --name rtx27 \
  --detach \
  --cpus 2 \
  --memory 2G \
  --label spyglass=true \
  --publish 8001:8000 \
  --volume retireetax_logs:/var/log \
  --env-file /Users/wolf/containers/retireetax/.env \
  ghcr.io/wolfpaulus/rtx27:latest


# 5. Cloudfare
# 5.1 Check if the app is running locally: http://localhost:8001
# 5.2 Run the setup_cloudflare_mac playbook
ansible-playbook ./playbooks/setup_cloudflare_mac.yml
# 5.3 Ingress Rules
ansible-playbook ./playbooks/setup_ingress_rules.yml

# 6. Launch another container
mkdir -p ~/containers/retireetax/roth_planner
# create/copy .env file
container run \
    --name roth_planner \
    --detach \
    --cpus 2 \
    --memory 2G \
    --label spyglass=true \
    --label foo=17 \
    --label bar\
    --publish 8002:8000 \
    --volume roth_logs:/var/log \
    --env-file /Users/wolf/containers/roth_planner/.env \
    ghcr.io/wolfpaulus/rtx27:latest \
    python3.15 \
    -m streamlit \
    run \
    --server.port 8000 \
    app_tax.py

# 6. Install spyglass
