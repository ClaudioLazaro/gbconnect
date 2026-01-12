# =============================================================================
# gbconnect - Makefile
# =============================================================================
# Convenience commands for building and managing the gbconnect container

.PHONY: help build build-no-cache up down start stop restart logs shell connect disconnect status clean prune setup

# Default target
.DEFAULT_GOAL := help

# Variables
IMAGE_NAME := clazar/gbconnect
IMAGE_TAG := latest
COMPOSE := docker-compose
DOCKER := docker

# Color output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

# =============================================================================
# Help
# =============================================================================

help: ## Show this help message
	@echo "$(BLUE)gbconnect - Makefile Commands$(NC)"
	@echo ""
	@echo "$(YELLOW)Usage:$(NC)"
	@echo "  make [target]"
	@echo ""
	@echo "$(YELLOW)Available targets:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-20s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo "$(YELLOW)Examples:$(NC)"
	@echo "  make build        # Build the Docker image"
	@echo "  make up           # Start the container"
	@echo "  make connect      # Connect to VPN"
	@echo "  make logs         # View container logs"
	@echo ""

# =============================================================================
# Build Commands
# =============================================================================

build: ## Build the Docker image
	@echo "$(BLUE)Building Docker image...$(NC)"
	./build.sh
	@echo "$(GREEN)Build complete!$(NC)"

build-no-cache: ## Build the Docker image without cache
	@echo "$(BLUE)Building Docker image (no cache)...$(NC)"
	./build.sh --no-cache
	@echo "$(GREEN)Build complete!$(NC)"

push: ## Build and push the image to registry
	@echo "$(BLUE)Building and pushing image...$(NC)"
	./build.sh --push
	@echo "$(GREEN)Push complete!$(NC)"

# =============================================================================
# Docker Compose Commands
# =============================================================================

setup: ## Initial setup - create .env from example
	@if [ ! -f .env ]; then \
		echo "$(BLUE)Creating .env file from example...$(NC)"; \
		cp .env.example .env; \
		echo "$(YELLOW)Please edit .env and set your VPNSITE$(NC)"; \
	else \
		echo "$(YELLOW).env already exists$(NC)"; \
	fi
	@mkdir -p data/pidgin data/shared
	@echo "$(GREEN)Setup complete!$(NC)"

up: ## Start the container in background
	@echo "$(BLUE)Starting container...$(NC)"
	$(COMPOSE) up -d
	@echo "$(GREEN)Container started!$(NC)"

down: ## Stop and remove the container
	@echo "$(BLUE)Stopping container...$(NC)"
	$(COMPOSE) down
	@echo "$(GREEN)Container stopped!$(NC)"

start: ## Start existing container
	@echo "$(BLUE)Starting container...$(NC)"
	$(COMPOSE) start
	@echo "$(GREEN)Container started!$(NC)"

stop: ## Stop the container
	@echo "$(BLUE)Stopping container...$(NC)"
	$(COMPOSE) stop
	@echo "$(GREEN)Container stopped!$(NC)"

restart: ## Restart the container
	@echo "$(BLUE)Restarting container...$(NC)"
	$(COMPOSE) restart
	@echo "$(GREEN)Container restarted!$(NC)"

# =============================================================================
# VPN Commands
# =============================================================================

connect: ## Connect to VPN
	@echo "$(BLUE)Connecting to VPN...$(NC)"
	$(COMPOSE) exec gbconnect /entrypoint.sh --connect

disconnect: ## Disconnect from VPN
	@echo "$(BLUE)Disconnecting from VPN...$(NC)"
	$(COMPOSE) exec gbconnect /entrypoint.sh --disconnect

status: ## Check VPN connection status
	@$(COMPOSE) exec gbconnect /entrypoint.sh --status

# =============================================================================
# Container Commands
# =============================================================================

shell: ## Open bash shell in the container
	@echo "$(BLUE)Opening shell...$(NC)"
	$(COMPOSE) exec gbconnect /bin/bash

logs: ## View container logs
	$(COMPOSE) logs -f gbconnect

logs-tail: ## View last 50 lines of logs
	$(COMPOSE) logs --tail=50 gbconnect

