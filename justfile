# Dotenv file for docker compose; override with e.g. `just env_file=.env up`
compose := "docker compose"

# Start Docker services
up:
    {{compose}} up -d
stop:
    {{compose}} stop
down:
    {{compose}} down
logs:
    {{compose}} logs
flogs:
    {{compose}} logs -f -t
serve:
    iex -S mix phx.server