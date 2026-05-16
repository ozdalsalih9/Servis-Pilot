from __future__ import annotations

import json
import os
import re
import tempfile
from pathlib import Path
from typing import Any

import httpx
import numpy as np
import torch
from fastapi import FastAPI, File, UploadFile
from pydantic import BaseModel, Field
from torch import nn


ROOT = Path(__file__).resolve().parent
MODEL_DIR = ROOT / "models"
MODEL_PATH = MODEL_DIR / "ai4i_failure_model.pt"
METADATA_PATH = MODEL_DIR / "metadata.json"
METRICS_PATH = MODEL_DIR / "metrics.json"
OLLAMA_DEFAULT_BASE_URL = "http://127.0.0.1:11434"
OLLAMA_DEFAULT_MODEL = "qwen3:0.6b"
ALLOWED_PRIORITIES = {"low", "medium", "high", "critical"}
REPORT_SECTION_KEYS = {
    "localAiSummary",
    "estimatedIssueType",
    "workOrderDescription",
    "fieldNotes",
    "requiredParts",
    "followUpActions",
    "attachments",
    "technicianApproval",
}
LABEL_DESCRIPTIONS = {
    "TWF": "tool_wear_failure",
    "HDF": "heat_dissipation_failure",
    "PWF": "power_failure",
    "OSF": "overstrain_failure",
    "RNF": "random_failure",
}