ps: ## Show running containers
	$(COMPOSE) ps

# =============================================================================
# Maintenance Commands
# =============================================================================

clean: ## Remove stopped containers and data
	@echo "$(YELLOW)Warning: This will remove container and volumes!$(NC)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		echo "$(BLUE)Cleaning up...$(NC)"; \
		$(COMPOSE) down -v; \
		echo "$(GREEN)Cleanup complete!$(NC)"; \
	else \
		echo "$(YELLOW)Cleanup cancelled$(NC)"; \
	fi

prune: ## Remove unused Docker resources
	@echo "$(YELLOW)Warning: This will remove unused Docker images, containers, and networks!$(NC)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		echo "$(BLUE)Pruning Docker resources...$(NC)"; \
		$(DOCKER) system prune -af; \
		echo "$(GREEN)Prune complete!$(NC)"; \
	else \
		echo "$(YELLOW)Prune cancelled$(NC)"; \
	fi

# =============================================================================
# Development Commands
# =============================================================================

validate: ## Validate Dockerfile and docker-compose.yml
	@echo "$(BLUE)Validating configuration files...$(NC)"
	@if command -v hadolint > /dev/null; then \
		echo "Checking Dockerfile..."; \
		hadolint Dockerfile || true; \
	else \
		echo "$(YELLOW)hadolint not installed, skipping Dockerfile validation$(NC)"; \
	fi
	@echo "Validating docker-compose.yml..."
	$(COMPOSE) config > /dev/null && echo "$(GREEN)docker-compose.yml is valid$(NC)" || echo "$(RED)docker-compose.yml has errors$(NC)"

test: ## Run basic tests
	@echo "$(BLUE)Running basic tests...$(NC)"
	@echo "1. Checking if container can start..."
	$(COMPOSE) up -d
	@sleep 5
	@echo "2. Checking container health..."
	$(COMPOSE) ps | grep -q "healthy" && echo "$(GREEN)✓ Container is healthy$(NC)" || echo "$(RED)✗ Container is unhealthy$(NC)"
	@echo "3. Testing entrypoint script..."
	$(COMPOSE) exec -T gbconnect /entrypoint.sh --help > /dev/null && echo "$(GREEN)✓ Entrypoint script works$(NC)" || echo "$(RED)✗ Entrypoint script failed$(NC)"
	@echo "$(GREEN)Tests complete!$(NC)"

# =============================================================================
# Info Commands
# =============================================================================

info: ## Show container information
	@echo "$(BLUE)Container Information:$(NC)"
	@echo ""
	@echo "$(YELLOW)Image:$(NC) $(IMAGE_NAME):$(IMAGE_TAG)"
	@echo "$(YELLOW)Status:$(NC)"
	@$(COMPOSE) ps
	@echo ""
	@if $(COMPOSE) ps | grep -q "Up"; then \
		echo "$(YELLOW)Resource Usage:$(NC)"; \
		$(DOCKER) stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}" gbconnect 2>/dev/null || echo "Container not running"; \
	fi

version: ## Show version information
	@echo "$(BLUE)Version Information:$(NC)"
	@echo ""
	@echo "Docker version:"
	@$(DOCKER) --version
	@echo ""
	@echo "Docker Compose version:"
	@$(COMPOSE) --version
	@echo ""
	@echo "Image version:"
	@$(DOCKER) images $(IMAGE_NAME) --format "{{.Tag}}\t{{.Size}}\t{{.CreatedAt}}" 2>/dev/null | head -1 || echo "Image not built"

# =============================================================================
# X11 Commands
# =============================================================================

x11-setup: ## Setup X11 forwarding
	@echo "$(BLUE)Setting up X11 forwarding...$(NC)"
	@xhost +local:docker
	@echo "$(GREEN)X11 forwarding enabled!$(NC)"
	@echo "$(YELLOW)Note: This allows Docker containers to access your display$(NC)"

x11-reset: ## Reset X11 permissions
	@echo "$(BLUE)Resetting X11 permissions...$(NC)"
	@xhost -local:docker
	@echo "$(GREEN)X11 permissions reset!$(NC)"
