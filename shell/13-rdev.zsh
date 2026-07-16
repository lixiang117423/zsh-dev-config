#!/bin/bash

# rdev - R Package Development Tools
# Command-line interface for R package development workflow

# ============================================
# Configuration
# ============================================

# Default values
RDEV_R_PATH=${RDEV_R_PATH:-$(command -v R 2>/dev/null)}
RDEV_VERBOSE=${RDEV_VERBOSE:-true}
RDEV_USE_EMOJI=${RDEV_USE_EMOJI:-true}
RDEV_LICENSE=${RDEV_LICENSE:-mit}

# ============================================
# Helper Functions
# ============================================

# Color codes
_rdev_color_red='\033[0;31m'
_rdev_color_green='\033[0;32m'
_rdev_color_yellow='\033[0;33m'
_rdev_color_blue='\033[0;34m'
_rdev_color_cyan='\033[0;36m'
_rdev_color_gray='\033[0;90m'
_rdev_color_reset='\033[0m'

# Emoji (enabled by default)
if [[ "$RDEV_USE_EMOJI" == "true" ]]; then
    _RDEV_SUCCESS="✅"
    _RDEV_ERROR="❌"
    _RDEV_WARNING="⚠️ "
    _RDEV_INFO="ℹ️ "
    _RDEV_PACKAGE="📦"
else
    _RDEV_SUCCESS="[OK]"
    _RDEV_ERROR="[ERROR]"
    _RDEV_WARNING="[WARN]"
    _RDEV_INFO="[INFO]"
    _RDEV_PACKAGE="[PKG]"
fi

# Print colored message
_rdev_print() {
    local color="$1"
    local emoji="$2"
    local message="$3"

    # Only print if VERBOSE is true or it's an error
    if [[ "$RDEV_VERBOSE" == "true" ]] || [[ "$color" == "$_rdev_color_red" ]]; then
        echo -e "${color}${emoji} ${message}${_rdev_color_reset}"
    fi
}

# Print success message
_rdev_success() {
    _rdev_print "$_rdev_color_green" "$_RDEV_SUCCESS" "$1"
}

# Print error message
_rdev_error() {
    _rdev_print "$_rdev_color_red" "$_RDEV_ERROR" "$1"
}

# Print warning message
_rdev_warning() {
    _rdev_print "$_rdev_color_yellow" "$_RDEV_WARNING" "$1"
}

# Print info message
_rdev_info() {
    _rdev_print "$_rdev_color_blue" "$_RDEV_INFO" "$1"
}

# Print section header
_rdev_section() {
    echo ""
    echo -e "${_rdev_color_cyan}${_RDEV_PACKAGE} $1${_rdev_color_reset}"
    echo -e "${_rdev_color_gray}$(printf '=%.0s' {1..60})${_rdev_color_reset}"
}