class FailureNet(nn.Module):
    def __init__(self, input_size: int, output_size: int) -> None:
        super().__init__()
        self.net = nn.Sequential(
            nn.Linear(input_size, 32),
            nn.ReLU(),
            nn.Dropout(0.08),
            nn.Linear(32, 32),
            nn.ReLU(),
            nn.Linear(32, output_size),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.net(x)


class WorkOrderPayload(BaseModel):
    workOrderId: str | None = None
    code: str | None = None
    title: str = ""
    description: str = ""
    customerName: str = ""
    locationText: str = ""
    assetName: str | None = None
    serialNumber: str | None = None
    priority: str = "medium"
    status: str = ""
    transcriptText: str | None = None
    notes: list[str] = Field(default_factory=list)
    attachments: list[str] = Field(default_factory=list)
    extraction: dict[str, Any] | None = None


class LocalModel:
    def __init__(self) -> None:
        self.loaded = False
        self.metadata: dict[str, Any] = {}
        self.metrics: dict[str, Any] = {}
        self.model: FailureNet | None = None
        self.load()

    def load(self) -> None:
        if not MODEL_PATH.exists() or not METADATA_PATH.exists():
            return

        checkpoint = torch.load(MODEL_PATH, map_location="cpu")
        self.model = FailureNet(checkpoint["input_size"], checkpoint["output_size"])
        self.model.load_state_dict(checkpoint["state_dict"])
        self.model.eval()
        self.metadata = json.loads(METADATA_PATH.read_text(encoding="utf-8"))
        self.metrics = (
            json.loads(METRICS_PATH.read_text(encoding="utf-8"))
            if METRICS_PATH.exists()
            else {}
        )
        self.loaded = True

    def predict(self, payload: WorkOrderPayload) -> dict[str, float]:
        if not self.loaded or self.model is None:
            return {}

        features = estimate_ai4i_features(payload)
        numeric = np.array(
            [
                features["air_temperature"],
                features["process_temperature"],
                features["rotational_speed"],
                features["torque"],
                features["tool_wear"],
            ],
            dtype=np.float32,
        )
        mean = np.array(self.metadata["scaler_mean"], dtype=np.float32)
        scale = np.array(self.metadata["scaler_scale"], dtype=np.float32)
        scaled = (numeric - mean) / scale
        type_vector = np.array(features["type_vector"], dtype=np.float32)
        x = torch.tensor(np.concatenate([scaled, type_vector]), dtype=torch.float32).unsqueeze(0)

        with torch.no_grad():
            probabilities = torch.sigmoid(self.model(x))[0].numpy()

        labels = self.metadata["label_columns"]
        return {
            LABEL_DESCRIPTIONS[label]: float(probability)
            for label, probability in zip(labels, probabilities, strict=True)
        }


def env_bool(name: str, default: bool) -> bool:
    raw = os.getenv(name)
    if raw is None:
        return default
    return raw.strip().lower() in {"1", "true", "yes", "on"}


def env_int(name: str, default: int, minimum: int, maximum: int) -> int:
    raw = os.getenv(name)
    if raw is None:
        return default
    try:
        value = int(raw)
    except ValueError:
        return default
    return max(minimum, min(maximum, value))


class OllamaClient:
    def __init__(self) -> None:
        self.enabled = env_bool("SERVISPILOT_LLM_ENABLED", True)
        self.base_url = os.getenv("SERVISPILOT_OLLAMA_BASE_URL", OLLAMA_DEFAULT_BASE_URL).strip().rstrip("/")
        self.model = os.getenv("SERVISPILOT_OLLAMA_MODEL", OLLAMA_DEFAULT_MODEL).strip() or OLLAMA_DEFAULT_MODEL
        self.timeout_seconds = env_int("SERVISPILOT_LLM_TIMEOUT_SECONDS", 20, minimum=2, maximum=180)
        self.max_output_tokens = env_int("SERVISPILOT_LLM_MAX_OUTPUT_TOKENS", 900, minimum=128, maximum=4096)

    def chat_json(self, system_prompt: str, payload: dict[str, Any]) -> dict[str, Any] | None:
        if not self.enabled:
            return None

        body = {
            "model": self.model,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": json.dumps(payload, ensure_ascii=False)},
            ],
            "stream": False,
            "think": False,
            "format": "json",
            "options": {
                "temperature": 0.15,
                "top_p": 0.85,
                "num_predict": self.max_output_tokens,
                "repeat_penalty": 1.05,
            },
        }

        try:
            with httpx.Client(timeout=self.timeout_seconds) as client:
                response = client.post(f"{self.base_url}/api/chat", json=body)
                response.raise_for_status()
                result = response.json()
        except (httpx.HTTPError, json.JSONDecodeError, ValueError):
            return None

        content = (
            ((result.get("message") or {}).get("content"))
            or result.get("response")
            or ""
        )
        return parse_llm_json(content)

    def status(self) -> dict[str, Any]:
        if not self.enabled:
            return {
                "ollamaReachable": False,
                "ollamaModelAvailable": False,
                "ollamaError": None,
            }

        try:
            with httpx.Client(timeout=min(3, self.timeout_seconds)) as client:
                response = client.get(f"{self.base_url}/api/tags")
                response.raise_for_status()
                result = response.json()
        except (httpx.HTTPError, json.JSONDecodeError, ValueError) as exc:
            return {
                "ollamaReachable": False,
                "ollamaModelAvailable": False,
                "ollamaError": exc.__class__.__name__,
            }

        models = result.get("models") if isinstance(result, dict) else []
        model_names = {
            str(item.get("name") or item.get("model"))
            for item in models
            if isinstance(item, dict)
        }
        return {
            "ollamaReachable": True,
            "ollamaModelAvailable": self.model in model_names,
            "ollamaError": None,
        }


model = LocalModel()
llm_client = OllamaClient()
app = FastAPI(title="ServisPilot Local AI")


@app.get("/health")
def health() -> dict[str, Any]:
    return {
        "status": "healthy",
        "modelLoaded": model.loaded,
        "metrics": model.metrics,
        "llmEnabled": llm_client.enabled,
        "ollamaBaseUrl": llm_client.base_url,
        "ollamaModel": llm_client.model,
        **llm_client.status(),
    }


