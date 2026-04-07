export PATH="/opt/homebrew/opt/node@22/bin:$PATH"

. "$HOME/.local/bin/env"
export PATH="/Applications/Docker.app/Contents/Resources/bin:$PATH"






# Tavily AI Banner
echo -e '
 \033[1;34m/$$$$$$$$ /$$$$$$  /$$    /$$ \033[0;33m/$$$$$$ /$$   /$$     /$$        \033[0;31m/$$$$$$  /$$$$$$
\033[1;34m|__  $$__//$$__  $$| $$   | $$\033[0;33m|_  $$_/| $$  |  $$   /$$/       \033[0;31m/$$__  $$|_  $$_/
   \033[1;34m| $$  | $$  \ $$| $$   | $$  \033[0;33m| $$  | $$   \  $$ /$$/       \033[0;31m| $$  \ $$  | $$
   \033[1;34m| $$  | $$$$$$$$|  $$ / $$/  \033[0;33m| $$  | $$    \  $$$$/        \033[0;31m| $$$$$$$$  | $$
   \033[1;34m| $$  | $$__  $$ \  $$ $$/   \033[0;33m| $$  | $$     \  $$/         \033[0;31m| $$__  $$  | $$
   \033[1;34m| $$  | $$  | $$  \  $$$/    \033[0;33m| $$  | $$      | $$          \033[0;31m| $$  | $$  | $$
   \033[1;34m| $$  | $$  | $$   \  $/    \033[0;33m/$$$$$$| $$$$$$$$| $$          \033[0;31m| $$  | $$ /$$$$$$
   \033[1;34m|__/  |__/  |__/    \_/    \033[0;33m|______/|________/|__/          \033[0;31m|__/  |__/|______/
'

##### TAVILY AWS TOOLS (added by tavily-setup.sh) #####

# AWS profile color for prompt (yellow=default, green=authenticated)
setopt PROMPT_SUBST
autoload -U colors && colors

aws_profile_color() {
  [[ "${AWS_PROFILE:-default}" == "default" ]] && echo yellow || echo green
}

# Conditional prompt setup based on Oh-My-Zsh
if [[ -n "$ZSH" && -f "$ZSH/oh-my-zsh.sh" ]]; then
  # Oh-My-Zsh detected: use RPROMPT to preserve theme's left prompt
  ZSH_THEME="robbyrussell"
  source "$ZSH/oh-my-zsh.sh"

  aws_rprompt() {
    local prof="${AWS_PROFILE:-default}"
    local color
    color="$(aws_profile_color)"
    echo "%F{$color}[aws:${prof}]%f"
  }
  RPROMPT='$(aws_rprompt)'
else
  # No Oh-My-Zsh: use custom PROMPT with AWS profile coloring
  export PROMPT='%n %~ %{$fg[$(aws_profile_color)]%}[aws:${AWS_PROFILE:-default}]%{$reset_color%} %# '
fi

# Interactive AWS profile switcher with SSO, CodeArtifact, and UV support
aws-profile() {
  local profile

  # Profile selection with fzf (falls back to basic selector)
  if command -v fzf >/dev/null 2>&1; then
    profile=$(aws configure list-profiles | fzf --height 40% --border --prompt "Select AWS Profile> ") || return
  else
    echo "fzf not found; using basic selector"
    select p in $(aws configure list-profiles); do profile="$p"; break; done
  fi
  [[ -z "$profile" ]] && { echo "No profile selected"; return 1; }

  export AWS_PROFILE="$profile"
  echo "→ Switched to profile: $AWS_PROFILE"

  # SSO login if needed
  if aws configure get sso_start_url --profile "$profile" >/dev/null 2>&1; then
    echo "→ Detected SSO profile: $profile"
    command aws sso login --profile "$profile" || return $?
  fi

  # Validate identity
  if ! aws sts get-caller-identity --profile "$profile" --output yaml 2>/dev/null; then
    echo "→ Re-authenticating via SSO…"
    aws sso login --profile "$profile" || return $?
    aws sts get-caller-identity --profile "$profile" --output yaml || return $?
  fi

  # CodeArtifact token + UV configuration
  echo "→ Getting CodeArtifact token…"
  export AWS_CODEARTIFACT_TOKEN="$(
    aws codeartifact get-authorization-token \
      --domain tavily \
      --domain-owner 598432549459 \
      --region us-east-1 \
      --query authorizationToken \
      --output text
  )"
  echo "→ Generated AWS_CODEARTIFACT_TOKEN"

  # UV package manager configuration
  export UV_INDEX_TAVILY_INTERNAL_USERNAME=aws
  export UV_INDEX_TAVILY_INTERNAL_PASSWORD="$AWS_CODEARTIFACT_TOKEN"
  echo "→ UV configured for CodeArtifact"

  # pip CodeArtifact login
  echo "→ Connecting to CodeArtifact for pip..."
  aws codeartifact login --tool pip \
    --repository tavily-internal-packages \
    --domain tavily \
    --domain-owner 598432549459 \
    --region us-east-1 > /dev/null 2>&1 || echo "pip login failed: $?"

  echo "→ Done! Ready to use AWS profile: $profile"
}

reset-sso() {
  find ~/.aws/sso/cache -type f -delete 2>/dev/null || true
  find ~/.aws/cli/cache -type f -delete 2>/dev/null || true
  echo "→ Reset SSO cache successfully, try aws-profile again"
}

xenv() {
  set -a
  if [ -n "$1" ]; then
    source "$1"
  else
    source .env
  fi
  set +a
  echo "→ Loaded environment variables"
}




# Quick venv helper
venv() {
  if [ -d "venv" ]; then
    echo "Activating existing venv..."
  else
    echo "Creating new venv..."
    python3 -m venv venv || { echo "Failed to create venv"; return 1; }
  fi

  source venv/bin/activate

  if [ -f "requirements.txt" ]; then
    echo "Installing requirements..."
    pip install --upgrade pip
    pip install -r requirements.txt
  fi
}

##### END TAVILY AWS TOOLS #####
