<!-- OPENSPEC:START -->
# OpenSpec Instructions

These instructions are for AI assistants working in this project.

Always open `@/openspec/AGENTS.md` when the request:
- Mentions planning or proposals (words like proposal, spec, change, plan)
- Introduces new capabilities, breaking changes, architecture shifts, or big performance/security work
- Sounds ambiguous and you need the authoritative spec before coding

Use `@/openspec/AGENTS.md` to learn:
- How to create and apply change proposals
- Spec format and conventions
- Project structure and guidelines

Keep this managed block so 'openspec update' can refresh the instructions.

<!-- OPENSPEC:END -->

# Git Workflow Configuration

**IMPORTANT**: This project requires manual Git control. AI assistants MUST follow these rules:

## Prohibited Operations (Never Execute)
- ❌ `git add` - User will stage files manually
- ❌ `git commit` - User will create commits manually
- ❌ `git push` - User will push changes manually
- ❌ `git pull` - User will pull changes manually
- ❌ Any destructive Git operations

## Allowed Operations (Read-Only)
- ✅ `git status` - Check repository status
- ✅ `git diff` - View changes
- ✅ `git log` - View commit history
- ✅ `git show` - Show commit details
- ✅ `git branch` - List branches
- ✅ `git ls-files` - List tracked files

## Rationale
The user prefers to review all changes carefully before committing and wants full control over Git operations.

# Bluetooth Protocol Development Guidelines

**IMPORTANT**: This project is a Bluetooth SDK development project based on the Alloop Bluetooth Protocol. AI assistants MUST follow these guidelines when working on Bluetooth-related tasks:

## Required Documentation References

When working on ANY Bluetooth-related tasks, you MUST first read and reference these documents:

1. **@docs/Alloop蓝牙协议.md** - Authoritative Alloop Bluetooth Protocol specification
   - Data packet format (Type + Content + BCC)
   - Command definitions and response codes
   - Authorization flow (Step 0 & Step 1)
   - Service UUIDs and Characteristic UUIDs
   - All protocol commands and their payloads

2. **@README.md** - Project overview and SDK architecture
   - SDK layered architecture design
   - API usage examples
   - Platform configuration requirements
   - Development roadmap and completed features

## Trigger Conditions

You MUST read the protocol documentation when the task involves:
- Implementing or modifying Alloop protocol encoding/decoding logic
- Adding new Bluetooth commands or responses
- Working with device authorization, connection, or communication
- Implementing business managers (device status, measurement, data sync, etc.)
- Debugging protocol-related issues
- Designing new protocol-related APIs

## Protocol Implementation Principles

1. **Strict Protocol Compliance**: All implementations MUST strictly follow the Alloop protocol specification
2. **BCC Checksum**: Always use XOR checksum for data validation
3. **Big-Endian Byte Order**: Multi-byte values use big-endian format
4. **Response Matching**: Response command code = Request command code | 0x80
5. **Timeout Handling**: Commands marked with ★ require 5-second timeout
6. **No Frame Header**: Alloop protocol has NO frame header (0xAA 0x55), directly Type + Content + BCC

## Architecture Context

This project uses a layered architecture:
- **API Layer**: AlloopBlue (main entry), AlloopDevice (device instance)
- **Core Layer**: State/Device/Scanner managers, Protocol handler, Command queue
- **Adapter Layer**: FlutterBluePlusAdapter (wraps flutter_blue_plus)
- **Dependency Layer**: flutter_blue_plus

When implementing features, respect layer boundaries and use dependency inversion.

## State Management Constraint

**PROHIBITED**: Never introduce third-party state management libraries (Provider, Riverpod, GetX, Bloc, etc.)
**ALLOWED**: Only use Flutter native Stream and ValueNotifier for state management