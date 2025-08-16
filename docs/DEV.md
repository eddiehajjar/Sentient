# Development Guide

## Getting Started

### Prerequisites
- Python 3.11+ with virtual environment support
- Node.js 18+ (via nvm or system install)
- npm (for dependency installation)

### Quick Start

#### Start API Server
```bash
make api
```
- Starts FastAPI server on http://localhost:8000
- API docs: http://localhost:8000/docs
- Auto-reloads on code changes

#### Start Web App
```bash
make web
```
- Starts Vite dev server on http://localhost:5173
- Auto-reloads on code changes

#### Start Both (with tmux)
```bash
make up
```
- Opens both servers in a tmux session
- Requires tmux to be installed

### Manual Commands

If you prefer to run commands directly:

```bash
# API
bash scripts/dev_api.sh

# Web
bash scripts/dev_web.sh
```

## Troubleshooting

### Port Conflicts
- **Port 8000**: API server - check if another service is using it
- **Port 5173**: Web server - Vite will automatically find an available port

### Node.js Issues
- Scripts automatically detect Node.js from nvm or system install
- If you get "Node.js not found", install via:
  - nvm: `curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash`
  - Or download from https://nodejs.org/

### Python Virtual Environment
- API script expects `.venv` in `services/ingest/`
- If missing: `cd services/ingest && python -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt`

### Dependencies
- **API**: Automatically uses venv and requirements.txt
- **Web**: Automatically runs `npm install` if node_modules missing

### Shell Issues
- Scripts use `/bin/bash` to avoid zsh configuration problems
- VSCode tasks configured to use bash explicitly
- No need to source ~/.zshrc or nvm manually

## Project Structure

```
internal-data-streaming/
├── services/ingest/     # FastAPI backend
│   ├── app/            # Application code
│   ├── tests/          # Test suite
│   └── .venv/          # Python virtual environment
├── apps/web/           # React/Vite frontend
│   ├── src/            # Source code
│   └── node_modules/   # Dependencies
├── scripts/            # Development scripts
│   ├── dev_api.sh      # API server script
│   └── dev_web.sh      # Web server script
└── Makefile            # Development commands
```

## Logs and Output

- **API logs**: Displayed in terminal running `make api`
- **Web logs**: Displayed in terminal running `make web`
- **Build errors**: Check terminal output for detailed error messages
- **API errors**: Check http://localhost:8000/docs for endpoint testing
