#!/bin/bash

################################################################################
# Environment Setup Script
# 
# Purpose: Automated deployment of development environment and tools
# Author: Your Name
# Version: 1.0.0
# Last Updated: 2024
#
# This script installs and configures:
#   - Zsh and Oh My Zsh
#   - fzf and Zsh plugins
#   - Custom aliases
#   - Tmux with custom configuration
#
# Usage:
#   chmod +x setup_environment.sh
#   ./setup_environment.sh [options]
#
# Options:
#   --skip-zsh      Skip Zsh installation
#   --skip-tmux     Skip Tmux installation
#   --skip-plugins  Skip plugin installation
#   --help          Show this help message
################################################################################

set -e  # Exit immediately if a command exits with a non-zero status
set -u  # Treat unset variables as an error

################################################################################
# Configuration Variables
################################################################################

# Script metadata
readonly SCRIPT_VERSION="1.0.0"
readonly SCRIPT_NAME="$(basename "$0")"

# Color codes for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly MAGENTA='\033[0;35m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m' # No Color

# Installation flags (can be modified by command-line options)
INSTALL_ZSH=true
INSTALL_TMUX=true
INSTALL_PLUGINS=true
INSTALL_ALIASES=true

# OS detection variables
OS=""
PKG_MANAGER=""

# Directory paths
readonly HOME_DIR="$HOME"
readonly WORKSPACE_DIR="$HOME_DIR/workspace"
readonly WORKSPACE2_DIR="$HOME_DIR/workspace2"
readonly DOWNLOADS_DIR="$HOME_DIR/Downloads"
readonly DOCUMENTS_DIR="$HOME_DIR/Documents"
readonly CONFIG_DIR="$HOME_DIR/.config"
readonly TMUX_CONFIG_DIR="$CONFIG_DIR/tmux"
readonly TMUX_PLUGINS_DIR="$TMUX_CONFIG_DIR/plugins"

# Oh My Zsh paths
readonly OMZ_DIR="$HOME_DIR/.oh-my-zsh"
readonly OMZ_CUSTOM="${ZSH_CUSTOM:-$OMZ_DIR/custom}"

# Zsh configuration
readonly ZSHRC_FILE="$HOME_DIR/.zshrc"
readonly ZSH_THEME="ys"
readonly ZSH_PLUGINS=(git z fzf zsh-autosuggestions zsh-syntax-highlighting)

# Git repositories
readonly FZF_REPO="https://github.com/junegunn/fzf.git"
readonly ZSH_AUTOSUGGESTIONS_REPO="https://github.com/zsh-users/zsh-autosuggestions"
readonly ZSH_SYNTAX_HIGHLIGHTING_REPO="https://github.com/zsh-users/zsh-syntax-highlighting.git"
readonly OMZ_INSTALL_URL="https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh"
readonly CATPPUCCIN_REPO="https://github.com/catppuccin/tmux.git"
readonly TMUX_CPU_REPO="https://github.com/tmux-plugins/tmux-cpu"

################################################################################
# Utility Functions
################################################################################

# Print colored message
print_message() {
    local color=$1
    shift
    echo -e "${color}$*${NC}"
}

# Print info message
print_info() {
    print_message "$CYAN" "[INFO] $*"
}

# Print success message
print_success() {
    print_message "$GREEN" "[SUCCESS] $*"
}

# Print warning message
print_warning() {
    print_message "$YELLOW" "[WARNING] $*"
}

# Print error message
print_error() {
    print_message "$RED" "[ERROR] $*"
}

# Print section header
print_header() {
    echo ""
    print_message "$MAGENTA" "=========================================="
    print_message "$MAGENTA" "$*"
    print_message "$MAGENTA" "=========================================="
}

# Print step header
print_step() {
    echo ""
    print_message "$BLUE" "===> $*"
}

# Check if command exists
command_exists() {
    command -v "$1" &> /dev/null
}

# Check if directory exists
dir_exists() {
    [ -d "$1" ]
}

# Check if file exists
file_exists() {
    [ -f "$1" ]
}

# Create directory if it doesn't exist
ensure_dir() {
    if ! dir_exists "$1"; then
        mkdir -p "$1"
        print_info "Created directory: $1"
    fi
}

# Backup file with timestamp
backup_file() {
    local file=$1
    if file_exists "$file"; then
        local backup="${file}.backup.$(date +%Y%m%d_%H%M%S)"
        cp "$file" "$backup"
        print_info "Backed up $file to $backup"
    fi
}

################################################################################
# Display Functions
################################################################################

