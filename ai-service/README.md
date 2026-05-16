# ServisPilot Local AI

Bu servis OpenAI yerine lokal model calistirmak icin eklenmistir. Varsayilan
LLM katmani Ollama uzerinden `qwen3:0.6b` modelini kullanir; model lokal
calistigi icin harici token maliyeti veya API kotasi yoktur.

## Veri seti

Ilk model AI4I 2020 Predictive Maintenance dataseti ile egitilir. Dataset
10.000 makine kaydi ve su ariza etiketlerini icerir:

- `TWF`: tool wear failure
- `HDF`: heat dissipation failure
- `PWF`: power failure
- `OSF`: overstrain failure
- `RNF`: random failure

Kaynaklar:

- UCI: https://archive.ics.uci.edu/dataset/601/ai4i+2020+predictive+maintenance+dataset
- Kaggle alternatifi: https://www.kaggle.com/datasets/abdulbasit551/predictive-maintenance-ai4i-2020-uci

## Kurulum

```powershell
pip install -r .\ai-service\requirements.txt
python .\ai-service\train_ai4i.py
ollama pull qwen3:0.6b
$env:SERVISPILOT_LLM_ENABLED="true"
$env:SERVISPILOT_OLLAMA_BASE_URL="http://127.0.0.1:11434"
$env:SERVISPILOT_OLLAMA_MODEL="qwen3:0.6b"
.\ai-service\start.ps1
```

Backend icin ayri bir terminalde:

```powershell
$env:Ai__Local__Enabled="true"
$env:Ai__Local__BaseUrl="http://127.0.0.1:9000"
$env:Ai__Transcription__Provider="local-http"
```

LLM ayarlari:

```powershell
$env:SERVISPILOT_LLM_ENABLED="true"
$env:SERVISPILOT_OLLAMA_BASE_URL="http://127.0.0.1:11434"
$env:SERVISPILOT_OLLAMA_MODEL="qwen3:0.6b"
$env:SERVISPILOT_LLM_TIMEOUT_SECONDS="20"
$env:SERVISPILOT_LLM_MAX_OUTPUT_TOKENS="900"
```

`/extract` ve `/report-draft` AI4I risk modeli + rule/template + lokal LLM
hibrit calisir. Ollama kapaliysa, model bulunamazsa veya LLM gecersiz JSON
donerse servis deterministic fallback rapor taslagini uretmeye devam eder.
`/transcribe` `faster-whisper` ile lokal calisir; ilk cagri model dosyasini
indirirken daha uzun surebilir.

`GET /health` ciktisinda `ollamaReachable` ve `ollamaModelAvailable`
alanlarini kontrol edin. `ollamaReachable=false` ise Ollama calismiyordur;
`ollamaModelAvailable=false` ise `ollama pull qwen3:0.6b` adimi eksiktir.

## Docker overlay

Ana compose dosyasi lokal LLM'i zorunlu baslatmaz. On-prem kurulumda lokal AI
icin overlay'i ekleyin:

```powershell
docker compose --env-file .\deploy\.env.example `
  -f .\deploy\docker-compose.yml `
  -f .\deploy\docker-compose.local-ai.yml up --build

docker compose -f .\deploy\docker-compose.yml `
  -f .\deploy\docker-compose.local-ai.yml exec ollama ollama pull qwen3:0.6b
```
