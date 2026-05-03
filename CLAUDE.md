# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Purpose

This is an OS setup project for a Linux desktop environment. It uses three coordinated agents: a lead orchestrator and two domain specialists.

## Multi-Agent Architecture

| Agent | Directory | Role |
|-------|-----------|------|
| **Lead Orchestrator** | `agents/lead-orchestrator/` | Intake, task decomposition, delegation, synthesis |
| Linux Specialist | `agents/linux-specialist/` | Base OS, packages, services, drivers, shell, dotfiles |
| Desktop Specialist | `agents/desktop-specialist/` | COSMIC, Hyprland, Wayland, GNOME, theming, display |

**Start with the Lead Orchestrator** for any new task. It will route work to the correct specialist(s), run parallel tasks when possible, and maintain shared state. Go directly to a specialist only when the domain is unambiguous and no coordination is needed.

Each agent has its own `CLAUDE.md` with deep domain context.

## Shared State

`shared/` holds files all agents may read or write:
- `shared/system-notes.md` — decisions, installed packages, known issues
- `shared/hardware.md` — machine specs, GPU, displays, peripherals

## Coordination

The Lead Orchestrator is responsible for cross-agent coordination. When a specialist makes a change that affects the other domain, it notes it in `shared/system-notes.md` and the Lead surfaces the dependency to the relevant agent.