# Show help message
show_help() {
    cat << EOF
$SCRIPT_NAME - Environment Setup Script v$SCRIPT_VERSION

Usage: $SCRIPT_NAME [OPTIONS]

Options:
    --skip-zsh          Skip Zsh and Oh My Zsh installation
    --skip-tmux         Skip Tmux installation and configuration
    --skip-plugins      Skip plugin installation (fzf, zsh plugins)
    --skip-aliases      Skip custom aliases setup
    --help, -h          Display this help message
    --version, -v       Display script version

Examples:
    $SCRIPT_NAME                    # Install everything
    $SCRIPT_NAME --skip-tmux        # Install everything except Tmux
    $SCRIPT_NAME --skip-zsh         # Install everything except Zsh

EOF
}

# Show script version
show_version() {
    echo "$SCRIPT_NAME version $SCRIPT_VERSION"
}

################################################################################
# OS Detection
################################################################################

# Detect operating system and package manager
detect_os() {
    print_step "Detecting operating system..."
    
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if file_exists "/etc/debian_version"; then
            OS="debian"
            PKG_MANAGER="apt-get"
            print_info "Detected OS: Debian/Ubuntu"
        elif file_exists "/etc/redhat-release"; then
            OS="redhat"
            PKG_MANAGER="yum"
            print_info "Detected OS: RedHat/CentOS/Fedora"
        elif file_exists "/etc/arch-release"; then
            OS="arch"
            PKG_MANAGER="pacman"
            print_info "Detected OS: Arch Linux"
        else
            OS="linux"
            PKG_MANAGER="apt-get"
            print_warning "Unknown Linux distribution, defaulting to apt-get"
        fi
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        PKG_MANAGER="brew"
        print_info "Detected OS: macOS"
    else
        OS="unknown"
        PKG_MANAGER="unknown"
        print_error "Unsupported operating system: $OSTYPE"
        exit 1
    fi
}

# Install package using system package manager
install_package() {
    local package=$1
    
    print_info "Installing package: $package"
    
    case "$PKG_MANAGER" in
        apt-get)
            sudo apt-get update -qq
            sudo apt-get install -y "$package"
            ;;
        yum)
            sudo yum install -y "$package"
            ;;
        pacman)
            sudo pacman -S --noconfirm "$package"
            ;;
        brew)
            brew install "$package"
            ;;
        *)
            print_error "Unknown package manager: $PKG_MANAGER"
            return 1
            ;;
    esac
}

################################################################################
# Zsh Installation
################################################################################

# Install Zsh shell
install_zsh_shell() {
    print_step "Installing Zsh shell..."
    
    if command_exists zsh; then
        print_info "Zsh is already installed"
        zsh --version
        return 0
    fi
    
    install_package zsh
    print_success "Zsh installation completed"
}

# Install Oh My Zsh framework
install_oh_my_zsh() {
    print_step "Installing Oh My Zsh..."
    
    if dir_exists "$OMZ_DIR"; then
        print_info "Oh My Zsh is already installed"
        return 0
    fi
    
    print_info "Downloading and installing Oh My Zsh..."
    sh -c "$(curl -fsSL $OMZ_INSTALL_URL)" "" --unattended
    
    print_success "Oh My Zsh installation completed"
}

# Configure Zsh theme
configure_zsh_theme() {
    print_step "Configuring Zsh theme..."
    
    if ! file_exists "$ZSHRC_FILE"; then
        print_warning ".zshrc file not found"
        return 1
    fi
    
    backup_file "$ZSHRC_FILE"
    
    # Set theme to ys
    sed -i.tmp "s/^ZSH_THEME=.*/ZSH_THEME=\"$ZSH_THEME\"/" "$ZSHRC_FILE"
    rm -f "${ZSHRC_FILE}.tmp"
    
    print_success "Set Zsh theme to: $ZSH_THEME"
}

# Main Zsh installation function
install_zsh() {
    if [ "$INSTALL_ZSH" = false ]; then
        print_warning "Skipping Zsh installation (--skip-zsh flag set)"
        return 0
    fi
    
    print_header "Step 1/4: Installing Zsh and Oh My Zsh"
    
    install_zsh_shell
    install_oh_my_zsh
    configure_zsh_theme
    
    print_success "Zsh setup completed"
}

################################################################################
# Plugin Installation
################################################################################