# Auto-detect GitHub info from git remote
_rdev_detect_github_info() {
    # If already set by config or env, skip detection
    if [[ -n "$RDEV_GITHUB_USER" ]] && [[ -n "$RDEV_GITHUB_REPO" ]]; then
        return 0
    fi

    # Try to get from git remote
    if git rev-parse --git-dir >/dev/null 2>&1; then
        local remote_url
        remote_url=$(git remote get-url origin 2>/dev/null)

        if [[ -n "$remote_url" ]]; then
            # Parse GitHub URL
            # Support formats:
            # - https://github.com/user/repo.git
            # - git@github.com:user/repo.git
            
            if [[ "$remote_url" =~ ^https://github\.com/([^/]+)/([^/\.]+) ]]; then
                RDEV_GITHUB_USER="${match[1]}"
                RDEV_GITHUB_REPO="${match[2]%.git}"
            elif [[ "$remote_url" =~ ^git@github\.com:([^/]+)/([^/\.]+) ]]; then
                RDEV_GITHUB_USER="${match[1]}"
                RDEV_GITHUB_REPO="${match[2]%.git}"
            fi

            if [[ -n "$RDEV_GITHUB_USER" ]] && [[ -n "$RDEV_GITHUB_REPO" ]]; then
                _rdev_info "Auto-detected GitHub: $RDEV_GITHUB_USER/$RDEV_GITHUB_REPO"
            fi
        fi
    fi

    return 0
}

# Load configuration file
_rdev_load_config() {
    local config_file=".rdevrc"

    if [[ -f "$config_file" ]]; then
        _rdev_info "Loading configuration from $config_file"
        source "$config_file"

        # Override defaults with config file values
        [[ -n "$R_PATH" ]] && RDEV_R_PATH="$R_PATH"
        [[ -n "$GITHUB_USER" ]] && RDEV_GITHUB_USER="$GITHUB_USER"
        [[ -n "$GITHUB_REPO" ]] && RDEV_GITHUB_REPO="$GITHUB_REPO"
        [[ -n "$LICENSE" ]] && RDEV_LICENSE="$LICENSE"
        [[ -n "$VERBOSE" ]] && RDEV_VERBOSE="$VERBOSE"
        [[ -n "$USE_EMOJI" ]] && RDEV_USE_EMOJI="$USE_EMOJI"

        _rdev_success "Configuration loaded"
        return 0
    else
        _rdev_info "No .rdevrc file found, using auto-detection and defaults"
        return 1
    fi
}

# Check if we're in an R package directory
_rdev_check_package() {
    if [[ ! -f "DESCRIPTION" ]]; then
        _rdev_error "Not an R package directory (DESCRIPTION file not found)"
        return 1
    fi
    return 0
}

# Get package name from DESCRIPTION
_rdev_get_package_name() {
    if [[ -f "DESCRIPTION" ]]; then
        grep "^Package:" DESCRIPTION | awk '{print $2}'
    else
        echo "unknown"
    fi
}

# Get package version from DESCRIPTION
_rdev_get_package_version() {
    if [[ -f "DESCRIPTION" ]]; then
        grep "^Version:" DESCRIPTION | awk '{print $2}'
    else
        echo "unknown"
    fi
}

# Check if setup.R exists
_rdev_check_setup_script() {
    if [[ ! -f "scripts/setup.R" ]]; then
        _rdev_warning "scripts/setup.R not found"
        _rdev_info "Some functions may not work properly"
        return 1
    fi
    return 0
}

# Execute R command with proper R path
_rdev_exec_r() {
    local r_code="$1"

    if command -v "$RDEV_R_PATH" >/dev/null 2>&1; then
        "$RDEV_R_PATH" --quiet --no-save -e "$r_code"
        return $?
    else
        _rdev_error "R interpreter not found: $RDEV_R_PATH"
        _rdev_info "Set RDEV_R_PATH environment variable or configure in .rdevrc"
        return 1
    fi
}

# ============================================
# Main Functions
# ============================================

# Format code and generate documentation
r_format_doc() {
    local show_help=false
    local no_format=false
    local no_doc=false

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help=true
                shift
                ;;
            --no-format)
                no_format=true
                shift
                ;;
            --no-doc)
                no_doc=true
                shift
                ;;
            *)
                _rdev_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    if [[ "$show_help" == true ]]; then
        cat << 'EOF'
📚 Format Code and Generate Documentation

Usage:
    r_format_doc [options]

Options:
    --no-format    Skip code formatting
    --no-doc       Skip documentation generation
    -h, --help     Show this help message

Description:
    Format all R code with styler and generate roxygen2 documentation.
    This is the most common development task.

Examples:
    r_format_doc                    # Format and document
    r_format_doc --no-format         # Only generate documentation
    r_format_doc --no-doc            # Only format code
EOF
        return 0
    fi

    _rdev_detect_github_info
    _rdev_load_config
    _rdev_check_package || return 1

    local pkg_name
    pkg_name=$(_rdev_get_package_name)

    _rdev_section "Formatting and Documenting: $pkg_name"

    # Check if setup.R exists
    if _rdev_check_setup_script; then
        # Use setup.R if available
        local r_cmd="source('scripts/setup.R')"

        if [[ "$no_format" == false ]]; then
            _rdev_info "Formatting code with styler..."
            if _rdev_exec_r "$r_cmd; format_package_code()"; then
                _rdev_success "Code formatted"
            else
                _rdev_error "Code formatting failed"
                return 1
            fi
        fi

        if [[ "$no_doc" == false ]]; then
            _rdev_info "Generating documentation with roxygen2..."
            if _rdev_exec_r "$r_cmd; generate_documentation()"; then
                _rdev_success "Documentation generated"
            else
                _rdev_error "Documentation generation failed"
                return 1
            fi
        fi
    else
        # Fallback: use roxygen2 directly
        if [[ "$no_doc" == false ]]; then
            _rdev_info "Generating documentation..."
            if _rdev_exec_r "roxygen2::roxygenise()"; then
                _rdev_success "Documentation generated"
            else
                _rdev_error "Documentation generation failed"
                return 1
            fi
        fi

        if [[ "$no_format" == false ]]; then
            _rdev_info "Formatting code..."
            if _rdev_exec_r "styler::style_dir('R')"; then
                _rdev_success "Code formatted"
            else
                _rdev_error "Code formatting failed"
                return 1
            fi
        fi
    fi

    _rdev_success "Format and document complete!"

    return 0
}

# Quick install package
r_install() {
    local show_help=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help=true
                shift
                ;;
            *)
                _rdev_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    if [[ "$show_help" == true ]]; then
        cat << 'EOF'