@app.post("/extract")
def extract(payload: WorkOrderPayload) -> dict[str, Any]:
    text = evidence_text(payload)
    predictions = model.predict(payload)
    base = build_extraction(payload, text, predictions)
    llm_result = build_llm_extraction(payload, base, predictions)
    if llm_result is not None:
        apply_llm_extraction(base, llm_result)

    return base


def build_extraction(
    payload: WorkOrderPayload,
    text: str,
    predictions: dict[str, float],
) -> dict[str, Any]:
    issue_type = infer_issue_type(text, predictions)
    required_parts = infer_required_parts(text, issue_type, predictions)
    follow_up_actions = build_follow_up(payload, text, predictions)
    return {
        "issueType": issue_type,
        "priority": infer_priority(payload.priority, predictions),
        "assetText": payload.assetName or "Cihaz belirtilmedi",
        "serialNumber": payload.serialNumber,
        "requiredParts": required_parts,
        "followUpActions": follow_up_actions,
        "summaryText": build_summary(payload, issue_type, predictions, required_parts, follow_up_actions),
        "modelPredictions": predictions,
        "modelLoaded": model.loaded,
    }


@app.post("/report-draft")
def report_draft(payload: WorkOrderPayload) -> dict[str, str]:
    extraction = payload.extraction or extract(payload)
    sections = build_report_sections(payload, extraction)
    llm_sections = build_llm_report_sections(payload, extraction, sections)
    if llm_sections is not None:
        sections.update(sanitize_report_sections(llm_sections))

    return {"reportText": format_report_text(payload, extraction, sections)}


@app.post("/transcribe")
async def transcribe(file: UploadFile = File(...)) -> dict[str, Any]:
    try:
        from faster_whisper import WhisperModel  # type: ignore
    except Exception:
        return {
            "status": "provider_unavailable",
            "errorMessage": "faster-whisper is not installed in local AI service.",
            "text": None,
        }

    with tempfile.NamedTemporaryFile(delete=False, suffix=Path(file.filename or "audio.m4a").suffix) as temp:
        temp.write(await file.read())
        temp_path = temp.name

    try:
        whisper = WhisperModel("base", device="cpu", compute_type="int8")
        segments, info = whisper.transcribe(temp_path, language="tr")
        text = " ".join(segment.text.strip() for segment in segments).strip()
        return {
            "status": "completed" if text else "failed",
            "errorMessage": None if text else "Local transcription returned empty text.",
            "text": text,
            "language": getattr(info, "language", "tr"),
        }
    finally:
        Path(temp_path).unlink(missing_ok=True)


def build_llm_extraction(
    payload: WorkOrderPayload,
    base: dict[str, Any],
    predictions: dict[str, float],
) -> dict[str, Any] | None:
    system_prompt = (
        "Sen ServisPilot icin calisan yerel bir saha servis asistanisin. "
        "Yalnizca kullanicinin verdigi is emri, transcript, notlar, ek adlari ve yerel model skorlarini kullan. "
        "Bilgi yoksa uydurma; kisa, profesyonel Turkce yaz. "
        "Sadece JSON don. Alanlar: issueType, priority, requiredParts, followUpActions, summaryText. "
        "priority yalnizca low, medium, high veya critical olabilir."
    )
    llm_payload = {
        "task": "extract_service_report_fields",
        "workOrder": payload_to_dict(payload),
        "deterministicExtraction": base,
        "localModelPredictions": predictions,
        "rules": [
            "summaryText en fazla 3 cumle olsun; taninin yaninda ilk uygulanacak kontrolu de belirt.",
            "requiredParts ve followUpActions saha ekibinin uygulayabilecegi net aksiyonlar olsun.",
            "Seri no, cihaz veya musteri bilgisi uydurma.",
        ],
    }
    return llm_client.chat_json(system_prompt, llm_payload)