# Install fzf fuzzy finder
install_fzf() {
    print_step "Installing fzf..."
    
    local fzf_dir="$HOME_DIR/.fzf"
    
    if dir_exists "$fzf_dir"; then
        print_info "fzf is already installed"
        return 0
    fi
    
    print_info "Cloning fzf repository..."
    git clone --depth 1 "$FZF_REPO" "$fzf_dir"
    
    print_info "Running fzf installer..."
    "$fzf_dir/install" --all --no-bash --no-fish
    
    print_success "fzf installation completed"
}

# Install zsh-autosuggestions plugin
install_zsh_autosuggestions() {
    print_step "Installing zsh-autosuggestions..."
    
    local plugin_dir="$OMZ_CUSTOM/plugins/zsh-autosuggestions"
    
    if dir_exists "$plugin_dir"; then
        print_info "zsh-autosuggestions is already installed"
        return 0
    fi
    
    print_info "Cloning zsh-autosuggestions repository..."
    git clone "$ZSH_AUTOSUGGESTIONS_REPO" "$plugin_dir"
    
    print_success "zsh-autosuggestions installation completed"
}

# Install zsh-syntax-highlighting plugin
install_zsh_syntax_highlighting() {
    print_step "Installing zsh-syntax-highlighting..."
    
    local plugin_dir="$OMZ_CUSTOM/plugins/zsh-syntax-highlighting"
    
    if dir_exists "$plugin_dir"; then
        print_info "zsh-syntax-highlighting is already installed"
        return 0
    fi
    
    print_info "Cloning zsh-syntax-highlighting repository..."
    git clone "$ZSH_SYNTAX_HIGHLIGHTING_REPO" "$plugin_dir"
    
    print_success "zsh-syntax-highlighting installation completed"
}

# Update Zsh plugins in .zshrc
update_zsh_plugins() {
    print_step "Updating Zsh plugins configuration..."
    
    if ! file_exists "$ZSHRC_FILE"; then
        print_warning ".zshrc file not found"
        return 1
    fi
    
    backup_file "$ZSHRC_FILE"
    
    # Build plugins string
    local plugins_str="plugins=(${ZSH_PLUGINS[*]})"
    
    # Replace plugins line
    sed -i.tmp "/^plugins=/c\\
$plugins_str" "$ZSHRC_FILE"
    rm -f "${ZSHRC_FILE}.tmp"
    
    print_success "Updated plugins: ${ZSH_PLUGINS[*]}"
}

# Main plugins installation function
install_plugins() {
    if [ "$INSTALL_PLUGINS" = false ]; then
        print_warning "Skipping plugins installation (--skip-plugins flag set)"
        return 0
    fi
    
    print_header "Step 2/4: Installing fzf and Zsh Plugins"
    
    install_fzf
    install_zsh_autosuggestions
    install_zsh_syntax_highlighting
    update_zsh_plugins
    
    print_success "Plugins setup completed"
}

################################################################################
# Aliases Configuration
################################################################################

# Create workspace directories
create_workspace_directories() {
    print_step "Creating workspace directories..."
    
    ensure_dir "$WORKSPACE_DIR"
    ensure_dir "$WORKSPACE2_DIR"
    ensure_dir "$DOWNLOADS_DIR"
    ensure_dir "$DOCUMENTS_DIR"
    
    print_success "Workspace directories created"
}

# Add custom aliases to .zshrc
add_custom_aliases() {
    print_step "Adding custom aliases..."
    
    if ! file_exists "$ZSHRC_FILE"; then
        print_warning ".zshrc file not found"
        return 1
    fi
    
    # Check if aliases already exist
    if grep -q "# Custom aliases for workspace navigation" "$ZSHRC_FILE"; then
        print_info "Custom aliases already exist in .zshrc"
        return 0
    fi
    
    # Add aliases section
    cat >> "$ZSHRC_FILE" << 'EOF'

################################################################################
# Custom aliases for workspace navigation
################################################################################
alias w='cd ~/workspace'
alias ww='cd ~/workspace2'
alias dl='cd ~/Downloads'
alias dm='cd ~/Documents'

EOF
    
    print_success "Custom aliases added to .zshrc"
}

# Main aliases setup function
setup_aliases() {
    if [ "$INSTALL_ALIASES" = false ]; then
        print_warning "Skipping aliases setup (--skip-aliases flag set)"
        return 0
    fi
    
    print_header "Step 3/4: Setting Up Custom Aliases"
    
    create_workspace_directories
    add_custom_aliases
    
    print_success "Aliases setup completed"
}

################################################################################
# Tmux Installation
################################################################################