📦 Quick Install Package

Usage:
    r_install

Description:
    Quickly reinstall the package after making changes.
    Automatically generates documentation before installing.

Examples:
    r_install                  # Generate docs and install
EOF
        return 0
    fi

    _rdev_detect_github_info
    _rdev_load_config
    _rdev_check_package || return 1

    local pkg_name
    pkg_name=$(_rdev_get_package_name)

    _rdev_section "Installing: $pkg_name"

    # Generate documentation first
    _rdev_info "Generating documentation..."
    if _rdev_exec_r "roxygen2::roxygenise()"; then
        _rdev_success "Documentation generated"
    else
        _rdev_error "Documentation generation failed"
        return 1
    fi

    # Install package
    _rdev_info "Installing package..."
    if _rdev_exec_r "devtools::install_local(force = TRUE)"; then
        _rdev_success "Package installed: $pkg_name"
        return 0
    else
        _rdev_error "Installation failed"
        return 1
    fi
}

# Run package tests
r_test() {
    local show_help=false
    local filter=""

    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help=true
                shift
                ;;
            -f|--filter)
                filter="$2"
                shift 2
                ;;
            *)
                _rdev_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    if [[ "$show_help" == true ]]; then
        cat << 'EOF'
🧪 Run Package Tests

Usage:
    r_test [options]

Options:
    -f, --filter PATTERN    Run only tests matching pattern
    -h, --help              Show this help message

Description:
    Run package tests using testthat.

Examples:
    r_test                           # Run all tests
    r_test -f test_plot              # Run plot-related tests
EOF
        return 0
    fi

    _rdev_detect_github_info
    _rdev_load_config
    _rdev_check_package || return 1

    local pkg_name
    pkg_name=$(_rdev_get_package_name)

    _rdev_section "Running Tests: $pkg_name"

    local test_cmd="testthat::test()"
    [[ -n "$filter" ]] && test_cmd="testthat::test_file('$filter')"

    if _rdev_exec_r "$test_cmd"; then
        _rdev_success "All tests passed!"
        return 0
    else
        _rdev_warning "Some tests failed or had errors"
        return 1
    fi
}

# Show package status
r_status() {
    local show_help=false
    local verbose=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help=true
                shift
                ;;
            -v|--verbose)
                verbose=true
                shift
                ;;
            *)
                _rdev_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    if [[ "$show_help" == true ]]; then
        cat << 'EOF'
📊 Package Status

Usage:
    r_status [options]

Options:
    -v, --verbose    Show detailed information
    -h, --help       Show this help message

Description:
    Display current package information and configuration.

Examples:
    r_status                # Show basic status
    r_status --verbose      # Show detailed status
EOF
        return 0
    fi

    _rdev_detect_github_info
    _rdev_load_config > /dev/null 2>&1

    _rdev_section "Package Status"

    # Package information
    if [[ -f "DESCRIPTION" ]]; then
        echo -e "${_RDEV_PACKAGE} Package Information:"
        echo "  Name: $(_rdev_get_package_name)"
        echo "  Version: $(_rdev_get_package_version)"
        echo ""
    fi

    # Configuration
    echo -e "${_RDEV_INFO} Configuration:"
    echo "  R Path: $RDEV_R_PATH"
    
    # Show GitHub info (auto-detected or configured)
    if [[ -n "$RDEV_GITHUB_USER" ]] && [[ -n "$RDEV_GITHUB_REPO" ]]; then
        echo "  GitHub: $RDEV_GITHUB_USER/$RDEV_GITHUB_REPO"
    else
        echo "  GitHub: (not detected - not a git repo or no remote)"
    fi
    
    echo "  License: $RDEV_LICENSE"
    echo "  Verbose: $RDEV_VERBOSE"
    echo "  Emoji: $RDEV_USE_EMOJI"
    echo ""

    # Config file status
    if [[ -f ".rdevrc" ]]; then
        echo -e "${_RDEV_INFO} Config: .rdevrc found"
    else
        echo -e "${_RDEV_INFO} Config: Using auto-detection and defaults"
    fi
    echo ""

    # Git status
    if git rev-parse --git-dir >/dev/null 2>&1; then
        local branch
        branch=$(git branch --show-current)
        echo -e "${_RDEV_INFO} Git Status:"
        echo "  Branch: $branch"

        if [[ -n "$(git status --porcelain)" ]]; then
            echo "  Status: Dirty (uncommitted changes)"
        else
            echo "  Status: Clean"
        fi

        local commits_ahead
        commits_ahead=$(git rev-list --count @{u}..HEAD 2>/dev/null)
        if [[ -n "$commits_ahead" ]] && [[ "$commits_ahead" -gt 0 ]]; then
            echo "  Unpushed commits: $commits_ahead"
        fi
        echo ""
    fi

    # File structure
    if [[ "$verbose" == true ]]; then
        echo -e "${_RDEV_INFO} File Structure:"
        echo "  R files: $(find R -name '*.R' 2>/dev/null | wc -l | xargs)"
        echo "  Test files: $(find tests/testthat -name '*.R' 2>/dev/null | wc -l | xargs)"
        echo "  Man pages: $(find man -name '*.Rd' 2>/dev/null | wc -l | xargs)"
        echo ""
    fi

    return 0
}