def apply_llm_extraction(base: dict[str, Any], llm_result: dict[str, Any]) -> None:
    issue_type = clean_text(llm_result.get("issueType"), max_length=80)
    if issue_type:
        base["issueType"] = normalize_identifier(issue_type)

    priority = normalize_identifier(clean_text(llm_result.get("priority"), max_length=20)).lower()
    if priority in ALLOWED_PRIORITIES:
        base["priority"] = priority

    required_parts = clean_text(llm_result.get("requiredParts"), max_length=600)
    if required_parts:
        base["requiredParts"] = required_parts

    follow_up = clean_text(llm_result.get("followUpActions"), max_length=900)
    if follow_up:
        base["followUpActions"] = follow_up

    summary = clean_text(llm_result.get("summaryText"), max_length=700)
    if summary:
        base["summaryText"] = summary


def build_report_sections(
    payload: WorkOrderPayload,
    extraction: dict[str, Any],
) -> dict[str, str]:
    notes = payload.notes or ["Saha notu henuz eklenmedi."]
    attachments = payload.attachments or ["Ek dosya bulunmuyor."]

    return {
        "localAiSummary": clean_text(
            extraction.get("summaryText")
            or build_summary(payload, "field_service_issue", {}),
            max_length=900,
        ),
        "estimatedIssueType": clean_text(
            extraction.get("issueType") or "field_service_issue",
            max_length=120,
        ),
        "workOrderDescription": clean_text(
            payload.description or "Talep aciklamasi bulunmuyor.",
            max_length=2000,
        ),
        "fieldNotes": "\n".join(f"{index + 1}. {note}" for index, note in enumerate(notes)),
        "requiredParts": clean_text(
            extraction.get("requiredParts") or "Saha tespitine gore parca ihtiyaci netlestirilecek.",
            max_length=1200,
        ),
        "followUpActions": clean_text(
            extraction.get("followUpActions") or "Musteri bilgilendirilecek.",
            max_length=1200,
        ),
        "attachments": "\n".join(attachments),
        "technicianApproval": (
            "Bu rapor yerel AI tarafindan taslak olarak olusturulmustur; "
            "saha sorumlusu tarafindan duzenlenip onaylanmalidir."
        ),
    }


def build_llm_report_sections(
    payload: WorkOrderPayload,
    extraction: dict[str, Any],
    base_sections: dict[str, str],
) -> dict[str, Any] | None:
    system_prompt = (
        "Sen ServisPilot icin Turkce kurumsal servis raporu taslagi hazirlayan yerel bir asistansin. "
        "Sadece verilen verileri kullan; musteri, cihaz, seri no, islem veya parca uydurma. "
        "Markdown kullanma. Sadece JSON don. "
        "Alanlar: localAiSummary, estimatedIssueType, workOrderDescription, fieldNotes, "
        "requiredParts, followUpActions, attachments, technicianApproval."
    )
    llm_payload = {
        "task": "rewrite_service_report_sections",
        "workOrder": payload_to_dict(payload),
        "extraction": extraction,
        "baseSections": base_sections,
        "rules": [
            "Basliklari JSON alan adi olarak kullan; rapor basligi yazma.",
            "Bolum metinleri kisa, okunabilir ve profesyonel Turkce olsun.",
            "Saha notlari ve ekler varsa anlamini koru; yoksa yok bilgisini koru.",
            "Cikti daha sonra sabit ServisPilot rapor sablonuna yerlestirilecek.",
        ],
    }
    return llm_client.chat_json(system_prompt, llm_payload)


def sanitize_report_sections(sections: dict[str, Any]) -> dict[str, str]:
    sanitized: dict[str, str] = {}
    for key, value in sections.items():
        if key not in REPORT_SECTION_KEYS:
            continue
        text = clean_text(value, max_length=2500)
        if text:
            sanitized[key] = text
    return sanitized