# Install tmux terminal multiplexer
install_tmux_package() {
    print_step "Installing Tmux..."
    
    if command_exists tmux; then
        print_info "Tmux is already installed"
        tmux -V
        return 0
    fi
    
    # Install tmux and xclip (for clipboard support on Linux)
    if [ "$OS" = "macos" ]; then
        install_package tmux
    else
        install_package tmux
        install_package xclip
    fi
    
    print_success "Tmux installation completed"
}

# Install Catppuccin theme for Tmux
install_catppuccin_theme() {
    print_step "Installing Catppuccin theme..."
    
    local theme_dir="$TMUX_PLUGINS_DIR/catppuccin"
    
    if dir_exists "$theme_dir"; then
        print_info "Catppuccin theme is already installed"
        return 0
    fi
    
    ensure_dir "$TMUX_PLUGINS_DIR"
    
    print_info "Cloning Catppuccin repository..."
    git clone "$CATPPUCCIN_REPO" "$theme_dir"
    
    print_success "Catppuccin theme installation completed"
}

# Install tmux-cpu plugin
install_tmux_cpu_plugin() {
    print_step "Installing tmux-cpu plugin..."
    
    local plugin_dir="$TMUX_PLUGINS_DIR/tmux-plugins/tmux-cpu"
    
    if dir_exists "$plugin_dir"; then
        print_info "tmux-cpu plugin is already installed"
        return 0
    fi
    
    ensure_dir "$TMUX_PLUGINS_DIR/tmux-plugins"
    
    print_info "Cloning tmux-cpu repository..."
    git clone "$TMUX_CPU_REPO" "$plugin_dir"
    
    print_success "tmux-cpu plugin installation completed"
}

# Create Tmux configuration file
create_tmux_config() {
    print_step "Creating Tmux configuration..."
    
    local tmux_conf="$HOME_DIR/.tmux.conf"
    
    if file_exists "$tmux_conf"; then
        backup_file "$tmux_conf"
    fi
    
    cat > "$tmux_conf" << 'EOF'
################################################################################
# Tmux Configuration File
# Location: ~/.tmux.conf
################################################################################

# Basic settings
set -g mouse on
set -s focus-events on
set -q -g status-utf8 on
setw -q -g utf8 on
set -g status-keys emacs
set -g mode-keys vi

################################################################################
# Prefix Key Configuration
################################################################################
unbind C-b
set -g prefix 'C-s'

################################################################################
# Copy Mode Configuration
################################################################################
bind -n M-v copy-mode
bind p paste-buffer

# Clipboard integration (requires xclip on Linux)
bind-key -n -T copy-mode-vi Enter send-keys -X copy-pipe 'xclip -i -sel p -f | xclip -i -sel c'
bind-key -n -T copy-mode-vi MouseDragEnd1Pane send-keys -X copy-pipe 'xclip -i -sel p -f | xclip -i -sel c'

# Copy mode key bindings
bind -T copy-mode-vi v send-keys -X begin-selection
bind -T copy-mode-vi C-v send-keys -X rectangle-toggle
bind -T copy-mode-vi K send-keys -N 5 -X cursor-up
bind -T copy-mode-vi J send-keys -N 5 -X cursor-down
bind -T copy-mode-vi H send-keys -X start-of-line
bind -T copy-mode-vi L send-keys -X end-of-line
bind -T copy-mode-vi Y send-keys -X copy-end-of-line
bind -T copy-mode-vi y send-keys -X copy-selection-and-cancel
bind -T copy-mode-vi = send-keys -X search-again
bind -T copy-mode-vi = send-keys -X search-reverse

################################################################################
# Window Navigation
################################################################################
bind -n M-p previous-window
bind -n M-n next-window
bind -n M-o new-window

################################################################################
# Pane Navigation
################################################################################
bind -n M-h select-pane -L
bind -n M-j select-pane -D
bind -n M-k select-pane -U
bind -n M-l select-pane -R
bind -n M-f resize-pane -Z

################################################################################
# Pane Splitting (maintains current path)
################################################################################
bind k split-window -vb -c "#{pane_current_path}"
bind j split-window -v -c "#{pane_current_path}"
bind h split-window -hb -c "#{pane_current_path}"
bind l split-window -h -c "#{pane_current_path}"

################################################################################
# Color and Theme Configuration
################################################################################
set -g default-terminal "tmux-256color"
set -g @catppuccin_flavour 'mocha'
set -g @catppuccin_window_status_style "rounded"

# Load Catppuccin theme
run ~/.config/tmux/plugins/catppuccin/tmux/catppuccin.tmux

################################################################################
# Status Bar Configuration
################################################################################
set -g status-right-length 100
set -g status-left-length 100
set -g status-left ""
set -g status-right "#{E:@catppuccin_status_application}"
set -agF status-right "#{E:@catppuccin_status_cpu}"
set -agF status-right "#{E:@catppuccin_status_mem}"
set -ag status-right "#{E:@catppuccin_status_session}"
set -ag status-right "#{E:@catppuccin_status_uptime}"
set -agF status-right "#{E:@catppuccin_status_battery}"

# Load tmux-cpu plugin
run ~/.config/tmux/plugins/tmux-plugins/tmux-cpu/cpu.tmux

################################################################################
# End of Configuration
################################################################################
EOF
    
    print_success "Tmux configuration file created at: $tmux_conf"
}

