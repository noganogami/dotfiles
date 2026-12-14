# Default task: install and link
sync: link (update "all")

# Install/Update all tools from Brewfile
install-tools:
    brew bundle install --file=Brewfile
    proto install --config-mode global
    just update-nvim

# Link configuration files (idempotent and dynamic)
link:
    ./scripts/link_configs.sh

# Write config files from the source blocks in the org files under org/ (stops if a config file was edited directly)
tangle:
    @ORG_FILES="$(find org -name '*.org' | LC_ALL=C sort)" nvim --headless --clean -n -u scripts/tangle-init.lua -c "luafile scripts/tangle.lua"

# Write config files from the org files under org/, discarding direct edits to them
tangle-force:
    @ORG_TANGLE_FORCE=1 ORG_FILES="$(find org -name '*.org' | LC_ALL=C sort)" nvim --headless --clean -n -u scripts/tangle-init.lua -c "luafile scripts/tangle.lua"

# Show where config files differ from the org files under org/, without writing them
check:
    @ORG_TANGLE_CHECK=1 ORG_FILES="$(find org -name '*.org' | LC_ALL=C sort)" nvim --headless --clean -n -u scripts/tangle-init.lua -c "luafile scripts/tangle.lua"

# Update Neovim nightly for the current OS and architecture
update-nvim:
    ./scripts/install_nvim_nightly.sh

# Update all or specific tool
# Usage: 
#   just update         # Update everything (bundle + nvim + link)
#   just update deno    # Update only deno via brew
update name="all":
    @if [ "{{name}}" = "all" ]; then \
        just install-tools; \
    elif [ "{{name}}" = "neovim" ]; then \
        just update-nvim; \
    else \
        echo "Updating {{name}} via brew..."; \
        brew upgrade {{name}} || brew install {{name}}; \
    fi

# Help
help:
    @just --list