def format_report_text(
    payload: WorkOrderPayload,
    extraction: dict[str, Any],
    sections: dict[str, str],
) -> str:
    predictions = extraction.get("modelPredictions") or {}
    prediction_text = ", ".join(
        f"{key}: {float(value):.2f}" for key, value in predictions.items()
    ) or "Model tahmini yok"

    parts = [
        "SERVIS RAPORU TASLAGI",
        "",
        f"Is Emri: {payload.code or '-'} - {payload.title}",
        f"Musteri: {payload.customerName or '-'}",
        f"Lokasyon: {payload.locationText or '-'}",
        f"Cihaz: {payload.assetName or 'Belirtilmedi'}",
        f"Seri No: {payload.serialNumber or 'Belirtilmedi'}",
        f"Oncelik: {payload.priority or 'medium'}",
        f"Durum: {payload.status or '-'}",
        "",
        "Yerel AI Ozeti:",
        sections["localAiSummary"],
        "",
        "Tahmin Edilen Ariza Tipi:",
        sections["estimatedIssueType"],
        "",
        "Yerel Model Skorlari:",
        prediction_text,
        "",
        "Talep / Ariza Tanimi:",
        sections["workOrderDescription"],
        "",
        "Saha Notlari:",
        sections["fieldNotes"],
        "",
        "Parca / Malzeme Ihtiyaci:",
        sections["requiredParts"],
        "",
        "Takip Aksiyonlari:",
        sections["followUpActions"],
        "",
        "Ekler / Kanitlar:",
        sections["attachments"],
        "",
        "Teknisyen Onayi:",
        sections["technicianApproval"],
    ]
    return "\n".join(parts).strip()


def payload_to_dict(payload: WorkOrderPayload) -> dict[str, Any]:
    if hasattr(payload, "model_dump"):
        return payload.model_dump()
    return payload.dict()


def parse_llm_json(content: str) -> dict[str, Any] | None:
    cleaned = strip_thinking(content).strip()
    if not cleaned:
        return None

    try:
        parsed = json.loads(cleaned)
    except json.JSONDecodeError:
        match = re.search(r"\{.*\}", cleaned, flags=re.DOTALL)
        if match is None:
            return None
        try:
            parsed = json.loads(match.group(0))
        except json.JSONDecodeError:
            return None

    return parsed if isinstance(parsed, dict) else None


def strip_thinking(value: str) -> str:
    return re.sub(r"<think>.*?</think>", "", value, flags=re.DOTALL | re.IGNORECASE)