# Initialize .rdevrc in current directory
r_init() {
    local show_help=false
    local create_config=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help=true
                shift
                ;;
            --config)
                create_config=true
                shift
                ;;
            *)
                _rdev_error "Unknown option: $1"
                return 1
                ;;
        esac
    done

    if [[ "$show_help" == true ]]; then
        cat << 'EOF'
🚀 Initialize rdev Configuration

Usage:
    r_init [--config]

Options:
    --config       Create .rdevrc configuration file
    -h, --help     Show this help message

Description:
    Initialize rdev for the current R package.
    By default, GitHub info is auto-detected from git remote.
    Use --config to create a .rdevrc file for custom settings.

Examples:
    r_init                   # Show initialization info
    r_init --config          # Create .rdevrc file
EOF
        return 0
    fi

    _rdev_detect_github_info

    echo ""
    echo -e "${_RDEV_PACKAGE} rdev Initialization"
    echo "==================================="
    echo ""
    echo "Current directory: $(pwd)"
    echo ""
    
    if [[ -f "DESCRIPTION" ]]; then
        _rdev_success "R package detected: $(_rdev_get_package_name)"
    else
        _rdev_warning "No DESCRIPTION file found - not an R package?"
    fi
    echo ""
    
    # Show detected GitHub info
    if git rev-parse --git-dir >/dev/null 2>&1; then
        _rdev_info "Git repository detected"
        
        if [[ -n "$RDEV_GITHUB_USER" ]] && [[ -n "$RDEV_GITHUB_REPO" ]]; then
            _rdev_success "GitHub auto-detected: $RDEV_GITHUB_USER/$RDEV_GITHUB_REPO"
        else
            _rdev_warning "GitHub remote not detected - add with: git remote add origin"
        fi
    else
        _rdev_warning "Not a git repository"
    fi
    echo ""
    
    # Config file creation
    if [[ "$create_config" == true ]]; then
        if [[ -f ".rdevrc" ]]; then
            _rdev_warning ".rdevrc already exists"
            return 1
        fi
        
        _rdev_info "Creating .rdevrc..."
        cat > .rdevrc << 'EOF'
# R Development Configuration
# This file contains project-specific settings for rdev tools

# R interpreter path（用 $(command -v R) 自动探测，避免硬编码 Apple Silicon 路径）
R_PATH=$(command -v R)

# GitHub information (optional - auto-detected from git remote)
# GITHUB_USER=your_username
# GITHUB_REPO=your_package

# Package license type
LICENSE=mit

# Output settings
VERBOSE=true
USE_EMOJI=true
EOF
        
        _rdev_success ".rdevrc created - customize it for your needs"
        _rdev_info "Most settings are optional - GitHub info is auto-detected"
    else
        echo "Next steps:"
        echo "  • Use rdev commands directly - GitHub info is auto-detected"
        echo "  • Run 'r_init --config' to create .rdevrc for custom settings"
        echo "  • Run 'r_status' to see package status"
    fi
    
    return 0
}

# Show help
rdev_help() {
    cat << 'EOF'
📦 rdev - R Package Development Tools

Available Commands:

Core Functions:
    r_format_doc        Format code and generate documentation
    r_install           Quick install package
    r_test              Run package tests
    r_status            Show package status
    r_init              Initialize rdev configuration

Help:
    rdev_help           Show this help message
    r_format_doc --help Show command-specific help

Configuration:
    GitHub info is AUTO-DETECTED from git remote - no config needed!
    Create .rdevrc only for custom settings (R path, license, etc.)

    Example .rdevrc:
        R_PATH=/opt/homebrew/bin/R
        LICENSE=mit
        VERBOSE=true
        USE_EMOJI=true

Environment Variables:
    RDEV_R_PATH          R interpreter path
    RDEV_VERBOSE         Enable verbose output
    RDEV_USE_EMOJI       Enable emoji in output

Examples:
    r_init                    # Initialize and show info
    r_status                  # Show package status
    r_format_doc              # Format and document
    r_install                 # Quick install
    r_test -f test_plot       # Run specific tests

For more information on each command:
    r_command --help
EOF
}

# Alias for help
r_help() {
    rdev_help
}