# Main Tmux installation function
install_tmux() {
    if [ "$INSTALL_TMUX" = false ]; then
        print_warning "Skipping Tmux installation (--skip-tmux flag set)"
        return 0
    fi
    
    print_header "Step 4/4: Installing and Configuring Tmux"
    
    install_tmux_package
    install_catppuccin_theme
    install_tmux_cpu_plugin
    create_tmux_config
    
    print_success "Tmux setup completed"
}

################################################################################
# Finalization
################################################################################

# Set Zsh as default shell
set_default_shell() {
    print_step "Setting Zsh as default shell..."
    
    if [ "$SHELL" = "$(command -v zsh)" ]; then
        print_info "Zsh is already the default shell"
        return 0
    fi
    
    if ! command_exists zsh; then
        print_warning "Zsh is not installed, skipping shell change"
        return 1
    fi
    
    print_info "Changing default shell to Zsh..."
    chsh -s "$(command -v zsh)"
    
    print_success "Default shell changed to Zsh"
}

# Display installation summary
show_summary() {
    print_header "Installation Summary"
    
    echo ""
    print_success "Environment setup completed successfully!"
    echo ""
    
    print_info "Installed components:"
    [ "$INSTALL_ZSH" = true ] && echo "  ✓ Zsh and Oh My Zsh (theme: $ZSH_THEME)"
    [ "$INSTALL_PLUGINS" = true ] && echo "  ✓ fzf fuzzy finder"
    [ "$INSTALL_PLUGINS" = true ] && echo "  ✓ zsh-autosuggestions plugin"
    [ "$INSTALL_PLUGINS" = true ] && echo "  ✓ zsh-syntax-highlighting plugin"
    [ "$INSTALL_ALIASES" = true ] && echo "  ✓ Custom aliases (w, ww, dl, dm)"
    [ "$INSTALL_TMUX" = true ] && echo "  ✓ Tmux with custom configuration"
    echo ""
    
    print_warning "Next steps:"
    echo "  1. Reload your Zsh configuration:"
    echo "     $ source ~/.zshrc"
    echo ""
    echo "  2. Or restart your terminal session"
    echo ""
    echo "  3. Start using Tmux:"
    echo "     $ tmux"
    echo ""
    
    print_info "For more customization, edit the following files:"
    echo "  - Zsh:  ~/.zshrc"
    echo "  - Tmux: ~/.tmux.conf"
    echo ""
}

# Cleanup function (called on script exit)
cleanup() {
    local exit_code=$?
    if [ $exit_code -ne 0 ]; then
        print_error "Script exited with error code: $exit_code"
    fi
}

################################################################################
# Command-line Argument Parsing
################################################################################

parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-zsh)
                INSTALL_ZSH=false
                shift
                ;;
            --skip-tmux)
                INSTALL_TMUX=false
                shift
                ;;
            --skip-plugins)
                INSTALL_PLUGINS=false
                shift
                ;;
            --skip-aliases)
                INSTALL_ALIASES=false
                shift
                ;;
            --help|-h)
                show_help
                exit 0
                ;;
            --version|-v)
                show_version
                exit 0
                ;;
            *)
                print_error "Unknown option: $1"
                echo "Use --help for usage information"
                exit 1
                ;;
        esac
    done
}

################################################################################
# Main Function
################################################################################

main() {
    # Set trap for cleanup
    trap cleanup EXIT
    
    # Parse command-line arguments
    parse_arguments "$@"
    
    # Print welcome message
    print_header "Environment Setup Script v$SCRIPT_VERSION"
    
    # Detect operating system
    detect_os
    
    # Run installation steps
    install_zsh
    install_plugins
    setup_aliases
    install_tmux
    
    # Finalize setup
    set_default_shell
    show_summary
    
    print_success "All done! Enjoy your new environment!"
}

################################################################################
# Script Entry Point
################################################################################

main "$@"