def clean_text(value: Any, max_length: int) -> str:
    if value is None:
        return ""
    if isinstance(value, list):
        value = "\n".join(str(item) for item in value if str(item).strip())
    text = strip_thinking(str(value))
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    text = re.sub(r"[ \t]+", " ", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    text = text.strip().strip("`")
    if len(text) > max_length:
        text = text[:max_length].rstrip() + "..."
    return text


def normalize_identifier(value: str) -> str:
    normalized = value.strip().lower()
    normalized = re.sub(r"[^a-z0-9_ -]", "", normalized)
    normalized = re.sub(r"[\s-]+", "_", normalized)
    return normalized.strip("_")


def evidence_text(payload: WorkOrderPayload) -> str:
    return " ".join(
        [
            payload.title,
            payload.description,
            payload.transcriptText or "",
            " ".join(payload.notes),
            payload.assetName or "",
        ]
    ).lower()


def estimate_ai4i_features(payload: WorkOrderPayload) -> dict[str, Any]:
    text = evidence_text(payload)
    air_temp = 300.0
    process_temp = 310.0
    rpm = 1500.0
    torque = 40.0
    wear = 80.0

    if has_any(text, "isin", "sicak", "hararet", "kompresor", "sogut", "klima"):
        air_temp += 4
        process_temp += 7
        rpm -= 160
    if has_any(text, "titresim", "zorlan", "ses", "rulman", "motor"):
        torque += 18
        wear += 60
    if has_any(text, "bakim", "filtre", "periyodik", "eski"):
        wear += 85
    if has_any(text, "elektrik", "voltaj", "sigorta", "enerji", "guc"):
        torque += 26
        rpm += 350
    if has_any(text, "kritik", "acil", "durdu", "calismiyor"):
        wear += 45
        torque += 10

    type_vector = [0.0, 0.0, 1.0]
    if payload.priority in {"high", "critical"}:
        type_vector = [0.0, 1.0, 0.0]

    return {
        "air_temperature": air_temp,
        "process_temperature": process_temp,
        "rotational_speed": rpm,
        "torque": torque,
        "tool_wear": min(wear, 245.0),
        "type_vector": type_vector,
    }


def infer_issue_type(text: str, predictions: dict[str, float]) -> str:
    if predictions:
        best_label, best_score = max(predictions.items(), key=lambda item: item[1])
        if best_score >= 0.35:
            return best_label
    if has_any(text, "sogut", "klima", "gaz", "kompresor"):
        return "hvac_cooling_issue"
    if has_any(text, "su", "kacak", "damla", "tesisat"):
        return "water_leak"
    if has_any(text, "elektrik", "sigorta", "voltaj", "enerji"):
        return "power_failure"
    if has_any(text, "bakim", "filtre", "periyodik"):
        return "planned_maintenance"
    return "field_service_issue"


def infer_priority(current: str, predictions: dict[str, float]) -> str:
    if current in {"high", "critical"}:
        return current
    if predictions and max(predictions.values()) >= 0.65:
        return "high"
    return current or "medium"


def infer_required_parts(text: str, issue_type: str, predictions: dict[str, float]) -> str:
    if has_any(text, "filtre"):
        return "Filtre kontrolu veya degisimi gerekebilir."
    if issue_type in {"heat_dissipation_failure", "hvac_cooling_issue"}:
        return "Isil kontrol, gaz/kacak kontrolu ve filtre temizlik ekipmani hazir bulundurulmali."
    if issue_type == "power_failure":
        return "Elektrik olcum ekipmani, sigorta ve ilgili sarf malzemeler hazirlanmali."
    if issue_type in {"tool_wear_failure", "overstrain_failure"}:
        return "Asinma ve mekanik zorlanma icin rulman/kayis/sarf parca kontrol edilmeli."
    return "Saha tespitine gore parca ihtiyaci netlestirilecek."


def build_follow_up(payload: WorkOrderPayload, text: str, predictions: dict[str, float]) -> str:
    actions = ["Bulgular fotograf/ses/not ile kanit paketine eklensin."]
    if not payload.serialNumber:
        actions.append("Cihaz seri numarasi sahada dogrulansin.")
    if not payload.attachments:
        actions.append("En az bir fotograf veya ses kaydi eklensin.")
    if predictions and max(predictions.values()) >= 0.55:
        actions.append("Yerel model yuksek risk gordugu icin kok neden kontrolu yapilsin.")
    if has_any(text, "tekrar", "devam", "cozulmedi"):
        actions.append("Tekrarlayan ariza olarak takip acilsin.")
    return " ".join(actions)


def build_summary(
    payload: WorkOrderPayload,
    issue_type: str,
    predictions: dict[str, float],
    required_parts: str,
    follow_up_actions: str,
) -> str:
    score = max(predictions.values()) if predictions else 0.0
    source = payload.transcriptText or (payload.notes[-1] if payload.notes else payload.description)
    source = source.strip()
    if len(source) > 260:
        source = source[:260].strip() + "..."
    first_action = follow_up_actions.split(".")[0].strip()
    return (
        f"{payload.customerName} - {payload.locationText} icin {payload.title} kaydi "
        f"yerel modelle incelendi; onerilen ariza tipi {issue_type} ve en yuksek model skoru {score:.2f}. "
        f"Ilk saha onerisi: {first_action}. Parca/malzeme hazirligi: {required_parts} "
        f"Kanit ozeti: {source}"
    )


def has_any(value: str, *terms: str) -> bool:
    return any(term in value for term in terms)
