param(
    [int] $Port = 9000
)

python -m uvicorn app:app --app-dir "$PSScriptRoot" --host 127.0.0.1 --port $Port
